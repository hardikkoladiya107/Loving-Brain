import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/repo/user_repo.dart';

import 'family_home_state.dart';

class FamilyHomeCubit extends Cubit<FamilyHomeState> {
  FamilyHomeCubit() : super(const FamilyHomeState());

  void changeProps({
    bool? isLoading,
    String? childId,
    String? childName,
    String? connectedLeadLabel,
    int? connectedCount,
    int? pendingCount,
    bool? canViewSleep,
    bool? canViewFeeding,
    bool? canViewPlans,
    bool? canViewChildEssentials,
    bool? canViewFamilyNotes,
    SleepLogModel? latestSleep,
    bool clearLatestSleep = false,
    FeedingLogModel? latestFeeding,
    bool clearLatestFeeding = false,
    String? nextVisitLabel,
    String? nextVisitSourceLabel,
    List<QuickNoteModel>? sharedNotes,
    ApiResultStatus? noteSaveStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        childId: childId ?? state.childId,
        childName: childName ?? state.childName,
        connectedLeadLabel: connectedLeadLabel ?? state.connectedLeadLabel,
        connectedCount: connectedCount ?? state.connectedCount,
        pendingCount: pendingCount ?? state.pendingCount,
        canViewSleep: canViewSleep ?? state.canViewSleep,
        canViewFeeding: canViewFeeding ?? state.canViewFeeding,
        canViewPlans: canViewPlans ?? state.canViewPlans,
        canViewChildEssentials:
            canViewChildEssentials ?? state.canViewChildEssentials,
        canViewFamilyNotes: canViewFamilyNotes ?? state.canViewFamilyNotes,
        latestSleep: clearLatestSleep
            ? null
            : (latestSleep ?? state.latestSleep),
        latestFeeding: clearLatestFeeding
            ? null
            : (latestFeeding ?? state.latestFeeding),
        nextVisitLabel: nextVisitLabel ?? state.nextVisitLabel,
        nextVisitSourceLabel:
            nextVisitSourceLabel ?? state.nextVisitSourceLabel,
        sharedNotes: sharedNotes ?? state.sharedNotes,
        noteSaveStatus: noteSaveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const FamilyHomeState());
  }

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final UserModel? user = preferences.getUserModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    final String childName = (child?.childName?.trim().isNotEmpty ?? false)
        ? child!.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final CaregiverPermissionsModel? perms =
        (child == null || (child.parentReferenceIds?.isEmpty ?? true))
        ? null
        : TodayLogRepo.instance.resolveCurrentCaregiverPermissions();
    final bool allowSleep = perms?.canViewSleep ?? true;
    final bool allowFeeding = perms?.canViewFeeding ?? true;
    final bool allowPlans = perms?.canViewPlans ?? true;
    final bool allowVaccination = perms?.canViewVaccination ?? true;
    final bool allowEssentials = perms?.canViewChildEssentials ?? true;
    final bool allowNotes = perms?.canViewFamilyNotes ?? true;

    final int parentCount = child?.parentReferenceIds?.length ?? 1;
    final String selfName = user?.parentName?.trim().isNotEmpty == true
        ? user!.parentName!.trim()
        : AppLocale.trStatic(LocaleKeys.youSelfPronoun, 'You');
    String connectedLabel = parentCount > 1
        ? AppLocale.trStatic(
            LocaleKeys.caregiversConnectedCount,
            '$parentCount caregivers connected',
            namedArgs: <String, String>{'count': parentCount.toString()},
          )
        : AppLocale.trStatic(
            LocaleKeys.primaryParentWithName,
            '$selfName · Primary parent',
            namedArgs: <String, String>{'name': selfName},
          );

    final String selfUid = user?.uid?.trim() ?? '';
    final List<String> linkedCandidates =
        <String>[
              ...(child?.parentReferenceIds ?? const <String>[]),
              ...(user?.linkedUserIds ?? const <String>[]),
              if (user?.partnerUserId?.trim().isNotEmpty == true)
                user!.partnerUserId!.trim(),
            ]
            .where((String id) => id.trim().isNotEmpty && id.trim() != selfUid)
            .toSet()
            .toList();

    if (linkedCandidates.isNotEmpty) {
      try {
        final UserModel? partner = await UserRepo.instance.getUserById(
          uid: linkedCandidates.first,
        );
        final String pName = partner?.parentName?.trim() ?? '';
        final String rel = partner?.relationshipToChild?.trim() ?? '';
        if (pName.isNotEmpty) {
          connectedLabel = rel.isNotEmpty
              ? AppLocale.trStatic(
                  LocaleKeys.nameWithRelation,
                  '$pName · $rel',
                  namedArgs: <String, String>{
                    'name': pName,
                    'relation': _localizeRelationName(rel),
                  },
                )
              : pName;
        }
      } catch (_) {}
    }

    changeProps(
      isLoading: true,
      childId: childId,
      childName: childName,
      connectedLeadLabel: connectedLabel,
      connectedCount: parentCount,
      canViewSleep: allowSleep,
      canViewFeeding: allowFeeding,
      canViewPlans: allowPlans,
      canViewChildEssentials: allowEssentials,
      canViewFamilyNotes: allowNotes,
    );

    SleepLogModel? sleepLog;
    FeedingLogModel? feedingLog;
    List<QuickNoteModel> notes = <QuickNoteModel>[];
    String visitText = '';
    String visitBadge = '';

    if (childId.isNotEmpty) {
      await Future.wait<void>(<Future<void>>[
        if (allowSleep)
          TodayLogRepo.instance
              .getRecentSleepLogs(childId, limit: 5)
              .then((ApiResultStatus<List<SleepLogModel>> res) {
                if (res is Data<List<SleepLogModel>> && res.data.isNotEmpty) {
                  sleepLog = res.data.first;
                }
              })
              .catchError((_) {}),
        if (allowFeeding)
          TodayLogRepo.instance
              .getRecentFeedingLogs(childId, limit: 5)
              .then((ApiResultStatus<List<FeedingLogModel>> res) {
                if (res is Data<List<FeedingLogModel>> && res.data.isNotEmpty) {
                  feedingLog = res.data.first;
                }
              })
              .catchError((_) {}),
        if (allowNotes)
          TodayLogRepo.instance
              .getSharedFamilyNotes(childId, limit: 10)
              .then((ApiResultStatus<List<QuickNoteModel>> res) {
                if (res is Data<List<QuickNoteModel>>) {
                  notes = res.data;
                }
              })
              .catchError((_) {}),
      ]);

      final CarePartnerSnapshot? snap = CarePartnerRepo.instance
          .cachedSnapshotFor(childId: childId);
      if (snap != null && (allowPlans || allowVaccination)) {
        final DateTime? booked = allowPlans
            ? snap.visits
                  .where((ClinicVisitModel v) => v.bookedAt != null)
                  .map((ClinicVisitModel v) => v.bookedAt)
                  .firstOrNull
            : null;
        if (booked != null) {
          final String followUp = AppLocale.trStatic(
            LocaleKeys.followUpReminderLabel,
            'Follow-up reminder',
          );
          visitText = '${AppLocale.formatDate(booked, 'd MMM')} · $followUp';
          visitBadge = AppLocale.trStatic(
            LocaleKeys.sharedStatusLabel,
            'Shared',
          );
        } else if (allowVaccination && snap.careEvents.isNotEmpty) {
          final ChildCareEventModel firstOpen = snap.careEvents.firstWhere(
            (ChildCareEventModel e) => !e.isFullyDone,
            orElse: () => snap.careEvents.first,
          );
          final DateTime? target =
              firstOpen.effectiveConfirmedAppointment ??
              firstOpen.recommendedWindowStart;
          if (target != null) {
            final String stageLabel = AppLocale.localizeCareStageLabel(
              firstOpen.resolvedStageId,
              firstOpen.displayLabel,
            );
            visitText =
                '${AppLocale.formatDate(target, 'd MMM')} · $stageLabel';
            visitBadge = AppLocale.trStatic(
              LocaleKeys.sharedStatusLabel,
              'Shared',
            );
          }
        }
      }
    }

    changeProps(
      isLoading: false,
      latestSleep: sleepLog,
      clearLatestSleep: sleepLog == null,
      latestFeeding: feedingLog,
      clearLatestFeeding: feedingLog == null,
      nextVisitLabel: visitText,
      nextVisitSourceLabel: visitBadge,
      sharedNotes: notes,
    );
  }

  String _localizeRelationName(String raw) {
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
      case 'Mother':
        return AppLocale.trStatic(LocaleKeys.roleMother, 'Mother');
      case 'Father':
        return AppLocale.trStatic(LocaleKeys.roleFather, 'Father');
      case 'Guardian':
        return AppLocale.trStatic(LocaleKeys.roleGuardian, 'Guardian');
      case 'Caregiver':
        return AppLocale.trStatic(LocaleKeys.roleCaregiver, 'Caregiver');
      case 'Grandparent':
        return AppLocale.trStatic(LocaleKeys.roleGrandparent, 'Grandparent');
      case 'Nanny':
        return AppLocale.trStatic(LocaleKeys.roleNanny, 'Nanny');
      case 'Other':
        return AppLocale.trStatic(LocaleKeys.otherLabel, 'Other');
      default:
        return raw;
    }
  }

  Future<bool> addFamilyNote(String noteText) async {
    final String cid = state.childId.isNotEmpty
        ? state.childId
        : (TodayLogRepo.instance.resolveActiveChildId() ?? 'local_child');
    changeProps(noteSaveStatus: const ApiResultStatus.loading());
    final String author = TodayLogRepo.instance.resolveCaregiverLabel();
    final String clean = noteText.trim();
    if (clean.isEmpty) {
      changeProps(
        noteSaveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.writeShortFamilyNoteError,
              'Please write a short note for your family.',
            ),
          ),
        ),
      );
      return false;
    }

    final QuickNoteModel optimistic = QuickNoteModel(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      note: clean,
      timestamp: DateTime.now(),
      userId: preferences.getUserModel()?.uid,
      childId: cid,
      createdAt: DateTime.now(),
      authorName: author,
      isSharedFamilyNote: true,
    );

    if (state.childId.isNotEmpty) {
      final ApiResultStatus<String> res = await TodayLogRepo.instance
          .addSharedFamilyNote(childId: cid, noteText: clean);
      if (res is Error<String>) {
        changeProps(noteSaveStatus: res);
        return false;
      }
    }

    final List<QuickNoteModel> nextNotes = <QuickNoteModel>[
      optimistic,
      ...state.sharedNotes,
    ];
    changeProps(
      sharedNotes: nextNotes,
      noteSaveStatus: const ApiResultStatus<String>.data(data: 'note_saved'),
    );
    return true;
  }
}
