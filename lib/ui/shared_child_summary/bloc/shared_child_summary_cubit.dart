import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/active_experiment_model.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/experiment_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/repo/user_repo.dart';

import 'shared_child_summary_state.dart';

/// Cubit managing Shared Child Summary / Handover View (Screen 52).
/// Conforms to AGENTS.md Rule 4.2.
class SharedChildSummaryCubit extends Cubit<SharedChildSummaryState> {
  SharedChildSummaryCubit() : super(const SharedChildSummaryState());

  void reset() {
    if (isClosed) return;
    emit(const SharedChildSummaryState());
  }

  Future<void> init() async {
    changeProps(isLoading: true, fetchStatus: const ApiResultStatus.loading());

    final ChildModel? child = preferences.getChildModel();
    final String? childName = child?.childName?.trim();
    final String cName = (childName != null && childName.isNotEmpty)
        ? childName
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final UserModel? user = preferences.getUserModel();
    String pName = AppLocale.trStatic(LocaleKeys.roleCoParent, 'Co-Parent');
    final String selfUid = user?.uid?.trim() ?? '';
    final List<String> partnerCandidates =
        <String>[
              ...(child?.parentReferenceIds ?? const <String>[]),
              ...(user?.linkedUserIds ?? const <String>[]),
              if (user?.partnerUserId?.trim().isNotEmpty == true)
                user!.partnerUserId!.trim(),
            ]
            .where((String id) => id.trim().isNotEmpty && id.trim() != selfUid)
            .toSet()
            .toList();
    final String? partnerId = partnerCandidates.isNotEmpty
        ? partnerCandidates.first
        : null;
    if (partnerId != null && partnerId.isNotEmpty) {
      try {
        final UserModel? partnerUser = await UserRepo.instance.getUserById(
          uid: partnerId,
        );
        final String? partnerParentName = partnerUser?.parentName?.trim();
        if (partnerParentName != null && partnerParentName.isNotEmpty) {
          pName = partnerParentName;
        } else if (partnerUser?.relationshipToChild?.isNotEmpty == true) {
          pName = partnerUser!.relationshipToChild!;
        } else {
          pName = AppLocale.trStatic(
            LocaleKeys.coParentFallbackRole,
            'Co-parent',
          );
        }
      } catch (_) {}
    }

    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';

    final bool canViewSleep = TodayLogRepo.instance
        .canCurrentCaregiverViewSleep();
    final bool canViewPlans = TodayLogRepo.instance
        .canCurrentCaregiverViewPlans();
    List<SleepLogModel> recentSleep = <SleepLogModel>[];
    List<HandoverLogItem> updates = <HandoverLogItem>[];
    if (childId.isNotEmpty && canViewSleep) {
      final ApiResultStatus<List<SleepLogModel>> sleepResult =
          await TodayLogRepo.instance.getRecentSleepLogs(childId, limit: 7);
      if (sleepResult is Data<List<SleepLogModel>> &&
          sleepResult.data.isNotEmpty) {
        recentSleep = sleepResult.data;
        for (int i = 0; i < sleepResult.data.length && i < 3; i++) {
          final SleepLogModel log = sleepResult.data[i];
          final bool isPartner =
              (log.userId != null &&
              user?.uid != null &&
              log.userId != user!.uid);
          final String authorName = isPartner
              ? pName
              : AppLocale.trStatic(LocaleKeys.you, 'You');
          final DateTime logTimestamp = log.createdAt ?? log.bedTime;
          final String timeAgo = _formatRelativeTime(logTimestamp);
          final String action = (log.durationMinutes ?? 0) > 0
              ? AppLocale.trStatic(
                  LocaleKeys.loggedSleepMinutesAction,
                  'logged sleep (${log.durationMinutes}m)',
                  namedArgs: <String, String>{
                    'minutes': '${log.durationMinutes}',
                  },
                )
              : AppLocale.trStatic(
                  LocaleKeys.loggedBedtimeAction,
                  'logged bedtime',
                );

          updates.add(
            HandoverLogItem(
              authorName: authorName,
              isPartner: isPartner,
              actionDescription: action,
              timeAgo: timeAgo,
            ),
          );
        }
      }
    }

    String resolvedPlanTitle;
    String resolvedPlanSubtitle;
    if (!canViewPlans || !canViewSleep) {
      resolvedPlanTitle = AppLocale.trStatic(
        LocaleKeys.sleepRecordsRestrictedPrivacy,
        'Sleep records are restricted by parent privacy settings.',
      );
      resolvedPlanSubtitle = '';
    } else if (recentSleep.isNotEmpty) {
      final SleepForecastResult forecast =
          EnergyBridgeSleepCalculator.calculate(
            child: child,
            sleepLogs: recentSleep,
          );
      final TonightPlanStep? leadStep = forecast.planSteps.isNotEmpty
          ? forecast.planSteps.first
          : null;
      resolvedPlanTitle = leadStep != null
          ? '${leadStep.title} · ${leadStep.timeLabel}'
          : forecast.bedtimeEstimate;
      resolvedPlanSubtitle =
          '${forecast.windowStart} – ${forecast.windowEnd} · ${forecast.reason}';
    } else {
      resolvedPlanTitle = AppLocale.trStatic(
        LocaleKeys.logSleepForTodaysPlan,
        'Log sleep to see today\'s plan',
      );
      resolvedPlanSubtitle = AppLocale.trStatic(
        LocaleKeys.addSleepUpdateForForecast,
        'Add a sleep update to see a likely bedtime window.',
      );
    }

    String resolvedFocus = AppLocale.trStatic(
      LocaleKeys.noActiveWeeklyFocusYet,
      'No active weekly focus yet.',
    );
    if (canViewPlans && childId.isNotEmpty) {
      final ApiResultStatus<ActiveExperimentModel?> expRes =
          await ExperimentRepo.instance.getActiveExperiment(childId: childId);
      if (expRes is Data<ActiveExperimentModel?> && expRes.data != null) {
        resolvedFocus = expRes.data!.changeTitle;
      }
    }

    changeProps(
      isLoading: false,
      childName: cName,
      partnerName: pName,
      todaysPlanTitle: resolvedPlanTitle,
      todaysPlanSubtitle: resolvedPlanSubtitle,
      activeWeeklyFocus: resolvedFocus,
      recentUpdates: updates,
      fetchStatus: const ApiResultStatus.data(data: null),
    );
  }

  void changeProps({
    bool? isLoading,
    String? childName,
    String? partnerName,
    String? todaysPlanTitle,
    String? todaysPlanSubtitle,
    List<HandoverLogItem>? recentUpdates,
    String? activeWeeklyFocus,
    String? handoverNote,
    ApiResultStatus? fetchStatus,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        childName: childName ?? state.childName,
        partnerName: partnerName ?? state.partnerName,
        todaysPlanTitle: todaysPlanTitle ?? state.todaysPlanTitle,
        todaysPlanSubtitle: todaysPlanSubtitle ?? state.todaysPlanSubtitle,
        recentUpdates: recentUpdates ?? state.recentUpdates,
        activeWeeklyFocus: activeWeeklyFocus ?? state.activeWeeklyFocus,
        handoverNote: handoverNote ?? state.handoverNote,
        fetchStatus: fetchStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  String _formatRelativeTime(DateTime? time) {
    if (time == null) {
      return AppLocale.trStatic(LocaleKeys.recentlyLabel, 'recently');
    }
    final Duration diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) {
      final int m = diff.inMinutes;
      return m <= 1
          ? AppLocale.trStatic(LocaleKeys.justNowLower, 'just now')
          : AppLocale.trStatic(
              LocaleKeys.minutesAgoWordShort,
              '$m min ago',
              namedArgs: <String, String>{'m': '$m'},
            );
    } else if (diff.inHours < 24) {
      final int h = diff.inHours;
      return h == 1
          ? AppLocale.trStatic(LocaleKeys.timeAgoHourOne, '1 hour ago')
          : AppLocale.trStatic(
              LocaleKeys.timeAgoHours,
              '$h hours ago',
              namedArgs: <String, String>{'count': '$h'},
            );
    } else if (diff.inDays == 1) {
      return AppLocale.trStatic(
        LocaleKeys.yesterdayLabel,
        'yesterday',
      ).toLowerCase();
    } else {
      return AppLocale.trStatic(
        LocaleKeys.daysAgoPlural,
        '${diff.inDays} days ago',
        namedArgs: <String, String>{'days': '${diff.inDays}'},
      );
    }
  }
}
