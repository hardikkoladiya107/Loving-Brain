import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/ui/brainy_ai/bloc/brainy_voice_cubit.dart';
import 'package:loving_brain/ui/brainy_ai/bloc/brainy_voice_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'isRecording') {
              return false;
            }
            if (methodCall.method == 'hasPermission') {
              return true;
            }
            return null;
          },
        );
  });

  test('Voice recording failure does not leave isRecording true', () async {
    final BrainyVoiceCubit cubit = BrainyVoiceCubit();
    cubit.changeProps(isRecording: true, recordingFailed: false);
    cubit.changeProps(isRecording: false, recordingFailed: true);
    final BrainyVoiceState state = cubit.state;
    expect(state.isRecording, isFalse);
    expect(state.recordingFailed, isTrue);
    await cubit.close();
  });

  test('Awaiting confirm stays false until transcript is prepared', () async {
    final BrainyVoiceCubit cubit = BrainyVoiceCubit();
    expect(cubit.state.awaitingConfirm, isFalse);
    cubit.changeProps(
      awaitingConfirm: true,
      previewText: 'Why is bedtime harder?',
    );
    expect(cubit.state.awaitingConfirm, isTrue);
    expect(cubit.state.previewText, contains('bedtime'));
    await cubit.cancelRecording();
    expect(cubit.state.awaitingConfirm, isFalse);
    expect(cubit.state.previewText, isEmpty);
    await cubit.close();
  });

  test(
    'stopAndPrepareTranscript handles success, API error, silence, and empty files',
    () async {
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'brainy_voice_test_',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final File validAudio = File('${tempDir.path}/sample.m4a')
        ..writeAsBytesSync(<int>[1, 2, 3, 4, 5, 6]);
      final File emptyAudio = File('${tempDir.path}/empty.m4a')
        ..writeAsBytesSync(<int>[]);

      final BrainyVoiceCubit cubit = BrainyVoiceCubit();

      // 1. Empty file fails safely without attempting transcription
      final (File? f0, String t0) = await cubit.stopAndPrepareTranscript(
        testAudioFile: emptyAudio,
      );
      expect(f0, isNull);
      expect(t0, isEmpty);
      expect(cubit.state.recordingFailed, isTrue);
      expect(cubit.state.awaitingConfirm, isFalse);

      // 2. API transcription error marks transcriptionFailed & preserves error message
      cubit.transcribeOverride = ({required File file}) async =>
          ApiResultStatus.error(error: Exception('Voice service unavailable'));
      final (File? f1, String t1) = await cubit.stopAndPrepareTranscript(
        testAudioFile: validAudio,
      );
      expect(f1, isNotNull);
      expect(t1, isEmpty);
      expect(cubit.state.awaitingConfirm, isTrue);
      expect(cubit.state.transcriptionFailed, isTrue);
      expect(cubit.state.errorMessage, contains('Voice service unavailable'));

      // Typing text clears error and clears transcriptionFailed
      cubit.setPreviewText('Why did nap end early?');
      expect(cubit.state.transcriptionFailed, isFalse);
      expect(cubit.state.errorMessage, isEmpty);

      // 3. Whisper returning empty speech (silence) gives non-error retry prompt
      cubit.transcribeOverride = ({required File file}) async =>
          const ApiResultStatus.data(data: <String, dynamic>{'text': ''});
      final (File? f2, String t2) = await cubit.stopAndPrepareTranscript(
        testAudioFile: validAudio,
      );
      expect(f2, isNotNull);
      expect(t2, isEmpty);
      expect(cubit.state.awaitingConfirm, isTrue);
      expect(cubit.state.transcriptionFailed, isFalse);
      expect(cubit.state.errorMessage, isNotEmpty);

      // 4. Successful transcription populates previewText cleanly
      cubit.transcribeOverride = ({required File file}) async =>
          const ApiResultStatus.data(
            data: <String, dynamic>{'text': 'How to settle evening crying?'},
          );
      final (File? f3, String t3) = await cubit.stopAndPrepareTranscript(
        testAudioFile: validAudio,
      );
      expect(f3, isNotNull);
      expect(t3, equals('How to settle evening crying?'));
      expect(cubit.state.awaitingConfirm, isTrue);
      expect(cubit.state.transcriptionFailed, isFalse);
      expect(cubit.state.errorMessage, isEmpty);

      await cubit.close();
    },
  );

  test(
    'Cancelling during in-flight transcription ignores late API response',
    () async {
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'brainy_voice_race_',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final File audioFile = File('${tempDir.path}/race.m4a')
        ..writeAsBytesSync(<int>[10, 20, 30, 40]);

      final Completer<ApiResultStatus> completer = Completer<ApiResultStatus>();
      final BrainyVoiceCubit cubit = BrainyVoiceCubit();
      cubit.transcribeOverride = ({required File file}) => completer.future;

      final Future<(File?, String)> pending = cubit.stopAndPrepareTranscript(
        testAudioFile: audioFile,
      );
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isProcessing, isTrue);

      await cubit.cancelRecording();
      expect(cubit.state.isProcessing, isFalse);
      expect(cubit.state.awaitingConfirm, isFalse);

      completer.complete(
        const ApiResultStatus.data(
          data: <String, dynamic>{'text': 'Stale late transcript'},
        ),
      );
      final (File? fileAfter, String textAfter) = await pending;
      expect(fileAfter, isNull);
      expect(textAfter, isEmpty);
      expect(cubit.state.awaitingConfirm, isFalse);
      expect(cubit.state.previewText, isEmpty);

      await cubit.close();
    },
  );
}
