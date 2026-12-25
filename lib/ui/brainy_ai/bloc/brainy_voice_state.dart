import 'dart:io';

class BrainyVoiceState {
  final bool isRecording;
  final bool isProcessing;
  final bool awaitingConfirm;
  final bool recordingFailed;
  final bool transcriptionFailed;
  final bool recordingTooShort;
  final int elapsedSeconds;
  final String previewText;
  final File? recordedFile;
  final String topic;
  final bool autoSpeakReply;
  final String errorMessage;

  const BrainyVoiceState({
    this.isRecording = false,
    this.isProcessing = false,
    this.awaitingConfirm = false,
    this.recordingFailed = false,
    this.transcriptionFailed = false,
    this.recordingTooShort = false,
    this.elapsedSeconds = 0,
    this.previewText = '',
    this.recordedFile,
    this.topic = 'Behaviour',
    this.autoSpeakReply = true,
    this.errorMessage = '',
  });

  BrainyVoiceState copyWith({
    bool? isRecording,
    bool? isProcessing,
    bool? awaitingConfirm,
    bool? recordingFailed,
    bool? transcriptionFailed,
    bool? recordingTooShort,
    int? elapsedSeconds,
    String? previewText,
    File? recordedFile,
    String? topic,
    bool? autoSpeakReply,
    String? errorMessage,
    bool clearRecordedFile = false,
  }) {
    return BrainyVoiceState(
      isRecording: isRecording ?? this.isRecording,
      isProcessing: isProcessing ?? this.isProcessing,
      awaitingConfirm: awaitingConfirm ?? this.awaitingConfirm,
      recordingFailed: recordingFailed ?? this.recordingFailed,
      transcriptionFailed: transcriptionFailed ?? this.transcriptionFailed,
      recordingTooShort: recordingTooShort ?? this.recordingTooShort,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      previewText: previewText ?? this.previewText,
      recordedFile: clearRecordedFile
          ? null
          : (recordedFile ?? this.recordedFile),
      topic: topic ?? this.topic,
      autoSpeakReply: autoSpeakReply ?? this.autoSpeakReply,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
