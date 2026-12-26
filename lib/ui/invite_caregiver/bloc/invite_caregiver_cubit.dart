import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';

import 'invite_caregiver_state.dart';

/// Cubit managing Invite a Caregiver (Mockup 12 panel 3 / Screen 55).
/// Supports instant 6-character partner code sharing plus email/phone invite
/// with role defaults and customizable category privacy controls.
class InviteCaregiverCubit extends Cubit<InviteCaregiverState> {
  InviteCaregiverCubit() : super(const InviteCaregiverState());

  bool _loadingCodeInFlight = false;
  bool _pendingCodeSync = false;
  bool _pendingForceNew = false;
  bool _syncCodeOnPermissionChange = true;
  int _userEditGeneration = 0;
  Future<String>? _inFlightCodeFuture;

  void reset() {
    _loadingCodeInFlight = false;
    _pendingCodeSync = false;
    _pendingForceNew = false;
    _syncCodeOnPermissionChange = true;
    _userEditGeneration++;
    _inFlightCodeFuture = null;
    if (isClosed) {
      return;
    }
    emit(const InviteCaregiverState());
  }

  String _resolveActiveChildId({ChildModel? child, UserModel? user}) {
    final String localId = child?.reference?.id.trim() ?? '';
    if (localId.isNotEmpty) {
      return localId;
    }
    final String defaultId = user?.defaultChild?.id.trim() ?? '';
    if (defaultId.isNotEmpty) {
      return defaultId;
    }
    final List<DocumentReference<Object?>>? userChildren = user?.children;
    if (userChildren != null) {
      for (final DocumentReference<Object?> ref in userChildren) {
        final String id = ref.id.trim();
        if (id.isNotEmpty) {
          return id;
        }
      }
    }
    return '';
  }

  String _resolveCurrentUid(UserModel? user) {
    final String localUid = user?.uid?.trim() ?? '';
    if (localUid.isNotEmpty) {
      return localUid;
    }
    if (Firebase.apps.isNotEmpty) {
      return FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    }
    return '';
  }

  DocumentReference<Object?>? _parseChildRef(dynamic raw) {
    if (raw is DocumentReference<Object?>) {
      return raw;
    }
    if (raw is String && raw.trim().isNotEmpty) {
      final String clean = raw.trim();
      return clean.contains('/')
          ? FirebaseFirestore.instance.doc(clean)
          : FirebaseFirestore.instance.collection('children').doc(clean);
    }
    return null;
  }

  Future<ChildModel?> _hydrateChildIfNeeded({
    ChildModel? child,
    UserModel? user,
  }) async {
    if (child != null && (child.reference?.id.trim().isNotEmpty ?? false)) {
      return child;
    }
    if (Firebase.apps.isEmpty) {
      return child;
    }
    DocumentReference<Object?>? fallbackRef =
        user?.defaultChild ??
        ((user?.children != null && user!.children!.isNotEmpty)
            ? user.children!.first
            : null);

    if (fallbackRef == null) {
      final String uid = _resolveCurrentUid(user);
      if (uid.isNotEmpty) {
        try {
          final DocumentSnapshot<Map<String, dynamic>> userSnap =
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .get();
          final Map<String, dynamic>? userData = userSnap.data();
          if (userSnap.exists && userData != null) {
            fallbackRef = _parseChildRef(
              userData['default_child'] ?? userData['defaultChild'],
            );
            if (fallbackRef == null && userData['children'] is List) {
              for (final dynamic item
                  in userData['children'] as List<dynamic>) {
                fallbackRef = _parseChildRef(item);
                if (fallbackRef != null) {
                  break;
                }
              }
            }
          }
        } catch (_) {}

        if (fallbackRef == null) {
          try {
            final QuerySnapshot<Map<String, dynamic>> byMember =
                await FirebaseFirestore.instance
                    .collection('children')
                    .where('parent_reference_ids', arrayContains: uid)
                    .limit(1)
                    .get();
            if (byMember.docs.isNotEmpty) {
              fallbackRef = byMember.docs.first.reference;
            } else {
              final QuerySnapshot<Map<String, dynamic>> byLegacyOwner =
                  await FirebaseFirestore.instance
                      .collection('children')
                      .where('parent_reference_id', isEqualTo: uid)
                      .limit(1)
                      .get();
              if (byLegacyOwner.docs.isNotEmpty) {
                fallbackRef = byLegacyOwner.docs.first.reference;
              }
            }
          } catch (_) {}
        }
      }
    }

    if (fallbackRef == null) {
      return child;
    }
    try {
      final DocumentSnapshot<Object?> snap = await fallbackRef.get();
      final Object? raw = snap.data();
      if (snap.exists && raw is Map<String, dynamic>) {
        final ChildModel hydrated = ChildModel.fromJson(raw, snap.reference);
        await preferences.saveChildModel(hydrated);
        return hydrated;
      }
    } catch (_) {}
    return child;
  }

  String _resolveChildName({ChildModel? child, UserModel? user}) {
    if (child?.childName != null && child!.childName!.trim().isNotEmpty) {
      return child.childName!.trim();
    }
    if (user?.childName != null && user!.childName!.trim().isNotEmpty) {
      return user.childName!.trim();
    }
    return AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
  }

  bool _computeIsPrimary({ChildModel? child, UserModel? user}) {
    final String currentUid = _resolveCurrentUid(user);
    if (child == null || currentUid.isEmpty) {
      return true;
    }
    final String ownerUid = FamilyMembershipHelpers.resolvePrimaryParentUid(
      primaryParentUid: child.primaryParentUid,
      parentReferenceIds: child.parentReferenceIds ?? const <String>[],
    );
    return ownerUid.isEmpty || ownerUid == currentUid;
  }

  String _canonicalRoleName(String? rawRole) {
    switch ((rawRole ?? '').trim().toLowerCase()) {
      case 'partner':
      case 'co-parent':
        return 'Partner';
      case 'parent':
        return 'Parent';
      case 'grandparent':
        return 'Grandparent';
      case 'nanny':
      case 'babysitter':
        return 'Nanny';
      case 'other':
        return 'Other';
      default:
        return 'Partner';
    }
  }

  Future<bool> _hydrateExistingShareCodeFromFirestore({
    required String childId,
    required String uid,
    required int startGeneration,
  }) async {
    if (Firebase.apps.isEmpty || childId.isEmpty || uid.isEmpty) {
      return false;
    }
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await FirebaseFirestore
          .instance
          .collection('co-parent-invitation')
          .where('from_uid', isEqualTo: uid)
          .where('status', isEqualTo: 'REQUESTED')
          .get();

      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, dynamic> data = doc.data();
        if (data['invite_mode']?.toString() != 'share_code') {
          continue;
        }
        final String code = data['invite_code']?.toString().trim() ?? '';
        if (code.isEmpty) {
          continue;
        }
        final List<String> docChildIds = data['child_ids'] is List
            ? (data['child_ids'] as List<dynamic>)
                  .map((dynamic e) => e.toString().trim())
                  .where((String s) => s.isNotEmpty)
                  .toList()
            : <String>[];
        final bool matchesChild =
            docChildIds.contains(childId) ||
            (docChildIds.isEmpty &&
                (data['children']?.toString().contains(childId) ?? false));
        if (!matchesChild) {
          continue;
        }
        final String status = data['status']?.toString() ?? '';
        final String expiresAtRaw = data['expires_at']?.toString() ?? '';
        if (CoParentInvitationHelpers.isInvitationClosed(
          status: status,
          expiresAt: expiresAtRaw,
        )) {
          continue;
        }
        if (isClosed || _userEditGeneration != startGeneration) {
          return true;
        }

        final String savedRole = _canonicalRoleName(data['role']?.toString());
        final dynamic rawPerms = data['permissions'];
        final CaregiverPermissionsModel resolvedPerms = rawPerms is Map
            ? CaregiverPermissionsModel.fromMap(
                Map<String, dynamic>.from(rawPerms),
              )
            : CaregiverPermissionsModel.defaultForRole(
                email: '',
                role: savedRole,
              );

        changeProps(
          selectedRole: savedRole,
          partnerInviteCode: code,
          createdInvitationId: doc.id,
          codeError: '',
          isLoadingCode: false,
          allowSleep: resolvedPerms.canViewSleep,
          allowFeeding: resolvedPerms.canViewFeeding,
          allowBehaviour: resolvedPerms.canViewBehaviour,
          allowHealth: resolvedPerms.canViewHealthNotes,
          allowVaccination: resolvedPerms.canViewVaccination,
          allowPlans: resolvedPerms.canViewPlans,
          allowChildEssentials: resolvedPerms.canViewChildEssentials,
          allowFamilyNotes: resolvedPerms.canViewFamilyNotes,
        );

        final DateTime? expiresAt = DateTime.tryParse(expiresAtRaw);
        final bool needsExpiryRefresh =
            expiresAt == null ||
            expiresAt.difference(DateTime.now()) <= const Duration(hours: 24);
        if (needsExpiryRefresh) {
          await loadOrCreatePartnerCode(silentSync: true);
        }
        return true;
      }
    } catch (_) {}
    return false;
  }

  void init({bool loadPartnerCode = true}) {
    _syncCodeOnPermissionChange = loadPartnerCode;
    final int initGeneration = ++_userEditGeneration;
    final UserModel? user = preferences.getUserModel();
    final ChildModel? cachedChild = preferences.getChildModel();
    final String cName = _resolveChildName(child: cachedChild, user: user);
    final bool isPrimary = _computeIsPrimary(child: cachedChild, user: user);
    final CaregiverPermissionsModel partnerDefaults =
        CaregiverPermissionsModel.defaultForRole(email: '', role: 'Partner');

    changeProps(
      childName: cName,
      selectedRole: 'Partner',
      email: '',
      emailError: '',
      partnerInviteCode: '',
      codeError: !isPrimary
          ? AppLocale.trStatic(
              LocaleKeys.onlyPrimaryParentCanShareCode,
              'Only the primary parent can share an invite code for $cName.',
              namedArgs: <String, String>{'childName': cName},
            )
          : '',
      isPrimaryParent: isPrimary,
      allowSleep: partnerDefaults.canViewSleep,
      allowFeeding: partnerDefaults.canViewFeeding,
      allowBehaviour: partnerDefaults.canViewBehaviour,
      allowHealth: partnerDefaults.canViewHealthNotes,
      allowVaccination: partnerDefaults.canViewVaccination,
      allowPlans: partnerDefaults.canViewPlans,
      allowChildEssentials: partnerDefaults.canViewChildEssentials,
      allowFamilyNotes: partnerDefaults.canViewFamilyNotes,
      isSending: false,
      isLoadingCode: loadPartnerCode && isPrimary && Firebase.apps.isNotEmpty,
      isJoiningWithCode: false,
      sendStatus: const ApiResultStatus.initial(),
    );

    if (Firebase.apps.isNotEmpty) {
      unawaited(
        _bootstrapPartnerCodeAfterInit(
          cachedChild: cachedChild,
          user: user,
          cachedIsPrimary: isPrimary,
          loadPartnerCode: loadPartnerCode,
          initGeneration: initGeneration,
        ),
      );
    }
  }

  Future<void> _bootstrapPartnerCodeAfterInit({
    required ChildModel? cachedChild,
    required UserModel? user,
    required bool cachedIsPrimary,
    required bool loadPartnerCode,
    required int initGeneration,
  }) async {
    final ChildModel? hydratedChild = await _hydrateChildIfNeeded(
      child: cachedChild,
      user: user,
    );
    if (isClosed) {
      return;
    }
    bool isPrimary = cachedIsPrimary;
    final bool hadCachedChildId =
        cachedChild?.reference?.id.trim().isNotEmpty ?? false;
    if (!hadCachedChildId && hydratedChild != null) {
      final String hydratedName = _resolveChildName(
        child: hydratedChild,
        user: user,
      );
      isPrimary = _computeIsPrimary(child: hydratedChild, user: user);
      changeProps(
        childName: hydratedName,
        isPrimaryParent: isPrimary,
        isLoadingCode: isPrimary ? state.isLoadingCode : false,
        codeError: !isPrimary
            ? AppLocale.trStatic(
                LocaleKeys.onlyPrimaryParentCanShareCode,
                'Only the primary parent can share an invite code for $hydratedName.',
                namedArgs: <String, String>{'childName': hydratedName},
              )
            : null,
      );
    }
    if (loadPartnerCode && isPrimary) {
      final String resolvedChildId = _resolveActiveChildId(
        child: hydratedChild ?? cachedChild,
        user: user,
      );
      final String resolvedUid = _resolveCurrentUid(user);
      final bool hydratedExisting =
          await _hydrateExistingShareCodeFromFirestore(
            childId: resolvedChildId,
            uid: resolvedUid,
            startGeneration: initGeneration,
          );
      if (!hydratedExisting && !isClosed) {
        await loadOrCreatePartnerCode();
      }
    } else if (state.isLoadingCode) {
      changeProps(isLoadingCode: false);
    }
  }

  void changeProps({
    String? selectedRole,
    String? childName,
    String? email,
    String? emailError,
    String? partnerInviteCode,
    String? codeError,
    bool? isPrimaryParent,
    bool? allowSleep,
    bool? allowFeeding,
    bool? allowBehaviour,
    bool? allowHealth,
    bool? allowVaccination,
    bool? allowPlans,
    bool? allowChildEssentials,
    bool? allowFamilyNotes,
    bool? isSending,
    bool? isLoadingCode,
    bool? isJoiningWithCode,
    String? createdInvitationId,
    ApiResultStatus? sendStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        selectedRole: selectedRole ?? state.selectedRole,
        childName: childName ?? state.childName,
        email: email ?? state.email,
        emailError: emailError ?? state.emailError,
        partnerInviteCode: partnerInviteCode ?? state.partnerInviteCode,
        codeError: codeError ?? state.codeError,
        isPrimaryParent: isPrimaryParent ?? state.isPrimaryParent,
        allowSleep: allowSleep ?? state.allowSleep,
        allowFeeding: allowFeeding ?? state.allowFeeding,
        allowBehaviour: allowBehaviour ?? state.allowBehaviour,
        allowHealth: allowHealth ?? state.allowHealth,
        allowVaccination: allowVaccination ?? state.allowVaccination,
        allowPlans: allowPlans ?? state.allowPlans,
        allowChildEssentials:
            allowChildEssentials ?? state.allowChildEssentials,
        allowFamilyNotes: allowFamilyNotes ?? state.allowFamilyNotes,
        isSending: isSending ?? state.isSending,
        isLoadingCode: isLoadingCode ?? state.isLoadingCode,
        isJoiningWithCode: isJoiningWithCode ?? state.isJoiningWithCode,
        createdInvitationId: createdInvitationId ?? state.createdInvitationId,
        sendStatus: sendStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  String _resolveFromParentName() {
    final UserModel? user = preferences.getUserModel();
    if (user?.parentName?.trim().isNotEmpty == true) {
      return user!.parentName!.trim();
    }
    if (user?.displayName?.trim().isNotEmpty == true) {
      return user!.displayName!.trim();
    }
    return AppLocale.trStatic(LocaleKeys.yourCoParent, 'Your co-parent');
  }

  Future<String> ensurePartnerCodeSynced() async {
    if (_inFlightCodeFuture != null) {
      return _inFlightCodeFuture!;
    }
    if (state.partnerInviteCode.trim().isNotEmpty) {
      return state.partnerInviteCode.trim();
    }
    return loadOrCreatePartnerCode();
  }

  Future<String> loadOrCreatePartnerCode({
    bool forceNew = false,
    bool silentSync = false,
  }) async {
    if (_loadingCodeInFlight) {
      _pendingCodeSync = true;
      _pendingForceNew = _pendingForceNew || forceNew;
      if (_inFlightCodeFuture != null) {
        return _inFlightCodeFuture!;
      }
      return state.partnerInviteCode;
    }
    if (Firebase.apps.isEmpty) {
      return state.partnerInviteCode;
    }
    final Future<String> task = _runLoadOrCreatePartnerCode(
      forceNew: forceNew,
      silentSync: silentSync,
    );
    _inFlightCodeFuture = task;
    return task;
  }

  Future<String> _runLoadOrCreatePartnerCode({
    required bool forceNew,
    required bool silentSync,
  }) async {
    _loadingCodeInFlight = true;
    try {
      final UserModel? user = preferences.getUserModel();
      ChildModel? child = preferences.getChildModel();
      String childId = _resolveActiveChildId(child: child, user: user);
      if (childId.isEmpty) {
        child = await _hydrateChildIfNeeded(child: child, user: user);
        childId = _resolveActiveChildId(child: child, user: user);
        if (child != null && childId.isNotEmpty) {
          final String hydratedName = _resolveChildName(
            child: child,
            user: user,
          );
          final bool primary = _computeIsPrimary(child: child, user: user);
          changeProps(childName: hydratedName, isPrimaryParent: primary);
        }
      }
      if (childId.isEmpty) {
        changeProps(
          isLoadingCode: false,
          codeError: AppLocale.trStatic(
            LocaleKeys.noActiveChildForInviteError,
            'Add or select a child profile first to generate a partner invite code.',
          ),
        );
        return state.partnerInviteCode;
      }
      if (!state.isPrimaryParent) {
        return '';
      }

      if (!silentSync) {
        changeProps(isLoadingCode: true, codeError: '');
      }
      final CaregiverPermissionsModel preInvitePerms = buildSelectedPermissions(
        '',
      );
      final ApiResultStatus<dynamic> res = await CoParentRepo.instance
          .createPartnerInviteCode(
            role: state.selectedRole.trim().isNotEmpty
                ? state.selectedRole.trim()
                : 'Partner',
            childIds: <String>[childId],
            fromParentName: _resolveFromParentName(),
            permissions: preInvitePerms.toMap(),
            forceNew: forceNew,
          );
      String generatedCode = state.partnerInviteCode;
      String invId = state.createdInvitationId;
      String nextError = '';
      res.whenOrNull(
        data: (dynamic data) {
          if (data is Map) {
            generatedCode = data['inviteCode']?.toString().trim() ?? '';
            invId = data['invitationId']?.toString().trim() ?? invId;
          }
        },
        error: (Exception error) {
          nextError = error.toString().replaceAll('Exception: ', '').trim();
        },
      );
      if (generatedCode.isEmpty && nextError.isEmpty) {
        nextError = AppLocale.trStatic(
          LocaleKeys.unableGeneratePartnerCode,
          'Unable to generate a partner code right now. Please try again or invite by email or phone.',
        );
      }
      changeProps(
        isLoadingCode: false,
        partnerInviteCode: generatedCode,
        createdInvitationId: invId,
        codeError: silentSync && nextError.isNotEmpty
            ? state.codeError
            : nextError,
      );
      return generatedCode;
    } finally {
      _loadingCodeInFlight = false;
      _inFlightCodeFuture = null;
      if (_pendingCodeSync && !isClosed) {
        final bool queuedForceNew = _pendingForceNew;
        _pendingCodeSync = false;
        _pendingForceNew = false;
        await loadOrCreatePartnerCode(
          forceNew: queuedForceNew,
          silentSync: true,
        );
      }
    }
  }

  String buildShareMessage() {
    final String code = state.partnerInviteCode.trim();
    final String child = state.childName.trim().isNotEmpty
        ? state.childName.trim()
        : AppLocale.trStatic(LocaleKeys.ourChildWord, 'our child');
    final String link = CoParentInvitationHelpers.buildInvitationLink(code);
    return AppLocale.trStatic(
      LocaleKeys.sharePartnerCodeWithLinkText,
      'Join me on LovingBrain to care for $child together! Tap $link or open "I have my partner\'s code" in the app and enter: $code',
      namedArgs: <String, String>{
        'childName': child,
        'code': code,
        'link': link,
      },
    );
  }

  void selectRole(String role) {
    _userEditGeneration++;
    final CaregiverPermissionsModel defaults =
        CaregiverPermissionsModel.defaultForRole(email: '', role: role);
    changeProps(
      selectedRole: role,
      allowSleep: defaults.canViewSleep,
      allowFeeding: defaults.canViewFeeding,
      allowBehaviour: defaults.canViewBehaviour,
      allowHealth: defaults.canViewHealthNotes,
      allowVaccination: defaults.canViewVaccination,
      allowPlans: defaults.canViewPlans,
      allowChildEssentials: defaults.canViewChildEssentials,
      allowFamilyNotes: defaults.canViewFamilyNotes,
    );
    if (_syncCodeOnPermissionChange &&
        state.partnerInviteCode.trim().isNotEmpty &&
        state.isPrimaryParent &&
        Firebase.apps.isNotEmpty) {
      unawaited(loadOrCreatePartnerCode(silentSync: true));
    }
  }

  void togglePermission(String key) {
    _userEditGeneration++;
    switch (key) {
      case 'sleep':
        changeProps(allowSleep: !state.allowSleep);
      case 'feeding':
        changeProps(allowFeeding: !state.allowFeeding);
      case 'behaviour':
        changeProps(allowBehaviour: !state.allowBehaviour);
      case 'health':
        changeProps(allowHealth: !state.allowHealth);
      case 'vaccination':
        changeProps(allowVaccination: !state.allowVaccination);
      case 'plans':
        changeProps(allowPlans: !state.allowPlans);
      case 'essentials':
        changeProps(allowChildEssentials: !state.allowChildEssentials);
      case 'notes':
        changeProps(allowFamilyNotes: !state.allowFamilyNotes);
    }
    if (_syncCodeOnPermissionChange &&
        state.partnerInviteCode.trim().isNotEmpty &&
        state.isPrimaryParent &&
        Firebase.apps.isNotEmpty) {
      unawaited(loadOrCreatePartnerCode(silentSync: true));
    }
  }

  void updateEmail(String val) {
    if (state.emailError.isNotEmpty) {
      changeProps(email: val, emailError: '');
    } else {
      changeProps(email: val);
    }
  }

  void updateEmailOrPhone(String val) => updateEmail(val);

  static bool isValidPhoneInput(String input) {
    final String stripped = input.replaceAll(RegExp(r'[\s\-().]'), '');
    return RegExp(r'^\+?[0-9]{10,15}$').hasMatch(stripped);
  }

  static String normalizePhoneOrEmail(String input) {
    final String trimmed = input.trim();
    if (trimmed.contains('@')) {
      return trimmed.toLowerCase();
    }
    if (isValidPhoneInput(trimmed)) {
      return trimmed.replaceAll(RegExp(r'[\s\-().]'), '');
    }
    return trimmed.toLowerCase();
  }

  bool isSelfEmail(String inputEmail) {
    final String clean = inputEmail.trim().toLowerCase();
    if (clean.isEmpty) {
      return false;
    }

    final UserModel? user = preferences.getUserModel();
    final String? userEmail = user?.email?.trim().toLowerCase();
    if (userEmail != null && userEmail.isNotEmpty && userEmail == clean) {
      return true;
    }

    final String? parentEmail = user?.parentEmail?.trim().toLowerCase();
    if (parentEmail != null && parentEmail.isNotEmpty && parentEmail == clean) {
      return true;
    }

    final String? userPhone = user?.phoneNumber?.replaceAll(
      RegExp(r'[\s\-().]'),
      '',
    );
    final String cleanPhone = clean.replaceAll(RegExp(r'[\s\-().]'), '');
    if (userPhone != null && userPhone.isNotEmpty && userPhone == cleanPhone) {
      return true;
    }

    try {
      final String? authEmail = FirebaseAuth.instance.currentUser?.email
          ?.trim()
          .toLowerCase();
      if (authEmail != null && authEmail.isNotEmpty && authEmail == clean) {
        return true;
      }
    } catch (_) {}

    return false;
  }

  CaregiverPermissionsModel buildSelectedPermissions(String recipient) {
    return CaregiverPermissionsModel(
      caregiverEmail: recipient,
      role: state.selectedRole.trim().isNotEmpty
          ? state.selectedRole.trim()
          : 'Partner',
      canViewSleep: state.allowSleep,
      canViewFeeding: state.allowFeeding,
      canViewBehaviour: state.allowBehaviour,
      canViewHealthNotes: state.allowHealth,
      canViewVaccination: state.allowVaccination,
      canViewPlans: state.allowPlans,
      canViewChildEssentials: state.allowChildEssentials,
      canViewFamilyNotes: state.allowFamilyNotes,
      canViewMentorSummaries: false,
    );
  }

  Future<bool> sendInvite() async {
    if (!state.isPrimaryParent) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.onlyPrimaryParentCanInvite,
        'Only the primary parent can invite caregivers for ${state.childName}.',
        namedArgs: <String, String>{'childName': state.childName},
      );
      changeProps(
        emailError: errorMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errorMsg)),
      );
      return false;
    }

    final String rawInput = state.email.trim();
    if (rawInput.isEmpty) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.pleaseEnterEmailAddress,
        'Please enter your email address',
      );
      changeProps(
        emailError: errorMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errorMsg)),
      );
      return false;
    }

    final bool validEmail = rawInput.toLowerCase().isValidEmail;
    final bool validPhone = isValidPhoneInput(rawInput);
    if (!validEmail && !validPhone) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.enterValidEmailOrMobile,
        'Please enter a valid email address or mobile number.',
      );
      changeProps(
        emailError: errorMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errorMsg)),
      );
      return false;
    }

    final String normalizedRecipient = normalizePhoneOrEmail(rawInput);
    if (isSelfEmail(normalizedRecipient)) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.cannotInviteYourselfCaregiver,
        'You cannot invite your own email address.',
      );
      changeProps(
        emailError: errorMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errorMsg)),
      );
      return false;
    }

    if (state.selectedRole.trim().isEmpty) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.pleaseSelectRelationshipRole,
        'Please select a relationship role.',
      );
      changeProps(
        emailError: errorMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errorMsg)),
      );
      return false;
    }

    final UserModel? user = preferences.getUserModel();
    ChildModel? child = preferences.getChildModel();
    String childId = _resolveActiveChildId(child: child, user: user);
    if (childId.isEmpty && Firebase.apps.isNotEmpty) {
      child = await _hydrateChildIfNeeded(child: child, user: user);
      childId = _resolveActiveChildId(child: child, user: user);
    }
    if (childId.isEmpty) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.noActiveChildForInviteError,
        'Add or select a child profile first to generate a partner invite code.',
      );
      changeProps(
        emailError: errorMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errorMsg)),
      );
      return false;
    }

    changeProps(
      emailError: '',
      isSending: true,
      sendStatus: const ApiResultStatus.loading(),
    );

    final CaregiverPermissionsModel preInvitePerms = buildSelectedPermissions(
      normalizedRecipient,
    );
    await preferences.saveCaregiverPermissions(preInvitePerms.toMap());
    await preferences.putString(
      'caregiver_permissions_$normalizedRecipient',
      jsonEncode(preInvitePerms.toMap()),
    );

    final String fromParentName =
        (preferences.getUserModel()?.parentName?.trim().isNotEmpty == true)
        ? preferences.getUserModel()!.parentName!.trim()
        : ((preferences.getUserModel()?.displayName?.trim().isNotEmpty == true)
              ? preferences.getUserModel()!.displayName!.trim()
              : AppLocale.trStatic(LocaleKeys.yourCoParent, 'Your co-parent'));

    final ApiResultStatus<dynamic> res = await CoParentRepo.instance
        .createInvitation(
          toEmail: normalizedRecipient,
          role: state.selectedRole,
          childIds: <String>[childId],
          fromParentName: fromParentName,
          permissions: preInvitePerms.toMap(),
        );

    bool isSuccess = false;
    String invitationId = '';
    bool emailSent = true;
    res.whenOrNull(
      data: (dynamic data) {
        isSuccess = true;
        if (data is Map) {
          invitationId = data['invitationId']?.toString() ?? '';
          emailSent = data['emailSent'] != false;
        }
      },
      error: (_) => isSuccess = false,
    );

    if (isSuccess && normalizedRecipient.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('children')
            .doc(childId)
            .collection('caregiver_permissions')
            .doc(normalizedRecipient)
            .set(preInvitePerms.toMap(), SetOptions(merge: true));
      } catch (_) {}
    }

    if (isSuccess && invitationId.isNotEmpty && !emailSent && validEmail) {
      final String errMsg = AppLocale.trStatic(
        LocaleKeys.inviteCreatedEmailFailed,
        'Invitation created but email could not be sent. You can resend.',
      );
      changeProps(
        isSending: false,
        createdInvitationId: invitationId,
        emailError: errMsg,
        sendStatus: ApiResultStatus.error(error: Exception(errMsg)),
      );
      return true;
    }

    changeProps(
      isSending: false,
      createdInvitationId: invitationId,
      sendStatus: res,
    );

    return isSuccess;
  }
}
