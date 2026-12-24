import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/transcribe_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ai_repo.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'brainy_voice_state.dart';

class BrainyVoiceCubit extends Cubit<BrainyVoiceState> {
  BrainyVoiceCubit() : super(const BrainyVoiceState());

  final AudioRecorder _recorder = AudioRecorder();
  Timer? _timer;

  void changeProps({
    String? topic,
    String? previewText,
    bool? isRecording,
    bool? isProcessing,
    bool? awaitingConfirm,
    bool? recordingFailed,
    int? elapsedSeconds,
    File? recordedFile,
    bool? autoSpeakReply,
    String? errorMessage,
    bool clearRecordedFile = false,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        topic: topic ?? state.topic,
        previewText: previewText ?? state.previewText,
        isRecording: isRecording ?? state.isRecording,
        isProcessing: isProcessing ?? state.isProcessing,
        awaitingConfirm: awaitingConfirm ?? state.awaitingConfirm,
        recordingFailed: recordingFailed ?? state.recordingFailed,
        elapsedSeconds: elapsedSeconds ?? state.elapsedSeconds,
        recordedFile: recordedFile,
        autoSpeakReply: autoSpeakReply ?? state.autoSpeakReply,
        errorMessage: errorMessage ?? state.errorMessage,
        clearRecordedFile: clearRecordedFile,
      ),
    );
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    try {
      _recorder.stop().catchError((_) => null);
    } catch (_) {}
    if (!isClosed) {
      emit(const BrainyVoiceState());
    }
  }

  Future<void> init({String? topic, bool? initialAutoSpeak}) async {
    final String selectedTopic = (topic ?? '').trim().isNotEmpty
        ? topic!.trim()
        : 'Behaviour';
    final bool resolvedAutoSpeak =
        initialAutoSpeak ??
        (preferences.getBool(
              SharedPreference.brainyVoiceOutputAutoSpeak,
              defValue: true,
            ) ??
            true);
    changeProps(
      topic: selectedTopic,
      previewText: '',
      awaitingConfirm: false,
      recordingFailed: false,
      autoSpeakReply: resolvedAutoSpeak,
      errorMessage: '',
      clearRecordedFile: true,
    );
    await startRecording();
  }

  void setPreviewText(String text) {
    changeProps(previewText: text, errorMessage: '');
  }

  void toggleAutoSpeakReply() {
    final bool next = !state.autoSpeakReply;
    changeProps(autoSpeakReply: next);
    preferences.putBool(SharedPreference.brainyVoiceOutputAutoSpeak, next);
  }

  Future<void> startRecording() async {
    try {
      if (await _recorder.hasPermission()) {
        final Directory dir = await getApplicationDocumentsDirectory();
        final String path =
            '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(const RecordConfig(), path: path);
        changeProps(
          isRecording: true,
          recordingFailed: false,
          awaitingConfirm: false,
          errorMessage: '',
          elapsedSeconds: 0,
        );
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (Timer _) {
          if (!isClosed) {
            changeProps(elapsedSeconds: state.elapsedSeconds + 1);
          }
        });
      } else {
        changeProps(
          isRecording: false,
          recordingFailed: true,
          awaitingConfirm: false,
          errorMessage: AppLocale.trStatic(
            LocaleKeys.micPermissionNeededRecordQuestion,
            'Microphone permission is needed to record your question.',
          ),
        );
      }
    } catch (_) {
      changeProps(
        isRecording: false,
        recordingFailed: true,
        awaitingConfirm: false,
        errorMessage: AppLocale.trStatic(
          LocaleKeys.couldNotAccessMicrophone,
          'Could not access microphone on this device.',
        ),
      );
    }
  }

  Future<void> retryRecording() async {
    await cancelRecording();
    await startRecording();
  }

  /// Stops recording and transcribes. Does not send — waits for confirm.
  Future<(File?, String)> stopAndPrepareTranscript() async {
    _timer?.cancel();
    changeProps(
      isRecording: false,
      isProcessing: true,
      recordingFailed: false,
      errorMessage: '',
    );

    File? recordedFile;
    String finalText = '';
    String transcriptionError = '';

    try {
      if (await _recorder.isRecording()) {
        final String? recordedPath = await _recorder.stop();
        if (recordedPath != null && recordedPath.isNotEmpty) {
          recordedFile = File(recordedPath);
        }
      }
    } catch (_) {}

    if (recordedFile != null && await recordedFile.exists()) {
      try {
        final ApiResultStatus result = await AiRepo.instance
            .transcribeAudio(file: recordedFile)
            .timeout(const Duration(seconds: 45));
        result.whenOrNull(
          data: (dynamic data) {
            final TranscribeModel transcribeModel = TranscribeModel.fromJson(
              data is Map<String, dynamic>
                  ? data
                  : Map<String, dynamic>.from(data as Map),
            );
            if (transcribeModel.text != null &&
                transcribeModel.text!.trim().isNotEmpty) {
              finalText = transcribeModel.text!.trim();
            }
          },
          error: (Exception err) {
            transcriptionError = err.toString().replaceAll('Exception: ', '');
          },
        );
      } catch (_) {
        transcriptionError = AppLocale.trStatic(
          LocaleKeys.couldNotTranscribeNow,
          'Could not transcribe voice note right now.',
        );
      }
    }

    final bool hasAudio = recordedFile != null && await recordedFile.exists();
    if (!isClosed) {
      changeProps(
        isProcessing: false,
        recordedFile: hasAudio ? recordedFile : null,
        clearRecordedFile: !hasAudio,
        previewText: finalText,
        awaitingConfirm: hasAudio || finalText.isNotEmpty,
        recordingFailed: !hasAudio && finalText.isEmpty,
        errorMessage: finalText.isEmpty && hasAudio
            ? (transcriptionError.isNotEmpty
                  ? transcriptionError
                  : AppLocale.trStatic(
                      LocaleKeys.sendAudioOrTypeBelow,
                      'You can still send this audio or type your question below.',
                    ))
            : '',
      );
    }
    return (hasAudio ? recordedFile : null, finalText);
  }

  /// Backward-compatible alias used by older callers.
  Future<(File?, String)> stopAndFinishRecording() =>
      stopAndPrepareTranscript();

  (File?, String) confirmPreparedNote() {
    return (state.recordedFile, state.previewText.trim());
  }

  Future<void> cancelRecording() async {
    _timer?.cancel();
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}
    if (!isClosed) {
      changeProps(
        isRecording: false,
        isProcessing: false,
        awaitingConfirm: false,
        recordingFailed: false,
        previewText: '',
        errorMessage: '',
        clearRecordedFile: true,
      );
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    try {
      await _recorder.dispose();
    } catch (_) {}
    return super.close();
  }
}
