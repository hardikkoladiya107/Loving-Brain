import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/calm_audio_helper.dart';
import 'package:loving_brain/core/energy_bridge_behaviour_calculator.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'calm_plan_state.dart';

class CalmPlanCubit extends Cubit<CalmPlanState> {
  CalmPlanCubit() : super(const CalmPlanState());

  AudioPlayer? _audioPlayer;
  Timer? _playbackTicker;
  File? _calmAudioFile;

  void reset() {
    _playbackTicker?.cancel();
    _playbackTicker = null;
    try {
      _audioPlayer?.stop().catchError((_) {});
    } catch (_) {}
    if (isClosed) return;
    emit(const CalmPlanState());
  }

  void init({BehaviourForecastResult? forecast}) {
    if (isClosed) return;
    emit(const CalmPlanState());
    _initAudioPlayer();
    if (forecast != null) {
      changeProps(
        forecast: forecast,
        actions: forecast.actions,
        avoidInstructionTitle: forecast.avoidInstructionTitle,
        avoidInstructionSubtitle: forecast.avoidInstructionSubtitle,
        childName: forecast.childName,
      );
    } else {
      _loadDefaultPlan();
    }
  }

  void _initAudioPlayer() {
    _audioPlayer ??= AudioPlayer();
  }

  void changeProps({
    bool? isLoading,
    bool? isAudioPlaying,
    ApiResultStatus? fetchStatus,
    BehaviourForecastResult? forecast,
    List<CalmPlanAction>? actions,
    String? avoidInstructionTitle,
    String? avoidInstructionSubtitle,
    String? childName,
    int? audioPositionSeconds,
    int? audioDurationSeconds,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        isAudioPlaying: isAudioPlaying ?? state.isAudioPlaying,
        fetchStatus: fetchStatus ?? ApiResultStatus.initial(),
        forecast: forecast ?? state.forecast,
        actions: actions ?? state.actions,
        avoidInstructionTitle:
            avoidInstructionTitle ?? state.avoidInstructionTitle,
        avoidInstructionSubtitle:
            avoidInstructionSubtitle ?? state.avoidInstructionSubtitle,
        childName: childName ?? state.childName,
        audioPositionSeconds:
            audioPositionSeconds ?? state.audioPositionSeconds,
        audioDurationSeconds:
            audioDurationSeconds ?? state.audioDurationSeconds,
      ),
    );
  }

  Future<void> toggleAudio() async {
    if (state.isAudioPlaying) {
      await pauseAudio();
    } else {
      await playAudio();
    }
  }

  Future<void> playAudio() async {
    _initAudioPlayer();
    changeProps(isAudioPlaying: true);

    // Ensure audio file is generated
    try {
      if (_calmAudioFile == null || !_calmAudioFile!.existsSync()) {
        _calmAudioFile = await CalmAudioHelper.ensureCalmAudioFile();
      }

      if (_calmAudioFile != null && _calmAudioFile!.existsSync()) {
        await _audioPlayer?.play(
          DeviceFileSource(_calmAudioFile!.path),
          position: state.audioPositionSeconds > 0
              ? Duration(seconds: state.audioPositionSeconds)
              : null,
        );
      }
    } catch (_) {}

    // Start progress timer
    _playbackTicker?.cancel();
    _playbackTicker = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final int nextPos = state.audioPositionSeconds + 1;
      if (nextPos >= state.audioDurationSeconds) {
        timer.cancel();
        _audioPlayer?.stop();
        changeProps(isAudioPlaying: false, audioPositionSeconds: 0);
      } else {
        changeProps(audioPositionSeconds: nextPos);
      }
    });
  }

  Future<void> pauseAudio() async {
    _playbackTicker?.cancel();
    changeProps(isAudioPlaying: false);
    try {
      await _audioPlayer?.pause();
    } catch (_) {}
  }

  Future<void> _loadDefaultPlan() async {
    final ChildModel? child = preferences.getChildModel();
    final String? childName = child?.childName?.trim();
    final String name = (childName != null && childName.isNotEmpty)
        ? childName
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';

    List<TantrumLogModel> tantrumLogs = <TantrumLogModel>[];
    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    List<MoodLogModel> moodLogs = <MoodLogModel>[];
    List<HealthLogModel> healthLogs = <HealthLogModel>[];

    if (childId.isNotEmpty) {
      try {
        if (TodayLogRepo.instance.canCurrentCaregiverViewBehaviour()) {
          final ApiResultStatus<List<TantrumLogModel>> tRes = await TodayLogRepo
              .instance
              .getRecentTantrumLogs(childId);
          if (tRes is Data<List<TantrumLogModel>>) tantrumLogs = tRes.data;
          final ApiResultStatus<List<MoodLogModel>> mRes = await TodayLogRepo
              .instance
              .getRecentMoodLogs(childId);
          if (mRes is Data<List<MoodLogModel>>) moodLogs = mRes.data;
        }
        if (TodayLogRepo.instance.canCurrentCaregiverViewSleep()) {
          final ApiResultStatus<List<SleepLogModel>> sRes = await TodayLogRepo
              .instance
              .getRecentSleepLogs(childId);
          if (sRes is Data<List<SleepLogModel>>) sleepLogs = sRes.data;
        }
        if (TodayLogRepo.instance.canCurrentCaregiverViewHealth()) {
          final ApiResultStatus<List<HealthLogModel>> hRes = await TodayLogRepo
              .instance
              .getRecentHealthLogs(childId);
          if (hRes is Data<List<HealthLogModel>>) healthLogs = hRes.data;
        }
      } catch (_) {}
    }

    final BehaviourForecastResult forecast =
        EnergyBridgeBehaviourCalculator.calculate(
          childModel: child,
          tantrumLogs: tantrumLogs,
          sleepLogs: sleepLogs,
          moodLogs: moodLogs,
          healthLogs: healthLogs,
        );

    changeProps(
      forecast: forecast,
      actions: forecast.actions,
      avoidInstructionTitle: forecast.avoidInstructionTitle,
      avoidInstructionSubtitle: forecast.avoidInstructionSubtitle,
      childName: name,
    );
  }

  @override
  Future<void> close() async {
    _playbackTicker?.cancel();
    await _audioPlayer?.dispose();
    return super.close();
  }
}
