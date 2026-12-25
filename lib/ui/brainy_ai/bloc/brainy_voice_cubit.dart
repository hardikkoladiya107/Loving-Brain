import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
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

  static const int maxRecordingSeconds = 120;
  static const int _minRecordingMs = 600;
  static const int _maxAudioBytes = 7 * 1024 * 1024;

  AudioRecorder? _recorderInstance;
  AudioRecorder get _recorder => _recorderInstance ??= AudioRecorder();
  Timer? _timer;
  int _sessionGeneration = 0;
  DateTime? _recordingStartedAt;

  @visibleForTesting
  Future<ApiResultStatus> Function({required File file})? transcribeOverride;

  void changeProps({
    String? topic,
    String? previewText,
    bool? isRecording,
    bool? isProcessing,
    bool? awaitingConfirm,
    bool? recordingFailed,
    bool? transcriptionFailed,
    bool? recordingTooShort,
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
        transcriptionFailed: transcriptionFailed ?? state.transcriptionFailed,
        recordingTooShort: recordingTooShort ?? state.recordingTooShort,
        elapsedSeconds: elapsedSeconds ?? state.elapsedSeconds,
        recordedFile: recordedFile,
        autoSpeakReply: autoSpeakReply ?? state.autoSpeakReply,
        errorMessage: errorMessage ?? state.errorMessage,
        clearRecordedFile: clearRecordedFile,
      ),
    );
  }

  Future<void> _deleteTempFile(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<void> _safeStopRecorder() async {
    final AudioRecorder? recorder = _recorderInstance;
    if (recorder == null) return;
    try {
      if (await recorder.isRecording()) {
        await recorder.stop();
      }
    } catch (_) {}
  }

  void reset() {
    _sessionGeneration += 1;
    _timer?.cancel();
    _timer = null;
    _recordingStartedAt = null;
    final File? previousFile = state.recordedFile;
    unawaited(_safeStopRecorder());
    unawaited(_deleteTempFile(previousFile));
    if (!isClosed) {
      emit(const BrainyVoiceState());
    }
  }

  Future<void> init({String? topic, bool? initialAutoSpeak}) async {
    final int gen = ++_sessionGeneration;
    _timer?.cancel();
    _timer = null;
    _recordingStartedAt = null;
    final File? staleFile = state.recordedFile;
    await _safeStopRecorder();
    unawaited(_deleteTempFile(staleFile));
    if (isClosed || gen != _sessionGeneration) return;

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
      isRecording: false,
      isProcessing: false,
      awaitingConfirm: false,
      recordingFailed: false,
      transcriptionFailed: false,
      recordingTooShort: false,
      elapsedSeconds: 0,
      autoSpeakReply: resolvedAutoSpeak,
      errorMessage: '',
      clearRecordedFile: true,
    );
    await startRecording(sessionGeneration: gen);
  }

  void setPreviewText(String text) {
    changeProps(
      previewText: text,
      transcriptionFailed: text.trim().isEmpty
          ? state.transcriptionFailed
          : false,
      errorMessage: '',
    );
  }

  void toggleAutoSpeakReply() {
    final bool next = !state.autoSpeakReply;
    changeProps(autoSpeakReply: next);
    preferences.putBool(SharedPreference.brainyVoiceOutputAutoSpeak, next);
  }

  Future<void> startRecording({int? sessionGeneration}) async {
    final int gen = sessionGeneration ?? _sessionGeneration;
    try {
      final bool hasPerm = await _recorder.hasPermission();
      if (isClosed || gen != _sessionGeneration) return;
      if (hasPerm) {
        final Directory dir = await getApplicationDocumentsDirectory();
        if (isClosed || gen != _sessionGeneration) return;
        final String path =
            '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 64000,
            sampleRate: 16000,
          ),
          path: path,
        );
        if (isClosed || gen != _sessionGeneration) {
          await _safeStopRecorder();
          return;
        }
        _recordingStartedAt = DateTime.now();
        changeProps(
          isRecording: true,
          isProcessing: false,
          recordingFailed: false,
          transcriptionFailed: false,
          recordingTooShort: false,
          awaitingConfirm: false,
          errorMessage: '',
          elapsedSeconds: 0,
        );
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
          if (isClosed || gen != _sessionGeneration || !state.isRecording) {
            t.cancel();
            return;
          }
          final int nextSeconds = state.elapsedSeconds + 1;
          changeProps(elapsedSeconds: nextSeconds);
          if (nextSeconds >= maxRecordingSeconds) {
            t.cancel();
            unawaited(stopAndPrepareTranscript());
          }
        });
      } else {
        changeProps(
          isRecording: false,
          isProcessing: false,
          recordingFailed: true,
          transcriptionFailed: false,
          recordingTooShort: false,
          awaitingConfirm: false,
          errorMessage: AppLocale.trStatic(
            LocaleKeys.micPermissionNeededRecordQuestion,
            'Microphone permission is needed to record your question.',
          ),
        );
      }
    } catch (_) {
      if (isClosed || gen != _sessionGeneration) return;
      changeProps(
        isRecording: false,
        isProcessing: false,
        recordingFailed: true,
        transcriptionFailed: false,
        recordingTooShort: false,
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
    if (!isClosed) {
      await startRecording(sessionGeneration: _sessionGeneration);
    }
  }

  /// Stops recording and transcribes. Does not send — waits for confirm.
  Future<(File?, String)> stopAndPrepareTranscript({
    File? testAudioFile,
  }) async {
    final int gen = _sessionGeneration;
    _timer?.cancel();
    _timer = null;

    final int? measuredMs = _recordingStartedAt != null
        ? DateTime.now().difference(_recordingStartedAt!).inMilliseconds
        : null;
    _recordingStartedAt = null;

    changeProps(
      isRecording: false,
      isProcessing: true,
      recordingFailed: false,
      transcriptionFailed: false,
      recordingTooShort: false,
      errorMessage: '',
    );

    File? recordedFile = testAudioFile;
    String finalText = '';
    String transcriptionError = '';
    bool hadApiError = false;

    if (recordedFile == null) {
      try {
        if (await _recorder.isRecording()) {
          final String? recordedPath = await _recorder.stop();
          if (recordedPath != null && recordedPath.isNotEmpty) {
            recordedFile = File(recordedPath);
          }
        }
      } catch (_) {}
    }

    if (isClosed || gen != _sessionGeneration) {
      if (testAudioFile == null) {
        unawaited(_deleteTempFile(recordedFile));
      }
      return (null, '');
    }

    final bool exists = recordedFile != null && await recordedFile.exists();
    final int fileLength = exists ? await recordedFile.length() : 0;

    if (!exists || fileLength <= 0) {
      if (testAudioFile == null) {
        unawaited(_deleteTempFile(recordedFile));
      }
      if (!isClosed && gen == _sessionGeneration) {
        changeProps(
          isProcessing: false,
          recordingFailed: true,
          recordingTooShort: false,
          awaitingConfirm: false,
          clearRecordedFile: true,
          errorMessage: AppLocale.trStatic(
            LocaleKeys.brainyNoAudioRecorded,
            'No audio was recorded. Please speak and try again.',
          ),
        );
      }
      return (null, '');
    }

    if (measuredMs != null && measuredMs < _minRecordingMs) {
      if (testAudioFile == null) {
        unawaited(_deleteTempFile(recordedFile));
      }
      if (!isClosed && gen == _sessionGeneration) {
        changeProps(
          isProcessing: false,
          recordingFailed: true,
          recordingTooShort: true,
          awaitingConfirm: false,
          clearRecordedFile: true,
          errorMessage: AppLocale.trStatic(
            LocaleKeys.voiceRecordingTooShort,
            'That recording was too brief. Hold and speak your question clearly, or type it below.',
          ),
        );
      }
      return (null, '');
    }

    if (fileLength > _maxAudioBytes) {
      if (testAudioFile == null) {
        unawaited(_deleteTempFile(recordedFile));
      }
      if (!isClosed && gen == _sessionGeneration) {
        changeProps(
          isProcessing: false,
          awaitingConfirm: true,
          recordingFailed: false,
          transcriptionFailed: true,
          clearRecordedFile: true,
          previewText: '',
          errorMessage: AppLocale.trStatic(
            LocaleKeys.voiceAudioTooLargeError,
            'That voice recording is too long. Please keep voice questions under 2 minutes.',
          ),
        );
      }
      return (null, '');
    }

    try {
      final ApiResultStatus result = transcribeOverride != null
          ? await transcribeOverride!(
              file: recordedFile,
            ).timeout(const Duration(seconds: 45))
          : await AiRepo.instance
                .transcribeAudio(file: recordedFile)
                .timeout(const Duration(seconds: 45));
      if (isClosed || gen != _sessionGeneration) {
        if (testAudioFile == null) {
          unawaited(_deleteTempFile(recordedFile));
        }
        return (null, '');
      }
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
          hadApiError = true;
          transcriptionError = err
              .toString()
              .replaceAll('Exception: ', '')
              .trim();
        },
      );
    } catch (_) {
      hadApiError = true;
      transcriptionError = AppLocale.trStatic(
        LocaleKeys.couldNotTranscribeNow,
        'Could not transcribe voice note right now.',
      );
    }

    if (isClosed || gen != _sessionGeneration) {
      if (testAudioFile == null) {
        unawaited(_deleteTempFile(recordedFile));
      }
      return (null, '');
    }

    final bool hasAudio = await recordedFile.exists();
    final String resolvedError = finalText.isNotEmpty
        ? ''
        : (hadApiError
              ? (transcriptionError.isNotEmpty
                    ? transcriptionError
                    : AppLocale.trStatic(
                        LocaleKeys.couldNotTranscribeNow,
                        'Could not transcribe voice note right now.',
                      ))
              : AppLocale.trStatic(
                  LocaleKeys.voiceNoSpeechDetectedSubtitle,
                  'Speak closer to the microphone and tap Record again, or type your question below.',
                ));

    changeProps(
      isProcessing: false,
      isRecording: false,
      recordedFile: hasAudio ? recordedFile : null,
      clearRecordedFile: !hasAudio,
      previewText: finalText,
      awaitingConfirm: hasAudio || finalText.isNotEmpty,
      recordingFailed: !hasAudio && finalText.isEmpty,
      transcriptionFailed: finalText.isEmpty && hadApiError,
      recordingTooShort: false,
      errorMessage: resolvedError,
    );
    return (hasAudio ? recordedFile : null, finalText);
  }

  /// Backward-compatible alias used by older callers.
  Future<(File?, String)> stopAndFinishRecording() =>
      stopAndPrepareTranscript();

  (File?, String) confirmPreparedNote() {
    return (state.recordedFile, state.previewText.trim());
  }

  Future<void> cancelRecording() async {
    _sessionGeneration += 1;
    _timer?.cancel();
    _timer = null;
    _recordingStartedAt = null;
    final File? staleFile = state.recordedFile;
    await _safeStopRecorder();
    unawaited(_deleteTempFile(staleFile));
    if (!isClosed) {
      changeProps(
        isRecording: false,
        isProcessing: false,
        awaitingConfirm: false,
        recordingFailed: false,
        transcriptionFailed: false,
        recordingTooShort: false,
        elapsedSeconds: 0,
        previewText: '',
        errorMessage: '',
        clearRecordedFile: true,
      );
    }
  }

  @override
  Future<void> close() async {
    _sessionGeneration += 1;
    _timer?.cancel();
    _timer = null;
    _recordingStartedAt = null;
    final AudioRecorder? recorder = _recorderInstance;
    _recorderInstance = null;
    if (recorder != null) {
      try {
        await recorder.dispose();
      } catch (_) {}
    }
    return super.close();
  }
}
