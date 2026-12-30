import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';

import 'invite_pending_state.dart';

/// Cubit managing Invite Pending (Screen 56).
class InvitePendingCubit extends Cubit<InvitePendingState> {
  InvitePendingCubit() : super(const InvitePendingState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const InvitePendingState());
  }

  static List<String> _labelsFromPermissions(CaregiverPermissionsModel p) {
    final List<String> out = <String>[];
    if (p.canViewSleep) {
      out.add(AppLocale.trStatic(LocaleKeys.sleep, 'Sleep'));
    }
    if (p.canViewFeeding) {
      out.add(AppLocale.trStatic(LocaleKeys.quickUpdateFeeding, 'Feeding'));
    }
    if (p.canViewBehaviour) {
      out.add(AppLocale.trStatic(LocaleKeys.behaviourTitle, 'Behaviour'));
    }
    if (p.canViewHealthNotes) {
      out.add(AppLocale.trStatic(LocaleKeys.quickUpdateHealth, 'Health'));
    }
    if (p.canViewVaccination) {
      out.add(AppLocale.trStatic(LocaleKeys.vaccinationTitle, 'Vaccination'));
    }
    if (p.canViewPlans) {
      out.add(
        AppLocale.trStatic(LocaleKeys.todaysPlanCurlyChip, "Today's plan"),
      );
    }
    if (p.canViewChildEssentials) {
      out.add(
        AppLocale.trStatic(LocaleKeys.childEssentialsTitle, 'Child essentials'),
      );
    }
    if (p.canViewFamilyNotes) {
      out.add(AppLocale.trStatic(LocaleKeys.notes, 'Family notes'));
    }
    if (p.canViewMentorSummaries) {
      out.add(
        AppLocale.trStatic(LocaleKeys.mentorshipFilterLabel, 'Mentorship'),
      );
    }
    return out;
  }

  void init({
    String? recipient,
    String? role,
    String? invitationId,
    String? childName,
    int? daysUntilExpiry,
  }) {
    final String resolvedRole =
        role ?? AppLocale.trStatic(LocaleKeys.roleCaregiver, 'Caregiver');
    final CaregiverPermissionsModel defaults =
        CaregiverPermissionsModel.defaultForRole(
          email: recipient ?? '',
          role: resolvedRole,
        );
    final List<String> defaultCategories = _labelsFromPermissions(defaults);
    changeProps(
      recipientEmail: recipient ?? '',
      role: resolvedRole,
      invitationId: invitationId ?? '',
      childName:
          childName ?? AppLocale.trStatic(LocaleKeys.yourChild, 'your child'),
      daysUntilExpiry: daysUntilExpiry ?? 14,
      sharedCategories: defaultCategories,
      isCancelled: false,
      isResending: false,
      actionStatus: const ApiResultStatus.initial(),
    );
    final String cleanInvId = (invitationId ?? '').trim();
    if (cleanInvId.isNotEmpty && Firebase.apps.isNotEmpty) {
      unawaited(
        _loadInvitationDetails(cleanInvId, resolvedRole, recipient ?? ''),
      );
    }
  }

  Future<void> _loadInvitationDetails(
    String invitationId,
    String fallbackRole,
    String recipient,
  ) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await FirebaseFirestore.instance
              .collection('co-parent-invitation')
              .doc(invitationId)
              .get();
      if (isClosed || !snap.exists || snap.data() == null) {
        return;
      }
      final Map<String, dynamic> data = snap.data()!;
      final dynamic rawPerms = data['permissions'];
      if (rawPerms is Map) {
        final Map<String, dynamic> permMap = Map<String, dynamic>.from(
          rawPerms,
        );
        permMap['role'] ??= data['role'] ?? fallbackRole;
        permMap['caregiver_email'] ??= data['to_parent'] ?? recipient;
        final CaregiverPermissionsModel parsed =
            CaregiverPermissionsModel.fromMap(permMap);
        changeProps(sharedCategories: _labelsFromPermissions(parsed));
      }
    } catch (_) {}
  }

  void changeProps({
    String? recipientEmail,
    String? role,
    String? invitationId,
    String? childName,
    int? daysUntilExpiry,
    List<String>? sharedCategories,
    bool? isResending,
    bool? isCancelled,
    ApiResultStatus? actionStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        recipientEmail: recipientEmail ?? state.recipientEmail,
        role: role ?? state.role,
        invitationId: invitationId ?? state.invitationId,
        childName: childName ?? state.childName,
        daysUntilExpiry: daysUntilExpiry ?? state.daysUntilExpiry,
        sharedCategories: sharedCategories ?? state.sharedCategories,
        isResending: isResending ?? state.isResending,
        isCancelled: isCancelled ?? state.isCancelled,
        actionStatus: actionStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> resendInvite() async {
    changeProps(
      isResending: true,
      actionStatus: const ApiResultStatus.loading(),
    );

    final String invId = state.invitationId.trim();
    if (invId.isEmpty) {
      changeProps(
        isResending: false,
        actionStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.missingInvitationIdError,
              'Missing invitation id',
            ),
          ),
        ),
      );
      return;
    }

    final ApiResultStatus result = await CoParentRepo.instance
        .sendInvitationEmail(
          toEmail: state.recipientEmail.trim(),
          fromParentName:
              preferences.getUserModel()?.parentName ??
              AppLocale.trStatic(LocaleKeys.roleParent, 'Parent'),
          childrenNames: state.childName.isNotEmpty
              ? state.childName
              : AppLocale.trStatic(LocaleKeys.yourChild, 'your child'),
          invitationId: invId,
        );

    result.whenOrNull(
      data: (_) {
        changeProps(
          isResending: false,
          daysUntilExpiry: 14,
          actionStatus: const ApiResultStatus.data(data: 'invite_resent'),
        );
      },
      error: (Exception err) {
        changeProps(
          isResending: false,
          actionStatus: ApiResultStatus.error(error: err),
        );
      },
    );
  }

  Future<void> cancelInvite() async {
    changeProps(actionStatus: const ApiResultStatus.loading());

    final String invId = state.invitationId.trim();
    if (invId.isEmpty) {
      changeProps(
        actionStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.missingInvitationIdError,
              'Missing invitation id',
            ),
          ),
        ),
      );
      return;
    }

    final ApiResultStatus result = await CoParentRepo.instance.cancelInvitation(
      invitationId: invId,
    );

    result.whenOrNull(
      data: (_) {
        changeProps(
          isCancelled: true,
          actionStatus: const ApiResultStatus.data(data: 'invite_cancelled'),
        );
      },
      error: (Exception err) {
        changeProps(actionStatus: ApiResultStatus.error(error: err));
      },
    );
  }
}
