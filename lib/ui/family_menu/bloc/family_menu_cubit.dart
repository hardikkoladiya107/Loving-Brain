import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/user_repo.dart';

import 'family_menu_state.dart';

/// Cubit managing Family Menu (Screen 54).
/// Conforms to AGENTS.md Rule 4.2.
class FamilyMenuCubit extends Cubit<FamilyMenuState> {
  FamilyMenuCubit() : super(const FamilyMenuState());

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _childSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _permissionsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inviteSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _incomingInviteSubscription;

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String? childName = child?.childName?.trim();
    final String cName = (childName != null && childName.isNotEmpty)
        ? childName
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    changeProps(childName: cName, fetchStatus: const ApiResultStatus.loading());
    await _loadCaregivers();

    final UserModel? user = preferences.getUserModel();
    final String? childId = child?.reference?.id;
    final String? userEmail = user?.email?.trim();
    _setupStreams(childId, userEmail);
  }

  void reset() {
    _childSubscription?.cancel();
    _childSubscription = null;
    _permissionsSubscription?.cancel();
    _permissionsSubscription = null;
    _inviteSubscription?.cancel();
    _inviteSubscription = null;
    _incomingInviteSubscription?.cancel();
    _incomingInviteSubscription = null;
    if (isClosed) return;
    emit(const FamilyMenuState());
  }

  void _setupStreams(String? childId, String? userEmail) {
    _childSubscription?.cancel();
    _permissionsSubscription?.cancel();
    _inviteSubscription?.cancel();
    _incomingInviteSubscription?.cancel();

    final String? uid = preferences.getUserModel()?.uid;
    if (childId != null && childId.isNotEmpty) {
      try {
        _childSubscription = FirebaseFirestore.instance
            .collection('children')
            .doc(childId)
            .snapshots()
            .listen(
              (DocumentSnapshot<Map<String, dynamic>> snap) async {
                if (isClosed) return;
                if (!snap.exists ||
                    (uid != null &&
                        uid.isNotEmpty &&
                        snap.data()?['parent_reference_ids'] is List &&
                        !(snap.data()!['parent_reference_ids'] as List<dynamic>)
                            .contains(uid))) {
                  if (uid != null && uid.isNotEmpty) {
                    await AuthRepo.instance.syncUserAndDefaultChild(uId: uid);
                  }
                  if (!isClosed) await _loadCaregivers();
                  return;
                }
                await _loadCaregivers();
              },
              onError: (_) async {
                if (isClosed) return;
                if (uid != null && uid.isNotEmpty) {
                  await AuthRepo.instance.syncUserAndDefaultChild(uId: uid);
                }
                if (!isClosed) await _loadCaregivers();
              },
            );
      } catch (_) {}

      if (uid != null && uid.isNotEmpty) {
        try {
          _permissionsSubscription = FirebaseFirestore.instance
              .collection('children')
              .doc(childId)
              .collection('caregiver_permissions')
              .doc(uid)
              .snapshots()
              .listen(
                (DocumentSnapshot<Map<String, dynamic>> pSnap) async {
                  if (isClosed) return;
                  if (pSnap.exists && pSnap.data() != null) {
                    final Map<String, dynamic> sanitizedData =
                        Map<String, dynamic>.from(
                          OfflineSyncRepo.sanitizeForJson(pSnap.data()!) as Map,
                        );
                    await preferences.saveCaregiverPermissions(sanitizedData);
                    await preferences.putString(
                      'caregiver_permissions_${childId}_$uid',
                      json.encode(sanitizedData),
                    );
                    await preferences.putString(
                      'caregiver_permissions_$uid',
                      json.encode(sanitizedData),
                    );
                  }
                },
                onError: (_) async {
                  if (isClosed) return;
                  await AuthRepo.instance.syncUserAndDefaultChild(uId: uid);
                },
              );
        } catch (_) {}
      }
    }

    if (uid != null && uid.isNotEmpty) {
      try {
        _inviteSubscription = FirebaseFirestore.instance
            .collection('co-parent-invitation')
            .where('from_uid', isEqualTo: uid)
            .where('status', isEqualTo: 'REQUESTED')
            .snapshots()
            .listen((QuerySnapshot<Map<String, dynamic>> snap) {
              if (!isClosed) {
                _loadCaregivers();
              }
            }, onError: (_) {});
      } catch (_) {}
      try {
        _incomingInviteSubscription = FirebaseFirestore.instance
            .collection('co-parent-invitation')
            .where('to_uid', isEqualTo: uid)
            .where('status', isEqualTo: 'REQUESTED')
            .snapshots()
            .listen((QuerySnapshot<Map<String, dynamic>> snap) {
              if (!isClosed) {
                _loadCaregivers();
              }
            }, onError: (_) {});
      } catch (_) {}
    }
  }

  Future<void> _loadCaregivers() async {
    final UserModel? user = preferences.getUserModel();
    ChildModel? child = preferences.getChildModel();
    final List<CaregiverItem> linked = <CaregiverItem>[];
    final String childId = child?.reference?.id ?? '';
    final String? userEmail = user?.email?.trim();
    final List<CaregiverItem> pending = <CaregiverItem>[];
    final List<CaregiverItem> incoming = <CaregiverItem>[];

    await Future.wait<void>(<Future<void>>[
      if (child?.reference != null)
        (child!.reference as DocumentReference<Map<String, dynamic>>)
            .get()
            .then((DocumentSnapshot<Map<String, dynamic>> snap) async {
              if (snap.exists && snap.data() != null) {
                child = ChildModel.fromJson(snap.data()!, snap.reference);
                await preferences.saveChildModel(child!);
              }
            })
            .catchError((_) {}),
      if (childId.isNotEmpty)
        FirebaseFirestore.instance
            .collection('children')
            .doc(childId)
            .collection('caregiver_permissions')
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> permsSnap) async {
              for (final QueryDocumentSnapshot<Map<String, dynamic>> pDoc
                  in permsSnap.docs) {
                final Map<String, dynamic> sanitizedData =
                    Map<String, dynamic>.from(
                      OfflineSyncRepo.sanitizeForJson(pDoc.data()) as Map,
                    );
                if (pDoc.id == (user?.uid ?? '')) {
                  await preferences.saveCaregiverPermissions(sanitizedData);
                }
                final List<String> cacheKeys = <String>[
                  'caregiver_permissions_${pDoc.id}',
                  if (childId.isNotEmpty)
                    'caregiver_permissions_${childId}_${pDoc.id}',
                ];
                for (final String cacheKey in cacheKeys) {
                  await preferences.putString(
                    cacheKey,
                    json.encode(sanitizedData),
                  );
                }
              }
            })
            .catchError((_) {}),
      CoParentRepo.instance
          .getPendingInvitations(fromEmail: userEmail ?? '')
          .then((ApiResultStatus<List<Map<String, dynamic>>> pendingRes) {
            pendingRes.whenOrNull(
              data: (List<Map<String, dynamic>> items) {
                for (final Map<String, dynamic> item in items) {
                  pending.add(
                    _caregiverFromInvite(item, status: 'Awaiting response'),
                  );
                }
              },
            );
          })
          .catchError((_) {}),
      CoParentRepo.instance
          .getIncomingPendingInvitations()
          .then((List<Map<String, dynamic>> incomingDocs) {
            for (final Map<String, dynamic> item in incomingDocs) {
              incoming.add(_caregiverFromInvite(item, status: 'Respond'));
            }
          })
          .catchError((_) {}),
    ]);

    final String currentUid = user?.uid ?? '';
    String ownerUid = '';
    if (child != null) {
      ownerUid = FamilyMembershipHelpers.resolvePrimaryParentUid(
        primaryParentUid: child!.primaryParentUid,
        parentReferenceIds: child!.parentReferenceIds ?? const <String>[],
      );
    }
    if (ownerUid.isEmpty) ownerUid = currentUid;
    final bool isCurrentUserOwner =
        currentUid.isNotEmpty && currentUid == ownerUid;

    // Fetch all linked parents in parallel batches (never N+1 sequential reads).
    final List<String> otherParentIds =
        (child?.parentReferenceIds ?? <String>[])
            .where((String pid) => pid.isNotEmpty && pid != currentUid)
            .toList();
    final Map<String, UserModel> fetchedPartners = <String, UserModel>{};
    if (otherParentIds.isNotEmpty) {
      final List<Future<void>> userBatches = <Future<void>>[];
      const int chunkSize = 10;
      for (int i = 0; i < otherParentIds.length; i += chunkSize) {
        final List<String> chunk = otherParentIds.sublist(
          i,
          i + chunkSize > otherParentIds.length
              ? otherParentIds.length
              : i + chunkSize,
        );
        userBatches.add(
          AuthRepo.instance
              .getUsersFromList(chunk)
              .then((ApiResultStatus res) async {
                if (res is Data && res.data is List<UserModel>) {
                  for (final UserModel u in res.data as List<UserModel>) {
                    final String uid = u.uid ?? '';
                    if (uid.isNotEmpty) {
                      fetchedPartners[uid] = u;
                    }
                  }
                } else {
                  await Future.wait<void>(
                    chunk.map((String pid) async {
                      final UserModel? single = await UserRepo.instance
                          .getUserById(uid: pid);
                      if (single != null) {
                        fetchedPartners[pid] = single;
                      }
                    }),
                  );
                }
              })
              .catchError((_) {}),
        );
      }
      await Future.wait<void>(userBatches);
    }

    for (final String pid in otherParentIds) {
      final UserModel? partnerUser = fetchedPartners[pid];

      final String? partnerName = partnerUser?.parentName?.trim();
      final String? dispName = partnerUser?.displayName?.trim();
      final String? rel = partnerUser?.relationshipToChild?.trim();
      final String rawEmail =
          partnerUser?.email ?? partnerUser?.parentEmail ?? '';
      final String phone = partnerUser?.phoneNumber ?? '';
      final String contact = rawEmail.trim().isNotEmpty
          ? rawEmail.trim()
          : phone.trim();
      final String emailLocal = rawEmail.contains('@')
          ? rawEmail.split('@')[0].toLowerCase()
          : '';

      String name = AppLocale.trStatic(LocaleKeys.rolePartner, 'Partner');
      if (partnerName != null &&
          partnerName.isNotEmpty &&
          partnerName.toLowerCase() != emailLocal) {
        name = partnerName;
      } else if (rel != null && rel.isNotEmpty) {
        name = _localizeRoleDisplay(rel);
      } else if (dispName != null &&
          dispName.isNotEmpty &&
          !dispName.contains('@') &&
          dispName.toLowerCase() != emailLocal &&
          dispName != 'Parent' &&
          dispName != AppLocale.trStatic(LocaleKeys.roleParent, 'Parent')) {
        name = dispName;
      } else {
        name = rel?.isNotEmpty == true
            ? _localizeRoleDisplay(rel!)
            : AppLocale.trStatic(LocaleKeys.roleCoParent, 'Co-Parent');
      }
      final bool isPartnerOwner = pid == ownerUid;
      final Map<String, dynamic>? savedPerms =
          (childId.isNotEmpty
              ? preferences.getCaregiverPermissions('${childId}_$pid')
              : null) ??
          preferences.getCaregiverPermissions(pid) ??
          (childId.isNotEmpty && contact.isNotEmpty
              ? preferences.getCaregiverPermissions('${childId}_$contact')
              : null);
      final String savedPermRole =
          savedPerms?['role']?.toString().trim() ?? '';
      final String resolvedRole = isPartnerOwner
          ? (partnerUser?.relationshipToChild?.trim().isNotEmpty == true
                ? partnerUser!.relationshipToChild!.trim()
                : 'Primary Parent')
          : (savedPermRole.isNotEmpty
                ? savedPermRole
                : (partnerUser?.relationshipToChild?.trim().isNotEmpty == true
                      ? partnerUser!.relationshipToChild!.trim()
                      : 'Co-Parent'));

      linked.add(
        CaregiverItem(
          id: pid,
          name: name,
          email: contact,
          role: resolvedRole,
          status: isPartnerOwner ? 'Primary Parent' : 'Linked',
          isOwner: isPartnerOwner,
        ),
      );
    }

    changeProps(
      isCurrentUserOwner: isCurrentUserOwner,
      linkedCaregivers: linked,
      pendingInvites: pending,
      incomingInvites: incoming,
      fetchStatus: const ApiResultStatus.data(data: null),
    );
  }

  CaregiverItem _caregiverFromInvite(
    Map<String, dynamic> item, {
    required String status,
  }) {
    final String id = item['id'] as String? ?? '';
    final String toEmail = item['to_parent'] as String? ?? '';
    final String inviteCode = item['invite_code']?.toString().trim() ?? '';
    final String fromParent = item['from_parent'] as String? ?? '';
    final String role = item['role'] as String? ?? 'Co-Parent';
    final String displayEmail = status == 'Respond' && fromParent.isNotEmpty
        ? fromParent
        : (toEmail.isNotEmpty
              ? toEmail
              : (inviteCode.isNotEmpty
                    ? AppLocale.trStatic(
                        LocaleKeys.codeColonValue,
                        'Code: $inviteCode',
                        namedArgs: <String, String>{'code': inviteCode},
                      )
                    : ''));
    int daysRemaining = 14;
    final DateTime now = DateTime.now();
    if (item['expires_at'] != null) {
      final DateTime? expires = DateTime.tryParse(
        item['expires_at'].toString(),
      );
      if (expires != null) {
        daysRemaining = (expires.difference(now).inMinutes / 1440.0)
            .ceil()
            .clamp(0, 14);
      }
    } else if (item['created_at'] != null) {
      final DateTime? created = DateTime.tryParse(
        item['created_at'].toString(),
      );
      if (created != null) {
        daysRemaining = (14 - now.difference(created).inDays).clamp(0, 14);
      }
    }
    return CaregiverItem(
      id: id,
      name: status == 'Respond'
          ? (fromParent.isNotEmpty
                ? fromParent
                : AppLocale.trStatic(
                    LocaleKeys.familyInviteDefaultTitle,
                    'Family invite',
                  ))
          : (inviteCode.isNotEmpty && toEmail.isEmpty
                ? AppLocale.trStatic(
                    LocaleKeys.partnerInviteCodeParens,
                    'Partner invite code ($inviteCode)',
                    namedArgs: <String, String>{'code': inviteCode},
                  )
                : (role.isNotEmpty ? _localizeRoleDisplay(role) : toEmail)),
      email: displayEmail,
      role: role,
      status: status,
      daysRemaining: daysRemaining,
      inviteCode: inviteCode,
    );
  }

  String _localizeRoleDisplay(String raw) {
    switch (raw.trim()) {
      case 'Partner':
        return AppLocale.trStatic(LocaleKeys.rolePartner, 'Partner');
      case 'Parent':
        return AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
      case 'Co-Parent':
        return AppLocale.trStatic(LocaleKeys.roleCoParent, 'Co-Parent');
      case 'Primary Parent':
        return AppLocale.trStatic(
          LocaleKeys.rolePrimaryParent,
          'Primary Parent',
        );
      case 'Grandparent':
        return AppLocale.trStatic(LocaleKeys.roleGrandparent, 'Grandparent');
      case 'Nanny':
        return AppLocale.trStatic(LocaleKeys.roleNanny, 'Nanny');
      case 'Mother':
        return AppLocale.trStatic(LocaleKeys.roleMother, 'Mother');
      case 'Father':
        return AppLocale.trStatic(LocaleKeys.roleFather, 'Father');
      case 'Guardian':
        return AppLocale.trStatic(LocaleKeys.roleGuardian, 'Guardian');
      case 'Caregiver':
        return AppLocale.trStatic(LocaleKeys.roleCaregiver, 'Caregiver');
      case 'Other':
        return AppLocale.trStatic(LocaleKeys.otherLabel, 'Other');
      default:
        return raw;
    }
  }

  Future<void> leaveFamily() async {
    final UserModel? user = preferences.getUserModel();
    final ChildModel? child = preferences.getChildModel();
    final String currentUid = user?.uid ?? '';
    final String childId = child?.reference?.id ?? '';
    if (currentUid.isEmpty || childId.isEmpty) return;

    changeProps(leaveStatus: const ApiResultStatus.loading());

    final ApiResultStatus result = await CoParentRepo.instance.leaveChildFamily(
      childId: childId,
      userUid: currentUid,
    );

    result.whenOrNull(
      data: (_) {
        changeProps(leaveStatus: const ApiResultStatus.data(data: true));
      },
      error: (Exception err) {
        changeProps(leaveStatus: ApiResultStatus.error(error: err));
      },
    );
  }

  @override
  Future<void> close() {
    _childSubscription?.cancel();
    _permissionsSubscription?.cancel();
    _inviteSubscription?.cancel();
    _incomingInviteSubscription?.cancel();
    return super.close();
  }

  void changeProps({
    bool? isLoading,
    String? childName,
    bool? isCurrentUserOwner,
    List<CaregiverItem>? linkedCaregivers,
    List<CaregiverItem>? pendingInvites,
    List<CaregiverItem>? incomingInvites,
    ApiResultStatus? fetchStatus,
    ApiResultStatus? leaveStatus,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        childName: childName ?? state.childName,
        isCurrentUserOwner: isCurrentUserOwner ?? state.isCurrentUserOwner,
        linkedCaregivers: linkedCaregivers ?? state.linkedCaregivers,
        pendingInvites: pendingInvites ?? state.pendingInvites,
        incomingInvites: incomingInvites ?? state.incomingInvites,
        fetchStatus: fetchStatus ?? ApiResultStatus.initial(),
        leaveStatus: leaveStatus ?? ApiResultStatus.initial(),
      ),
    );
  }
}
