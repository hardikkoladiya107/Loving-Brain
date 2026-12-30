import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';

import 'permissions_state.dart';

/// Cubit managing Caregiver Permissions (Screen 58).
/// Conforms to AGENTS.md Rule 4.2.
class PermissionsCubit extends Cubit<PermissionsState> {
  PermissionsCubit() : super(const PermissionsState());

  String? _caregiverId;
  String? _caregiverEmail;

  void reset() {
    _caregiverId = null;
    _caregiverEmail = null;
    if (isClosed) return;
    emit(const PermissionsState());
  }

  void init({
    String? caregiverName,
    String? role,
    String? caregiverId,
    String? caregiverEmail,
  }) {
    _caregiverId = caregiverId;
    _caregiverEmail = caregiverEmail;
    final String cleanRole = role ?? 'Partner';
    final String name =
        caregiverName ??
        AppLocale.trStatic(LocaleKeys.roleCaregiver, 'Caregiver');
    final String email =
        (caregiverEmail != null && caregiverEmail.trim().isNotEmpty)
        ? caregiverEmail.trim()
        : (name.contains('@')
              ? name
              : '${name.toLowerCase().replaceAll(' ', '')}@lovingbrain.test');

    Map<String, dynamic>? saved;
    final String childId = preferences.getChildModel()?.reference?.id ?? '';
    if (childId.isNotEmpty) {
      if (caregiverId != null && caregiverId.isNotEmpty) {
        saved ??= preferences.getCaregiverPermissions(
          '${childId}_$caregiverId',
        );
      }
      if (email.isNotEmpty) {
        saved ??= preferences.getCaregiverPermissions('${childId}_$email');
      }
    }
    if (caregiverId != null && caregiverId.isNotEmpty) {
      saved ??= preferences.getCaregiverPermissions(caregiverId);
    }
    if (saved == null && email.isNotEmpty) {
      saved = preferences.getCaregiverPermissions(email);
    }

    if (saved != null) {
      final CaregiverPermissionsModel p = CaregiverPermissionsModel.fromMap(
        saved,
      );
      changeProps(
        caregiverName: p.name ?? name,
        caregiverRole: p.role,
        sleepEnabled: p.canViewSleep,
        feedingEnabled: p.canViewFeeding,
        behaviourEnabled: p.canViewBehaviour,
        healthNotesEnabled: p.canViewHealthNotes,
        vaccinationEnabled: p.canViewVaccination,
        plansEnabled: p.canViewPlans,
        childEssentialsEnabled: p.canViewChildEssentials,
        familyNotesEnabled: p.canViewFamilyNotes,
        mentorshipEnabled: p.canViewMentorSummaries,
        saveStatus: const ApiResultStatus.initial(),
      );
    } else {
      final CaregiverPermissionsModel defaults =
          CaregiverPermissionsModel.defaultForRole(
            email: email,
            role: cleanRole,
            name: name,
          );
      changeProps(
        caregiverName: name,
        caregiverRole: cleanRole,
        sleepEnabled: defaults.canViewSleep,
        feedingEnabled: defaults.canViewFeeding,
        behaviourEnabled: defaults.canViewBehaviour,
        healthNotesEnabled: defaults.canViewHealthNotes,
        vaccinationEnabled: defaults.canViewVaccination,
        plansEnabled: defaults.canViewPlans,
        childEssentialsEnabled: defaults.canViewChildEssentials,
        familyNotesEnabled: defaults.canViewFamilyNotes,
        mentorshipEnabled: defaults.canViewMentorSummaries,
        saveStatus: const ApiResultStatus.initial(),
      );
    }

    if (childId.isNotEmpty) {
      _loadRemotePermissions(
        childId: childId,
        email: email,
        caregiverId: caregiverId,
        fallbackName: name,
        fallbackRole: cleanRole,
      );
    }
  }

  Future<void> _loadRemotePermissions({
    required String childId,
    required String email,
    String? caregiverId,
    required String fallbackName,
    required String fallbackRole,
  }) async {
    try {
      final CollectionReference<Map<String, dynamic>> col = FirebaseFirestore
          .instance
          .collection('children')
          .doc(childId)
          .collection('caregiver_permissions');

      DocumentSnapshot<Map<String, dynamic>>? snap;
      if (caregiverId != null && caregiverId.isNotEmpty) {
        snap = await col.doc(caregiverId).get();
      }
      if ((snap == null || !snap.exists) && email.isNotEmpty) {
        snap = await col.doc(email).get();
      }

      if (snap != null && snap.exists && snap.data() != null) {
        final CaregiverPermissionsModel p = CaregiverPermissionsModel.fromMap(
          snap.data()!,
        );
        final Map<String, dynamic> pMap = p.toMap();
        final String currentUid = preferences.getUserModel()?.uid?.trim() ?? '';
        final String currentEmail =
            preferences.getUserModel()?.email?.trim().toLowerCase() ?? '';
        final bool isSelfTarget =
            (caregiverId != null &&
                caregiverId.isNotEmpty &&
                caregiverId == currentUid) ||
            (email.isNotEmpty && email.toLowerCase() == currentEmail);
        if (isSelfTarget) {
          await preferences.saveCaregiverPermissions(pMap);
        }
        if (email.isNotEmpty) {
          await preferences.putString(
            'caregiver_permissions_${childId}_$email',
            json.encode(pMap),
          );
        }
        if (caregiverId != null && caregiverId.isNotEmpty) {
          await preferences.putString(
            'caregiver_permissions_$caregiverId',
            json.encode(pMap),
          );
          await preferences.putString(
            'caregiver_permissions_${childId}_$caregiverId',
            json.encode(pMap),
          );
        }
        if (!isClosed) {
          changeProps(
            caregiverName: p.name ?? fallbackName,
            caregiverRole: p.role.isNotEmpty ? p.role : fallbackRole,
            sleepEnabled: p.canViewSleep,
            feedingEnabled: p.canViewFeeding,
            behaviourEnabled: p.canViewBehaviour,
            healthNotesEnabled: p.canViewHealthNotes,
            vaccinationEnabled: p.canViewVaccination,
            plansEnabled: p.canViewPlans,
            childEssentialsEnabled: p.canViewChildEssentials,
            familyNotesEnabled: p.canViewFamilyNotes,
            mentorshipEnabled: p.canViewMentorSummaries,
          );
        }
      }
    } catch (_) {}
  }

  void changeProps({
    String? caregiverName,
    String? caregiverRole,
    bool? sleepEnabled,
    bool? feedingEnabled,
    bool? behaviourEnabled,
    bool? healthNotesEnabled,
    bool? vaccinationEnabled,
    bool? plansEnabled,
    bool? childEssentialsEnabled,
    bool? familyNotesEnabled,
    bool? mentorshipEnabled,
    bool? isSaving,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        caregiverName: caregiverName ?? state.caregiverName,
        caregiverRole: caregiverRole ?? state.caregiverRole,
        sleepEnabled: sleepEnabled ?? state.sleepEnabled,
        feedingEnabled: feedingEnabled ?? state.feedingEnabled,
        behaviourEnabled: behaviourEnabled ?? state.behaviourEnabled,
        healthNotesEnabled: healthNotesEnabled ?? state.healthNotesEnabled,
        vaccinationEnabled: vaccinationEnabled ?? state.vaccinationEnabled,
        plansEnabled: plansEnabled ?? state.plansEnabled,
        childEssentialsEnabled:
            childEssentialsEnabled ?? state.childEssentialsEnabled,
        familyNotesEnabled: familyNotesEnabled ?? state.familyNotesEnabled,
        mentorshipEnabled: mentorshipEnabled ?? state.mentorshipEnabled,
        isSaving: isSaving ?? state.isSaving,
        saveStatus: saveStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  void toggleSleep() => changeProps(sleepEnabled: !state.sleepEnabled);
  void toggleFeeding() => changeProps(feedingEnabled: !state.feedingEnabled);
  void toggleBehaviour() =>
      changeProps(behaviourEnabled: !state.behaviourEnabled);
  void toggleHealthNotes() =>
      changeProps(healthNotesEnabled: !state.healthNotesEnabled);
  void toggleVaccination() =>
      changeProps(vaccinationEnabled: !state.vaccinationEnabled);
  void togglePlans() => changeProps(plansEnabled: !state.plansEnabled);
  void toggleChildEssentials() =>
      changeProps(childEssentialsEnabled: !state.childEssentialsEnabled);
  void toggleFamilyNotes() =>
      changeProps(familyNotesEnabled: !state.familyNotesEnabled);
  void toggleMentorship() =>
      changeProps(mentorshipEnabled: !state.mentorshipEnabled);

  Future<bool> savePermissions() async {
    changeProps(isSaving: true, saveStatus: const ApiResultStatus.loading());

    final ChildModel? child = preferences.getChildModel();
    final String ownerUid = child == null
        ? ''
        : FamilyMembershipHelpers.resolvePrimaryParentUid(
            primaryParentUid: child.primaryParentUid,
            parentReferenceIds: child.parentReferenceIds ?? const <String>[],
          );
    final String targetId = _caregiverId ?? '';
    if (ownerUid.isNotEmpty && targetId.isNotEmpty && targetId == ownerUid) {
      changeProps(
        isSaving: false,
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.cannotModifyPrimaryParentAccess,
              "Cannot modify the primary parent's access.",
            ),
          ),
        ),
      );
      return false;
    }

    final String name = state.caregiverName;
    final String email =
        (_caregiverEmail != null && _caregiverEmail!.trim().isNotEmpty)
        ? _caregiverEmail!.trim()
        : (name.contains('@')
              ? name
              : '${name.toLowerCase().replaceAll(' ', '')}@lovingbrain.test');

    final CaregiverPermissionsModel permissionsModel =
        CaregiverPermissionsModel(
          caregiverEmail: email,
          name: name,
          role: state.caregiverRole,
          canViewSleep: state.sleepEnabled,
          canViewFeeding: state.feedingEnabled,
          canViewBehaviour: state.behaviourEnabled,
          canViewHealthNotes: state.healthNotesEnabled,
          canViewVaccination: state.vaccinationEnabled,
          canViewPlans: state.plansEnabled,
          canViewChildEssentials: state.childEssentialsEnabled,
          canViewFamilyNotes: state.familyNotesEnabled,
          canViewMentorSummaries: state.mentorshipEnabled,
        );

    final String childId = child?.reference?.id ?? '';
    final Map<String, dynamic> pMap = permissionsModel.toMap();
    final String currentUid = preferences.getUserModel()?.uid?.trim() ?? '';
    final String currentEmail =
        preferences.getUserModel()?.email?.trim().toLowerCase() ?? '';
    final bool isSelfTarget =
        (_caregiverId != null &&
            _caregiverId!.isNotEmpty &&
            _caregiverId == currentUid) ||
        (email.isNotEmpty && email.toLowerCase() == currentEmail);
    if (isSelfTarget) {
      await preferences.saveCaregiverPermissions(pMap);
    }
    if (email.isNotEmpty) {
      await preferences.putString(
        'caregiver_permissions_$email',
        json.encode(pMap),
      );
      if (childId.isNotEmpty) {
        await preferences.putString(
          'caregiver_permissions_${childId}_$email',
          json.encode(pMap),
        );
      }
    }
    if (_caregiverId != null && _caregiverId!.isNotEmpty) {
      await preferences.putString(
        'caregiver_permissions_$_caregiverId',
        json.encode(pMap),
      );
      if (childId.isNotEmpty) {
        await preferences.putString(
          'caregiver_permissions_${childId}_$_caregiverId',
          json.encode(pMap),
        );
      }
    }

    if (childId.isNotEmpty) {
      try {
        final CollectionReference<Map<String, dynamic>> col = FirebaseFirestore
            .instance
            .collection('children')
            .doc(childId)
            .collection('caregiver_permissions');
        final String permDocId =
            (_caregiverId != null && _caregiverId!.isNotEmpty)
            ? _caregiverId!
            : email;
        if (permDocId.isNotEmpty) {
          await col.doc(permDocId).set(<String, dynamic>{
            ...pMap,
            if (_caregiverId != null && _caregiverId!.isNotEmpty)
              'caregiver_uid': _caregiverId!,
          }, SetOptions(merge: true));
          if (_caregiverId != null &&
              _caregiverId!.isNotEmpty &&
              email.isNotEmpty &&
              email != _caregiverId) {
            try {
              await col.doc(email).delete();
            } catch (_) {}
          }
        }
      } catch (_) {
        changeProps(
          isSaving: false,
          saveStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.failedToSyncPermissionsCloud,
                'Failed to sync permissions to cloud. Please try again.',
              ),
            ),
          ),
        );
        return false;
      }
    }

    changeProps(
      isSaving: false,
      saveStatus: const ApiResultStatus.data(data: 'permissions_saved'),
    );
    return true;
  }

  Future<bool> revokeAccess() async {
    changeProps(isSaving: true, saveStatus: const ApiResultStatus.loading());

    final ChildModel? child = preferences.getChildModel();
    final String ownerUid = child == null
        ? ''
        : FamilyMembershipHelpers.resolvePrimaryParentUid(
            primaryParentUid: child.primaryParentUid,
            parentReferenceIds: child.parentReferenceIds ?? const <String>[],
          );
    final String targetId = _caregiverId ?? '';
    if (ownerUid.isNotEmpty && targetId.isNotEmpty && targetId == ownerUid) {
      changeProps(
        isSaving: false,
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.cannotRevokePrimaryParentAccess,
              "Cannot revoke the primary parent's access.",
            ),
          ),
        ),
      );
      return false;
    }

    final String name = state.caregiverName;
    final String email =
        _caregiverEmail ??
        (name.contains('@')
            ? name
            : '${name.toLowerCase().replaceAll(' ', '')}@lovingbrain.test');

    final CaregiverPermissionsModel revoked = CaregiverPermissionsModel(
      caregiverEmail: email,
      name: name,
      role: state.caregiverRole,
      canViewSleep: false,
      canViewBehaviour: false,
      canViewHealthNotes: false,
      canViewPlans: false,
      canViewMentorSummaries: false,
    );

    await preferences.saveCaregiverPermissions(revoked.toMap());

    final String childId = child?.reference?.id ?? '';
    String partnerId =
        _caregiverId ?? preferences.getUserModel()?.partnerUserId ?? '';
    if (partnerId.isEmpty &&
        child != null &&
        child.parentReferenceIds != null) {
      final String myUid = preferences.getUserModel()?.uid ?? '';
      for (final String pid in child.parentReferenceIds!) {
        if (pid.isNotEmpty && pid != myUid) {
          partnerId = pid;
          break;
        }
      }
    }

    if (childId.isEmpty || partnerId.isEmpty) {
      changeProps(
        isSaving: false,
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.missingCaregiverOrChild,
              'Missing caregiver or child.',
            ),
          ),
        ),
      );
      return false;
    }

    try {
      final ApiResultStatus result = await CoParentRepo.instance
          .revokeCaregiver(childId: childId, targetUid: partnerId);
      bool ok = false;
      result.whenOrNull(
        data: (_) => ok = true,
        error: (Exception err) {
          changeProps(
            isSaving: false,
            saveStatus: ApiResultStatus.error(error: err),
          );
        },
      );
      if (!ok) return false;

      if (child != null && child.parentReferenceIds != null) {
        final List<String> updatedParents = List<String>.from(
          child.parentReferenceIds!,
        )..remove(partnerId);
        final ChildModel updatedChild = child.copyWith(
          parentReferenceIds: updatedParents,
        );
        await preferences.saveChildModel(updatedChild);
        await preferences.saveDefaultChildModel(updatedChild);
      }

      changeProps(
        isSaving: false,
        saveStatus: const ApiResultStatus.data(data: 'access_revoked'),
      );
      return true;
    } catch (e) {
      changeProps(
        isSaving: false,
        saveStatus: ApiResultStatus.error(
          error: e is Exception ? e : Exception(e.toString()),
        ),
      );
      return false;
    }
  }
}
