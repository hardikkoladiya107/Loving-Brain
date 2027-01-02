import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'sleep_pattern_state.dart';

/// Cubit managing Sleep Pattern / Sleep this week (Screen 26).
class SleepPatternCubit extends Cubit<SleepPatternState> {
  SleepPatternCubit() : super(const SleepPatternState());

  /// Central state emitter adhering to AGENTS.md Rule 4.2.
  void changeProps({
    bool? isLoading,
    int? selectedToggleIndex,
    String? childName,
    double? averageSleepHours,
    int? consistencyScore,
    String? patternInsight,
    String? patternDetail,
    List<double>? dailySleepHours,
    bool? hasData,
    List<SleepLogModel>? recordedSleepLogs,
    int? nightsLoggedThisWeek,
    String? earliestBedtime,
    String? latestBedtime,
    String? bedtimeSpreadSummary,
    bool? offerRestTogether,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        selectedToggleIndex: selectedToggleIndex ?? state.selectedToggleIndex,
        childName: childName ?? state.childName,
        averageSleepHours: averageSleepHours ?? state.averageSleepHours,
        consistencyScore: consistencyScore ?? state.consistencyScore,
        patternInsight: patternInsight ?? state.patternInsight,
        patternDetail: patternDetail ?? state.patternDetail,
        dailySleepHours: dailySleepHours ?? state.dailySleepHours,
        hasData: hasData ?? state.hasData,
        recordedSleepLogs: recordedSleepLogs ?? state.recordedSleepLogs,
        nightsLoggedThisWeek:
            nightsLoggedThisWeek ?? state.nightsLoggedThisWeek,
        earliestBedtime: earliestBedtime ?? state.earliestBedtime,
        latestBedtime: latestBedtime ?? state.latestBedtime,
        bedtimeSpreadSummary:
            bedtimeSpreadSummary ?? state.bedtimeSpreadSummary,
        offerRestTogether: offerRestTogether ?? state.offerRestTogether,
      ),
    );
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const SleepPatternState());
  }

  Future<void> init() async {
    changeProps(isLoading: true);

    final ChildModel? child = preferences.getChildModel();
    final String? childName = child?.childName?.trim();
    final String cName = (childName != null && childName.isNotEmpty)
        ? childName
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';

    if (childId.isEmpty ||
        !TodayLogRepo.instance.canCurrentCaregiverViewSleep()) {
      applyLoadedSleepLogs(
        childName: cName,
        sleepLogs: const <SleepLogModel>[],
      );
      return;
    }

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];

    final ApiResultStatus<List<SleepLogModel>> result = await TodayLogRepo
        .instance
        .getRecentSleepLogs(childId, limit: 30);
    if (result is Data<List<SleepLogModel>>) {
      sleepLogs = result.data;
    }

    applyLoadedSleepLogs(childName: cName, sleepLogs: sleepLogs);
  }

  /// Pure deterministic pattern calculation from REAL recorded logs only.
  void applyLoadedSleepLogs({
    required String childName,
    required List<SleepLogModel> sleepLogs,
    @visibleForTesting DateTime? now,
  }) {
    if (sleepLogs.isEmpty) {
      changeProps(
        isLoading: false,
        childName: childName,
        averageSleepHours: 0.0,
        consistencyScore: 0,
        patternInsight: AppLocale.trStatic(
          LocaleKeys.stillLearningChildSleepPattern,
          "Still learning $childName's sleep pattern.",
          namedArgs: <String, String>{'childName': childName},
        ),
        patternDetail: AppLocale.trStatic(
          LocaleKeys.addSleepUpdatesWeeklyHint,
          'Add sleep updates to see recorded bedtimes and weekly patterns.',
        ),
        dailySleepHours: const <double>[],
        hasData: false,
        recordedSleepLogs: const <SleepLogModel>[],
        nightsLoggedThisWeek: 0,
        earliestBedtime: '',
        latestBedtime: '',
        bedtimeSpreadSummary: '',
        offerRestTogether: false,
      );
      return;
    }

    final DateTime currentNow = now ?? DateTime.now();
    final List<SleepLogModel> sortedLogs = List<SleepLogModel>.from(sleepLogs)
      ..sort((SleepLogModel a, SleepLogModel b) {
        final int bedCmp = b.bedTime.compareTo(a.bedTime);
        if (bedCmp != 0) {
          return bedCmp;
        }
        return b.wakeTime.compareTo(a.wakeTime);
      });

    final DateTime weekAgo = currentNow.subtract(const Duration(days: 7));
    final List<SleepLogModel> weeklyLogs = sortedLogs
        .where((SleepLogModel log) => log.bedTime.isAfter(weekAgo))
        .toList();

    final List<double> dailyHours = <double>[];
    double totalHours = 0.0;
    int shortNapCount = 0;
    int nightWakingsCount = 0;
    final Set<String> distinctNightDays = <String>{};
    final List<({SleepLogModel log, int normalizedMinutes})> nightBedtimes =
        <({SleepLogModel log, int normalizedMinutes})>[];

    for (final SleepLogModel log in sortedLogs.take(7)) {
      if (!log.isStillSleeping) {
        final int mins =
            log.durationMinutes ??
            log.wakeTime.difference(log.bedTime).inMinutes.abs();
        final double hours = (mins / 60.0).clamp(0.0, 16.0);
        dailyHours.add(double.parse(hours.toStringAsFixed(1)));
        totalHours += hours;
        if (log.isNap && mins > 0 && mins < 45) {
          shortNapCount++;
        }
      }
      if (log.isNightWaking) {
        nightWakingsCount++;
      }
    }

    for (final SleepLogModel log in weeklyLogs) {
      if (!log.isNap) {
        final String dayKey =
            '${log.bedTime.year}-${log.bedTime.month}-${log.bedTime.day}';
        distinctNightDays.add(dayKey);
        int mins = log.bedTime.hour * 60 + log.bedTime.minute;
        if (log.bedTime.hour < 6) {
          mins += 24 * 60;
        }
        nightBedtimes.add((log: log, normalizedMinutes: mins));
      }
    }

    String earliest = '';
    String latest = '';
    String spreadSummary = '';
    int spreadMinutes = 0;

    if (nightBedtimes.isNotEmpty) {
      final List<({SleepLogModel log, int normalizedMinutes})> byClock =
          List<({SleepLogModel log, int normalizedMinutes})>.from(nightBedtimes)
            ..sort(
              (
                ({SleepLogModel log, int normalizedMinutes}) a,
                ({SleepLogModel log, int normalizedMinutes}) b,
              ) => a.normalizedMinutes.compareTo(b.normalizedMinutes),
            );
      final SleepLogModel earliestLog = byClock.first.log;
      // Latest bedtime shows the most recent night sleep (nearest to now),
      // regardless of when older missed entries were backfilled.
      final SleepLogModel latestLog = nightBedtimes.first.log;
      earliest = AppLocale.formatDate(earliestLog.bedTime, 'h:mm a');
      latest = AppLocale.formatDate(latestLog.bedTime, 'h:mm a');
      spreadMinutes =
          byClock.last.normalizedMinutes - byClock.first.normalizedMinutes;
      if (nightBedtimes.length >= 2) {
        if (spreadMinutes <= 30) {
          spreadSummary = AppLocale.trStatic(
            LocaleKeys.bedtimesSteadyWithin30Min,
            'Bedtimes stayed steady within 30 minutes across recorded nights.',
          );
        } else {
          final double hours = spreadMinutes / 60.0;
          final String spanLabel = hours >= 1.75
              ? AppLocale.trStatic(
                  LocaleKeys.hoursApproxLabel,
                  '${hours.round()} hours',
                  namedArgs: <String, String>{'hours': '${hours.round()}'},
                )
              : AppLocale.trStatic(
                  LocaleKeys.aboutAnHourLabel,
                  'about an hour',
                );
          spreadSummary = AppLocale.trStatic(
            LocaleKeys.bedtimesSpanApart,
            'Bedtimes were $spanLabel apart.',
            namedArgs: <String, String>{'span': spanLabel},
          );
        }
      } else {
        spreadSummary = AppLocale.trStatic(
          LocaleKeys.addMoreNightsCompare,
          'Add more nights to compare bedtime consistency.',
        );
      }
    }

    final double avg = dailyHours.isNotEmpty
        ? double.parse((totalHours / dailyHours.length).toStringAsFixed(1))
        : 0.0;

    final bool hasIrregularSleep =
        (nightBedtimes.length >= 3 && spreadMinutes >= 60) ||
        nightWakingsCount >= 2 ||
        shortNapCount >= 3;

    final String insight;
    final String detail;
    if (shortNapCount >= 2) {
      insight = AppLocale.trStatic(
        LocaleKeys.napsShorterThisWeekTitle,
        'Naps have been shorter this week.',
      );
      detail = AppLocale.trStatic(
        LocaleKeys.startEarlierOnShortNapDays,
        'Start your bedtime routine slightly earlier on shorter nap days to reduce overtiredness.',
      );
    } else if (hasIrregularSleep) {
      insight = AppLocale.trStatic(
        LocaleKeys.bedtimesShiftedRecentNights,
        'Bedtimes have shifted across recent nights.',
      );
      detail = AppLocale.trStatic(
        LocaleKeys.keepSteadyBedtimeAdjustTired,
        'Start your bedtime routine around the same time each night. Adjust if $childName seems tired earlier or later.',
        namedArgs: <String, String>{'childName': childName},
      );
    } else {
      insight = AppLocale.trStatic(
        LocaleKeys.sleepRhythmTakingShape,
        'Sleep rhythm is taking shape from your updates.',
      );
      detail = AppLocale.trStatic(
        LocaleKeys.keepSteadyEveningCue,
        'Keep winding down around a steady evening cue so bedtime stays comfortable.',
      );
    }

    changeProps(
      isLoading: false,
      childName: childName,
      averageSleepHours: avg,
      consistencyScore: (90 - (spreadMinutes ~/ 10)).clamp(60, 96),
      patternInsight: insight,
      patternDetail: detail,
      dailySleepHours: dailyHours,
      hasData: true,
      recordedSleepLogs: sortedLogs,
      nightsLoggedThisWeek: distinctNightDays.length,
      earliestBedtime: earliest,
      latestBedtime: latest,
      bedtimeSpreadSummary: spreadSummary,
      offerRestTogether: hasIrregularSleep,
    );
  }

  void setToggleIndex(int index) => changeProps(selectedToggleIndex: index);
}
