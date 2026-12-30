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

import 'sleep_forecast_state.dart';

/// Cubit managing Sleep Forecast (Screen 23) powered by EnergyBridge.
class SleepForecastCubit extends Cubit<SleepForecastState> {
  SleepForecastCubit() : super(const SleepForecastState());

  /// Central state emitter adhering to AGENTS.md Rule 4.2.
  void changeProps({
    bool? isLoading,
    int? selectedDayIndex,
    String? parentName,
    String? childName,
    String? timeOfDayGreeting,
    String? windowStart,
    String? windowEnd,
    String? bedtimeEstimate,
    String? reason,
    String? subtitle,
    String? confidenceLevel,
    int? confidenceDots,
    List<TonightPlanStep>? planSteps,
    bool? hasRealLogs,
    List<int>? loggedDays,
    SleepLogModel? lastNapLog,
    bool clearLastNapLog = false,
    List<SleepLogModel>? recentSleepLogs,
    String? healthCaveat,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        selectedDayIndex: selectedDayIndex ?? state.selectedDayIndex,
        parentName: parentName ?? state.parentName,
        childName: childName ?? state.childName,
        timeOfDayGreeting: timeOfDayGreeting ?? state.timeOfDayGreeting,
        windowStart: windowStart ?? state.windowStart,
        windowEnd: windowEnd ?? state.windowEnd,
        bedtimeEstimate: bedtimeEstimate ?? state.bedtimeEstimate,
        reason: reason ?? state.reason,
        subtitle: subtitle ?? state.subtitle,
        confidenceLevel: confidenceLevel ?? state.confidenceLevel,
        confidenceDots: confidenceDots ?? state.confidenceDots,
        planSteps: planSteps ?? state.planSteps,
        hasRealLogs: hasRealLogs ?? state.hasRealLogs,
        loggedDays: loggedDays ?? state.loggedDays,
        lastNapLog: clearLastNapLog ? null : (lastNapLog ?? state.lastNapLog),
        recentSleepLogs: recentSleepLogs ?? state.recentSleepLogs,
        healthCaveat: healthCaveat ?? state.healthCaveat,
      ),
    );
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const SleepForecastState());
  }

  Future<void> init() async {
    final int hour = DateTime.now().hour;
    String greeting = AppLocale.trStatic(
      LocaleKeys.homeGreetingGoodMorning,
      'Good morning',
    ).toUpperCase();
    if (hour >= 12 && hour < 17) {
      greeting = AppLocale.trStatic(
        LocaleKeys.homeGreetingGoodAfternoon,
        'Good afternoon',
      ).toUpperCase();
    } else if (hour >= 17) {
      greeting = AppLocale.trStatic(
        LocaleKeys.homeGreetingGoodEvening,
        'Good evening',
      ).toUpperCase();
    }

    final String pName =
        (preferences.getUserModel()?.parentName ??
                AppLocale.trStatic(LocaleKeys.roleParent, 'Parent'))
            .toUpperCase();
    final ChildModel? child = preferences.getChildModel();
    final String? childName = child?.childName?.trim();
    final String cName = (childName != null && childName.isNotEmpty)
        ? childName
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final DateTime now = DateTime.now();
    final int todayWeekdayIndex = (now.weekday - 1) % 7;

    final SleepForecastResult baselineForecast =
        EnergyBridgeSleepCalculator.calculate(
          child: child,
          sleepLogs: const <SleepLogModel>[],
        );

    changeProps(
      isLoading: false,
      selectedDayIndex: todayWeekdayIndex,
      parentName: pName,
      childName: cName,
      timeOfDayGreeting: greeting,
      windowStart: baselineForecast.windowStart,
      windowEnd: baselineForecast.windowEnd,
      bedtimeEstimate: baselineForecast.bedtimeEstimate,
      reason: baselineForecast.reason,
      subtitle: baselineForecast.subtitle,
      confidenceLevel: baselineForecast.confidenceLabel,
      confidenceDots: baselineForecast.confidenceDots,
      planSteps: baselineForecast.planSteps,
      hasRealLogs: baselineForecast.hasPersonalLogs,
      loggedDays: const <int>[],
      clearLastNapLog: true,
      recentSleepLogs: const <SleepLogModel>[],
      healthCaveat: baselineForecast.healthCaveat,
    );

    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';

    if (childId.isEmpty) {
      return;
    }

    if (!TodayLogRepo.instance.canCurrentCaregiverViewSleep()) {
      changeProps(
        reason: AppLocale.trStatic(
          LocaleKeys.sleepRecordsRestrictedPrivacy,
          'Sleep records are restricted by parent privacy settings.',
        ),
        subtitle: AppLocale.trStatic(
          LocaleKeys.sleepRecordsRestrictedPrivacy,
          'Sleep records are restricted by parent privacy settings.',
        ),
      );
      return;
    }

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    HealthLogModel? todayHealthLog;

    final ApiResultStatus<List<SleepLogModel>> sleepResult = await TodayLogRepo
        .instance
        .getRecentSleepLogs(childId, limit: 14);
    if (sleepResult is Data<List<SleepLogModel>>) {
      sleepLogs = sleepResult.data;
    }

    final ApiResultStatus<List<HealthLogModel>> healthResult =
        await TodayLogRepo.instance.getRecentHealthLogs(childId, limit: 5);
    if (healthResult is Data<List<HealthLogModel>>) {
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

    final List<SleepLogModel> completedLogs = sleepLogs
        .where((SleepLogModel log) => !log.isStillSleeping)
        .toList();
    SleepLogModel? lastNap;
    for (final SleepLogModel log in sleepLogs) {
      if (log.isNap) {
        lastNap = log;
        break;
      }
    }

    final SleepForecastResult forecast = EnergyBridgeSleepCalculator.calculate(
      child: child,
      sleepLogs: completedLogs,
      todayHealthLog: todayHealthLog,
    );

    final DateTime monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: todayWeekdayIndex));
    final List<int> loggedWeekdays = <int>[];
    for (final SleepLogModel log in sleepLogs) {
      final DateTime logDay = DateTime(
        log.date.year,
        log.date.month,
        log.date.day,
      );
      final int diff = logDay.difference(monday).inDays;
      if (diff >= 0 && diff < 7 && !loggedWeekdays.contains(diff)) {
        loggedWeekdays.add(diff);
      }
    }

    changeProps(
      isLoading: false,
      selectedDayIndex: todayWeekdayIndex,
      parentName: pName,
      childName: cName,
      timeOfDayGreeting: greeting,
      windowStart: forecast.windowStart,
      windowEnd: forecast.windowEnd,
      bedtimeEstimate: forecast.bedtimeEstimate,
      reason: forecast.reason,
      subtitle: forecast.subtitle,
      confidenceLevel: forecast.confidenceLabel,
      confidenceDots: forecast.confidenceDots,
      planSteps: forecast.planSteps,
      hasRealLogs: forecast.hasPersonalLogs,
      loggedDays: loggedWeekdays,
      lastNapLog: lastNap,
      clearLastNapLog: lastNap == null,
      recentSleepLogs: sleepLogs,
      healthCaveat: forecast.healthCaveat,
    );
  }

  void selectDay(int index) => changeProps(selectedDayIndex: index);
}
