import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'sleep_details_state.dart';

/// Cubit managing Sleep Details (Screen 24).
class SleepDetailsCubit extends Cubit<SleepDetailsState> {
  SleepDetailsCubit() : super(const SleepDetailsState());

  /// Central state emitter adhering to AGENTS.md Rule 4.2.
  void changeProps({
    bool? isLoading,
    String? timeInSleep,
    String? wakeUpTime,
    String? wentToBed,
    String? fellAsleepTime,
    String? sleepQuality,
    String? windowStart,
    String? windowEnd,
    String? bedtimeEstimate,
    String? confidenceLabel,
    int? confidenceDots,
    String? childName,
    String? whyWeExpectIt,
    String? whatCouldChange,
    bool? hasRealLogs,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        timeInSleep: timeInSleep ?? state.timeInSleep,
        wakeUpTime: wakeUpTime ?? state.wakeUpTime,
        wentToBed: wentToBed ?? state.wentToBed,
        fellAsleepTime: fellAsleepTime ?? state.fellAsleepTime,
        sleepQuality: sleepQuality ?? state.sleepQuality,
        windowStart: windowStart ?? state.windowStart,
        windowEnd: windowEnd ?? state.windowEnd,
        bedtimeEstimate: bedtimeEstimate ?? state.bedtimeEstimate,
        confidenceLabel: confidenceLabel ?? state.confidenceLabel,
        confidenceDots: confidenceDots ?? state.confidenceDots,
        childName: childName ?? state.childName,
        whyWeExpectIt: whyWeExpectIt ?? state.whyWeExpectIt,
        whatCouldChange: whatCouldChange ?? state.whatCouldChange,
        hasRealLogs: hasRealLogs ?? state.hasRealLogs,
      ),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const SleepDetailsState());
  }

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String cName =
        (child?.childName != null && child!.childName!.trim().isNotEmpty)
        ? child.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final SleepForecastResult baselineForecast =
        EnergyBridgeSleepCalculator.calculate(
          child: child,
          sleepLogs: const <SleepLogModel>[],
        );

    changeProps(
      isLoading: false,
      childName: cName,
      windowStart: baselineForecast.windowStart,
      windowEnd: baselineForecast.windowEnd,
      bedtimeEstimate: baselineForecast.bedtimeEstimate,
      confidenceLabel: baselineForecast.confidenceLabel,
      confidenceDots: baselineForecast.confidenceDots,
      whyWeExpectIt: baselineForecast.reason,
      whatCouldChange:
          baselineForecast.healthCaveat ??
          AppLocale.trStatic(
            LocaleKeys.sleepShiftVarianceNote,
            'A later nap, overtiredness, or missed cues may shift this by 20–30 min.',
          ),
      hasRealLogs: baselineForecast.hasPersonalLogs,
    );

    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    HealthLogModel? todayHealthLog;

    if (childId.isNotEmpty &&
        TodayLogRepo.instance.canCurrentCaregiverViewSleep()) {
      final ApiResultStatus<List<SleepLogModel>> sleepResult =
          await TodayLogRepo.instance.getRecentSleepLogs(childId, limit: 14);
      if (sleepResult is Data<List<SleepLogModel>>) {
        sleepLogs = sleepResult.data;
      }

      if (TodayLogRepo.instance.canCurrentCaregiverViewHealth()) {
        final ApiResultStatus<List<HealthLogModel>> healthResult =
            await TodayLogRepo.instance.getRecentHealthLogs(childId, limit: 5);
        if (healthResult is Data<List<HealthLogModel>>) {
          final DateTime now = DateTime.now();
          final List<HealthLogModel> recentHealth = healthResult.data;
          for (final HealthLogModel h in recentHealth) {
            if (h.timestamp.year == now.year &&
                h.timestamp.month == now.month &&
                h.timestamp.day == now.day) {
              todayHealthLog = h;
              break;
            }
          }
        }
      }
    }

    final SleepForecastResult forecast = EnergyBridgeSleepCalculator.calculate(
      child: child,
      sleepLogs: sleepLogs,
      todayHealthLog: todayHealthLog,
    );

    String calcTimeInSleep = '\u2014';
    String calcWakeUpTime = '\u2014';
    String calcWentToBed = '\u2014';
    String calcFellAsleepTime = AppLocale.trStatic(
      LocaleKeys.noSleepRecordedYet,
      'No sleep recorded yet',
    );
    String calcQuality = '\u2014';
    final bool hasLogs = sleepLogs.isNotEmpty;

    if (hasLogs) {
      final List<SleepLogModel> completed = sleepLogs
          .where((SleepLogModel l) => !l.isStillSleeping)
          .toList();
      final SleepLogModel latest = completed.isNotEmpty
          ? completed.first
          : sleepLogs.first;
      if (latest.isStillSleeping) {
        calcTimeInSleep = AppLocale.trStatic(
          LocaleKeys.inProgressLabel,
          'In progress',
        );
        calcWakeUpTime = AppLocale.trStatic(
          LocaleKeys.stillSleepingLabel,
          'Still sleeping',
        );
        calcWentToBed =
            latest.fellAsleepTime ??
            AppLocale.formatDate(latest.bedTime, 'hh:mm a');
        calcQuality = latest.sleepQualityIndex >= 0
            ? '${latest.sleepQualityIndex + 1}/5'
            : AppLocale.trStatic(LocaleKeys.notRatedTitle, 'Not rated');
      } else {
        final int diffMins =
            latest.durationMinutes ??
            latest.wakeTime.difference(latest.bedTime).inMinutes.abs();
        final int hours = diffMins ~/ 60;
        final int mins = diffMins % 60;
        calcTimeInSleep = AppLocale.localizeDurationHoursMinutes(hours, mins);
        calcWakeUpTime =
            latest.wokeUpTime ??
            AppLocale.formatDate(latest.wakeTime, 'hh:mm a');
        calcWentToBed =
            latest.fellAsleepTime ??
            AppLocale.formatDate(latest.bedTime, 'hh:mm a');
        calcQuality = latest.sleepQualityIndex >= 0
            ? '${latest.sleepQualityIndex + 1}/5'
            : AppLocale.trStatic(LocaleKeys.notRatedTitle, 'Not rated');
      }
      calcFellAsleepTime = latest.isNightWaking
          ? AppLocale.trStatic(LocaleKeys.oneWakingLabel, '1 waking')
          : AppLocale.trStatic(LocaleKeys.noneValue, 'None');
    }

    changeProps(
      isLoading: false,
      childName: cName,
      windowStart: forecast.windowStart,
      windowEnd: forecast.windowEnd,
      bedtimeEstimate: forecast.bedtimeEstimate,
      confidenceLabel: forecast.confidenceLabel,
      confidenceDots: forecast.confidenceDots,
      whyWeExpectIt: !TodayLogRepo.instance.canCurrentCaregiverViewSleep()
          ? AppLocale.trStatic(
              LocaleKeys.sleepRecordsRestrictedPrivacy,
              'Sleep records are restricted by parent privacy settings.',
            )
          : forecast.reason,
      whatCouldChange:
          forecast.healthCaveat ??
          AppLocale.trStatic(
            LocaleKeys.illnessTravelUnpredictableCaveat,
            'Illness, travel or a change of setting can make today less predictable.',
          ),
      timeInSleep: calcTimeInSleep,
      wakeUpTime: calcWakeUpTime,
      wentToBed: calcWentToBed,
      fellAsleepTime: calcFellAsleepTime,
      sleepQuality: calcQuality,
      hasRealLogs: hasLogs,
    );
  }
}
