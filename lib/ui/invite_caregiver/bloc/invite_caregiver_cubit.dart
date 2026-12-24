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
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';

import 'invite_caregiver_state.dart';

/// Cubit managing Invite a Caregiver (Mockup 12 panel 3 / Screen 55).
/// Supports phone number or email, relationship selection, and granular
/// pre-invite permission controls before sending.
class InviteCaregiverCubit extends Cubit<InviteCaregiverState> {
  InviteCaregiverCubit() : super(const InviteCaregiverState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const InviteCaregiverState());
  }

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String cName =
        (child?.childName != null && child!.childName!.trim().isNotEmpty)
        ? child.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
    final CaregiverPermissionsModel partnerDefaults =
        CaregiverPermissionsModel.defaultForRole(email: '', role: 'Partner');

    changeProps(
      childName: cName,
      selectedRole: 'Partner',
      email: '',
      emailError: '',
      partnerInviteCode: '',
      allowSleep: partnerDefaults.canViewSleep,
      allowFeeding: partnerDefaults.canViewFeeding,
      allowBehaviour: partnerDefaults.canViewBehaviour,
      allowHealth: partnerDefaults.canViewHealthNotes,
      allowVaccination: partnerDefaults.canViewVaccination,
      allowPlans: partnerDefaults.canViewPlans,
      allowChildEssentials: partnerDefaults.canViewChildEssentials,
      allowFamilyNotes: partnerDefaults.canViewFamilyNotes,
      isSending: false,
      isLoadingCode: false,
      isJoiningWithCode: false,
      sendStatus: const ApiResultStatus.initial(),
    );

    await loadOrCreatePartnerCode();
  }

  void changeProps({
    String? selectedRole,
    String? childName,
    String? email,
    String? emailError,
    String? partnerInviteCode,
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

  Future<String> loadOrCreatePartnerCode({bool forceNew = false}) async {
    final String childId = preferences.getChildModel()?.reference?.id ?? '';
    if (childId.isEmpty || Firebase.apps.isEmpty) {
      return state.partnerInviteCode;
    }
    changeProps(isLoadingCode: true);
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
    res.whenOrNull(
      data: (dynamic data) {
        if (data is Map) {
          generatedCode = data['inviteCode']?.toString() ?? generatedCode;
          invId = data['invitationId']?.toString() ?? invId;
        }
      },
    );
    changeProps(
      isLoadingCode: false,
      partnerInviteCode: generatedCode,
      createdInvitationId: invId,
    );
    return generatedCode;
  }

  String buildShareMessage() {
    final String code = state.partnerInviteCode.trim();
    final String child = state.childName.trim().isNotEmpty
        ? state.childName.trim()
        : AppLocale.trStatic(LocaleKeys.ourChildWord, 'our child');
    return AppLocale.trStatic(
      LocaleKeys.sharePartnerCodeSmsText,
      'Join me on LovingBrain to care for $child together! Open Invite Partner (or onboarding), tap "I have my partner\'s code", and enter: $code',
      namedArgs: <String, String>{'childName': child, 'code': code},
    );
  }

  void selectRole(String role) {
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
  }

  void togglePermission(String key) {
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

    final String childId = preferences.getChildModel()?.reference?.id ?? '';
    if (childId.isEmpty) {
      final String errorMsg = AppLocale.trStatic(
        LocaleKeys.somethingWentWrong,
        'Something went wrong',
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
              : AppLocale.trStatic(
                  LocaleKeys.yourCoParent,
                  'Your co-parent',
                ));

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
