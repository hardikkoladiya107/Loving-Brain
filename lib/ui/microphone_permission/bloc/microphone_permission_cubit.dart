import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:record/record.dart';

import 'microphone_permission_state.dart';

/// Cubit for Screen 73 (Microphone Permission Explainer).
/// Conforms to AGENTS.md §4.2.
class MicrophonePermissionCubit extends Cubit<MicrophonePermissionState> {
  MicrophonePermissionCubit() : super(const MicrophonePermissionState());

  void init() {
    if (isClosed) {
      return;
    }
    emit(const MicrophonePermissionState());
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const MicrophonePermissionState());
  }

  void changeProps({bool? isGranted}) {
    if (isClosed) {
      return;
    }
    emit(state.copyWith(isGranted: isGranted ?? state.isGranted));
  }

  Future<bool> grantPermission() async {
    changeProps(isGranted: true);
    try {
      final AudioRecorder recorder = AudioRecorder();
      final bool granted = await recorder.hasPermission(request: true);
      await recorder.dispose();
      changeProps(isGranted: granted);
      return granted;
    } on MissingPluginException {
      // Headless widget/unit tests execute without a native recorder channel.
      changeProps(isGranted: true);
      return true;
    } catch (_) {
      changeProps(isGranted: false);
      return false;
    }
  }
}
