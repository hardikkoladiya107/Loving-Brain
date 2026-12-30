import 'dart:async';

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

import 'sleep_low_confidence_state.dart';

/// Cubit for Screen 69 (Low Confidence Sleep Window).
/// Conforms to AGENTS.md §4.2.
class SleepLowConfidenceCubit extends Cubit<SleepLowConfidenceState> {
  SleepLowConfidenceCubit() : super(const SleepLowConfidenceState());

  void init() {
    if (isClosed) {
      return;
    }
    emit(const SleepLowConfidenceState());
    unawaited(_loadFromChildLogs());
  }

  Future<void> _loadFromChildLogs() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    if (child == null && childId.isEmpty) {
      return;
    }
    if (!TodayLogRepo.instance.canCurrentCaregiverViewSleep()) {
      changeProps(
        explanation: AppLocale.trStatic(
          LocaleKeys.sleepRecordsRestrictedPrivacy,
          'Sleep records are restricted by parent privacy settings.',
        ),
      );
      return;
    }

    changeProps(isLoading: true);
    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    HealthLogModel? todayHealthLog;

    if (childId.isNotEmpty) {
      final ApiResultStatus<List<SleepLogModel>> sleepRes = await TodayLogRepo
          .instance
          .getRecentSleepLogs(childId, limit: 14);
      if (sleepRes is Data<List<SleepLogModel>>) {
        sleepLogs = sleepRes.data;
      }
      final ApiResultStatus<List<HealthLogModel>> healthRes = await TodayLogRepo
          .instance
          .getRecentHealthLogs(childId, limit: 5);
      if (healthRes is Data<List<HealthLogModel>>) {
        final DateTime now = DateTime.now();
        for (final HealthLogModel h in healthRes.data) {
          if (h.timestamp.year == now.year &&
              h.timestamp.month == now.month &&
              h.timestamp.day == now.day) {
            todayHealthLog = h;
            break;
          }
        }
      }
    }

    if (sleepLogs.isEmpty) {
      changeProps(isLoading: false);
      return;
    }

    final List<SleepLogModel> completed = sleepLogs
        .where((SleepLogModel l) => !l.isStillSleeping)
        .toList();
    final SleepForecastResult forecast = EnergyBridgeSleepCalculator.calculate(
      child: child,
      sleepLogs: completed,
      todayHealthLog: todayHealthLog,
    );

    final int uniqueDays = sleepLogs
        .map(
          (SleepLogModel l) =>
              '${l.bedTime.year}-${l.bedTime.month}-${l.bedTime.day}',
        )
        .toSet()
        .length;

    changeProps(
      isLoading: false,
      windowTimeRange: '${forecast.windowStart} \u2013 ${forecast.windowEnd}',
      nightsCount: uniqueDays > 0 ? uniqueDays : sleepLogs.length,
      confidence: forecast.confidenceLabel.toLowerCase(),
      explanation: forecast.reason,
    );
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const SleepLowConfidenceState());
  }

  void changeProps({
    String? windowTimeRange,
    int? nightsCount,
    String? confidence,
    String? explanation,
    bool? isLoading,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        windowTimeRange: windowTimeRange ?? state.windowTimeRange,
        nightsCount: nightsCount ?? state.nightsCount,
        confidence: confidence ?? state.confidence,
        explanation: explanation ?? state.explanation,
        isLoading: isLoading ?? state.isLoading,
      ),
    );
  }
}
