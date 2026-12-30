import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/calm_audio_helper.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'tonights_plan_state.dart';

/// Cubit managing Tonight's Plan (Screen 25).
class TonightsPlanCubit extends Cubit<TonightsPlanState> {
  TonightsPlanCubit() : super(const TonightsPlanState());

  AudioPlayer? _audioPlayer;
  File? _calmAudioFile;
  Timer? _planStepTimer;

  /// Central state emitter adhering to AGENTS.md Rule 4.2.
  void changeProps({
    bool? isLoading,
    bool? isPlanStarted,
    int? activeStepIndex,
    bool? isAudioPlaying,
    String? childName,
    String? bedtimeEstimate,
    String? windowStart,
    String? windowEnd,
    String? confidenceLabel,
    List<TonightPlanStep>? planSteps,
    String? reason,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        isPlanStarted: isPlanStarted ?? state.isPlanStarted,
        activeStepIndex: activeStepIndex ?? state.activeStepIndex,
        isAudioPlaying: isAudioPlaying ?? state.isAudioPlaying,
        childName: childName ?? state.childName,
        bedtimeEstimate: bedtimeEstimate ?? state.bedtimeEstimate,
        windowStart: windowStart ?? state.windowStart,
        windowEnd: windowEnd ?? state.windowEnd,
        confidenceLabel: confidenceLabel ?? state.confidenceLabel,
        planSteps: planSteps ?? state.planSteps,
        reason: reason ?? state.reason,
      ),
    );
  }

  void reset() {
    _stopPlanTimer();
    _stopAudioSafely();
    if (isClosed) {
      return;
    }
    emit(const TonightsPlanState());
  }

  @override
  Future<void> close() {
    _stopPlanTimer();
    _stopAudioSafely();
    try {
      _audioPlayer?.dispose().catchError((_) {});
    } catch (_) {}
    return super.close();
  }

  void _stopPlanTimer() {
    _planStepTimer?.cancel();
    _planStepTimer = null;
  }

  void _stopAudioSafely() {
    try {
      _audioPlayer?.stop().catchError((_) {});
    } catch (_) {}
  }

  Future<void> init() async {
    changeProps(isLoading: true);

    final ChildModel? child = preferences.getChildModel();
    final String cName =
        (child?.childName != null && child!.childName!.trim().isNotEmpty)
        ? child.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    HealthLogModel? todayHealthLog;

    if (childId.isNotEmpty) {
      if (TodayLogRepo.instance.canCurrentCaregiverViewSleep()) {
        final ApiResultStatus<List<SleepLogModel>> sleepResult =
            await TodayLogRepo.instance.getRecentSleepLogs(childId, limit: 14);
        if (sleepResult is Data<List<SleepLogModel>>) {
          sleepLogs = sleepResult.data;
        }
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

    changeProps(
      isLoading: false,
      childName: cName,
      bedtimeEstimate: forecast.bedtimeEstimate,
      windowStart: forecast.windowStart,
      windowEnd: forecast.windowEnd,
      confidenceLabel: forecast.confidenceLabel,
      planSteps: forecast.planSteps,
      reason: forecast.reason,
    );
  }

  void startPlan() {
    final bool nextStarted = !state.isPlanStarted;
    _stopPlanTimer();
    if (nextStarted) {
      changeProps(isPlanStarted: true, activeStepIndex: 0);
      if (state.planSteps.length > 1) {
        _planStepTimer = Timer.periodic(const Duration(minutes: 10), (
          Timer timer,
        ) {
          if (isClosed || !state.isPlanStarted) {
            timer.cancel();
            return;
          }
          final int stepCount = state.planSteps.length;
          if (stepCount <= 1) {
            return;
          }
          final int nextStep = (state.activeStepIndex + 1).clamp(
            0,
            stepCount - 1,
          );
          changeProps(activeStepIndex: nextStep);
          if (nextStep >= stepCount - 1) {
            timer.cancel();
          }
        });
      }
    } else {
      changeProps(isPlanStarted: false, activeStepIndex: 0);
    }
  }

  void selectStep(int index) {
    if (index < 0) return;
    changeProps(activeStepIndex: index, isPlanStarted: true);
  }

  Future<void> toggleAudio() async {
    if (state.isAudioPlaying) {
      changeProps(isAudioPlaying: false);
      try {
        await _audioPlayer?.pause();
      } catch (_) {}
      return;
    }

    changeProps(isAudioPlaying: true);
    try {
      _audioPlayer ??= AudioPlayer();
      if (_calmAudioFile == null || !_calmAudioFile!.existsSync()) {
        _calmAudioFile = await CalmAudioHelper.ensureCalmAudioFile();
      }
      if (_calmAudioFile != null && _calmAudioFile!.existsSync()) {
        await _audioPlayer?.play(DeviceFileSource(_calmAudioFile!.path));
      }
    } catch (_) {}
  }
}
