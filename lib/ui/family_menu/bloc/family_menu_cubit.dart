import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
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
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inviteSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _incomingInviteSubscription;

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String? childName = child?.childName?.trim();
    final String cName = (childName != null && childName.isNotEmpty)
        ? childName
        : 'your child';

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
    _inviteSubscription?.cancel();
    _inviteSubscription = null;
    _incomingInviteSubscription?.cancel();
    _incomingInviteSubscription = null;
    emit(const FamilyMenuState());
  }

  void _setupStreams(String? childId, String? userEmail) {
    _childSubscription?.cancel();
    _inviteSubscription?.cancel();
    _incomingInviteSubscription?.cancel();

    if (childId != null && childId.isNotEmpty) {
      try {
        _childSubscription = FirebaseFirestore.instance
            .collection('children')
            .doc(childId)
            .snapshots()
            .listen((DocumentSnapshot<Map<String, dynamic>> snap) {
              if (!isClosed) {
                _loadCaregivers();
              }
            }, onError: (_) {});
      } catch (_) {}
    }

    final String? uid = preferences.getUserModel()?.uid;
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
    // Refresh child doc from Firestore first so owner determination uses the
    // latest `primary_parent_uid` and `parent_reference_ids`.
    if (child?.reference != null) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> snap =
            await (child!.reference as DocumentReference<Map<String, dynamic>>)
                .get();
        if (snap.exists && snap.data() != null) {
          child = ChildModel.fromJson(snap.data()!, snap.reference);
          await preferences.saveChildModel(child);
        }
      } catch (_) {}
    }

    final String currentUid = user?.uid ?? '';
    String ownerUid = '';
    if (child != null) {
      ownerUid = FamilyMembershipHelpers.resolvePrimaryParentUid(
        primaryParentUid: child.primaryParentUid,
        parentReferenceIds: child.parentReferenceIds ?? const <String>[],
      );
    }
    if (ownerUid.isEmpty) ownerUid = currentUid;
    final bool isCurrentUserOwner =
        currentUid.isNotEmpty && currentUid == ownerUid;

    final String childId = child?.reference?.id ?? '';
    if (childId.isNotEmpty) {
      try {
        final QuerySnapshot<Map<String, dynamic>> permsSnap =
            await FirebaseFirestore.instance
                .collection('children')
                .doc(childId)
                .collection('caregiver_permissions')
                .get();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> pDoc
            in permsSnap.docs) {
          final Map<String, dynamic> sanitizedData = Map<String, dynamic>.from(
            OfflineSyncRepo.sanitizeForJson(pDoc.data()) as Map,
          );
          await preferences.saveCaregiverPermissions(sanitizedData);
          await preferences.putString(
            'caregiver_permissions_${pDoc.id}',
            json.encode(sanitizedData),
          );
        }
      } catch (_) {}
    }

    // List every linked parent on the active child (not a single partner_user_id).
    final List<String> parentIds = child?.parentReferenceIds ?? <String>[];
    for (final String pid in parentIds) {
      if (pid.isEmpty || pid == currentUid) continue;
      UserModel? partnerUser;
      try {
        partnerUser = await UserRepo.instance.getUserById(uid: pid);
      } catch (_) {}

      final String? partnerName = partnerUser?.parentName?.trim();
      final String? dispName = partnerUser?.displayName?.trim();
      final String? rel = partnerUser?.relationshipToChild?.trim();
      final String email = partnerUser?.email ?? partnerUser?.parentEmail ?? '';
      final String emailLocal = email.contains('@')
          ? email.split('@')[0].toLowerCase()
          : '';

      String name = 'Partner';
      if (partnerName != null &&
          partnerName.isNotEmpty &&
          partnerName.toLowerCase() != emailLocal) {
        name = partnerName;
      } else if (rel != null && rel.isNotEmpty) {
        name = rel;
      } else if (dispName != null &&
          dispName.isNotEmpty &&
          !dispName.contains('@') &&
          dispName.toLowerCase() != emailLocal &&
          dispName != 'Parent') {
        name = dispName;
      } else {
        name = rel?.isNotEmpty == true ? rel! : 'Co-Parent';
      }
      final bool isPartnerOwner = pid == ownerUid;

      linked.add(
        CaregiverItem(
          id: pid,
          name: name,
          email: email,
          role:
              partnerUser?.relationshipToChild ??
              (isPartnerOwner ? 'Primary Parent' : 'Co-Parent'),
          status: isPartnerOwner ? 'Primary Parent' : 'Linked',
          isOwner: isPartnerOwner,
        ),
      );
    }

    final List<CaregiverItem> pending = <CaregiverItem>[];
    final String? userEmail = user?.email?.trim();
    if (userEmail != null && userEmail.isNotEmpty) {
      final ApiResultStatus<List<Map<String, dynamic>>> pendingRes =
          await CoParentRepo.instance.getPendingInvitations(
            fromEmail: userEmail,
          );
      pendingRes.whenOrNull(
        data: (List<Map<String, dynamic>> items) {
          for (final Map<String, dynamic> item in items) {
            pending.add(
              _caregiverFromInvite(item, status: 'Awaiting response'),
            );
          }
        },
      );
    }

    final List<CaregiverItem> incoming = <CaregiverItem>[];
    final List<Map<String, dynamic>> incomingDocs = await CoParentRepo.instance
        .getIncomingPendingInvitations();
    for (final Map<String, dynamic> item in incomingDocs) {
      incoming.add(_caregiverFromInvite(item, status: 'Respond'));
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
    final String fromParent = item['from_parent'] as String? ?? '';
    final String role = item['role'] as String? ?? 'Co-Parent';
    final String displayEmail = status == 'Respond' && fromParent.isNotEmpty
        ? fromParent
        : toEmail;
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
          ? (fromParent.isNotEmpty ? fromParent : 'Family invite')
          : (role.isNotEmpty ? role : toEmail),
      email: displayEmail,
      role: role,
      status: status,
      daysRemaining: daysRemaining,
    );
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
