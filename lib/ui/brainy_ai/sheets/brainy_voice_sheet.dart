import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/brainy_ai/bloc/brainy_voice_cubit.dart';
import 'package:loving_brain/ui/brainy_ai/bloc/brainy_voice_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

class BrainyVoiceSheet extends StatefulWidget {
  const BrainyVoiceSheet({
    super.key,
    this.topic,
    this.actionButtonTitle,
    this.addsToMessage = false,
    this.initialAutoSpeak,
    this.onSendAudio,
    this.onSendVoiceQuestion,
  });

  final String? topic;
  final String? actionButtonTitle;

  /// Chat composer keeps the note above the message box when true.
  final bool addsToMessage;
  final bool? initialAutoSpeak;
  final void Function(
    File? audioFile,
    String transcriptText,
    Duration recordedDuration,
  )?
  onSendAudio;
  final void Function(
    File? audioFile,
    String transcriptText,
    Duration recordedDuration,
    bool autoSpeakReply,
  )?
  onSendVoiceQuestion;

  @override
  State<BrainyVoiceSheet> createState() => _BrainyVoiceSheetState();
}

class _BrainyVoiceSheetState extends State<BrainyVoiceSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final TextEditingController _transcriptController = TextEditingController();
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _submitted = false;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BrainyVoiceCubit>().init(
        topic: widget.topic,
        initialAutoSpeak: widget.initialAutoSpeak,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _transcriptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return BlocConsumer<BrainyVoiceCubit, BrainyVoiceState>(
      listenWhen: (BrainyVoiceState previous, BrainyVoiceState next) {
        return previous.isRecording != next.isRecording ||
            previous.awaitingConfirm != next.awaitingConfirm ||
            previous.previewText != next.previewText;
      },
      listener: (BuildContext context, BrainyVoiceState state) {
        if (state.isRecording) {
          if (!_controller.isAnimating) {
            _controller.repeat();
          }
        } else {
          _controller.stop();
        }
        if (!state.awaitingConfirm && _transcriptController.text.isNotEmpty) {
          _transcriptController.clear();
        } else if (state.awaitingConfirm &&
            _transcriptController.text != state.previewText) {
          _transcriptController.value = TextEditingValue(
            text: state.previewText,
            selection: TextSelection.collapsed(
              offset: state.previewText.length,
            ),
          );
        }
      },
      builder: (BuildContext context, BrainyVoiceState state) {
        final BrainyVoiceCubit cubit = context.read<BrainyVoiceCubit>();
        return PopScope(
          canPop: true,
          onPopInvokedWithResult: (bool didPop, Object? _) {
            if (didPop && !_submitted) {
              cubit.cancelRecording();
            }
          },
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 28.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: greyColor4,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    24.spaceH,
                    Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFAF9FF),
                      ),
                      padding: EdgeInsets.all(10.r),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFF4F3FF),
                        ),
                        padding: EdgeInsets.all(10.r),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: state.recordingFailed
                                ? const Color(0xFFFFF4ED)
                                : const Color(0xFFECEAFF),
                          ),
                          padding: EdgeInsets.all(16.r),
                          child: Icon(
                            state.recordingFailed
                                ? Icons.mic_off_rounded
                                : state.awaitingConfirm
                                ? (state.previewText.trim().isNotEmpty
                                      ? Icons.check_rounded
                                      : Icons.edit_note_rounded)
                                : (state.isProcessing
                                      ? Icons.hourglass_top_rounded
                                      : Icons.mic_rounded),
                            color: state.recordingFailed
                                ? const Color(0xFFB45309)
                                : secondaryColor,
                            size: 42.sp,
                          ),
                        ),
                      ),
                    ),
                    20.spaceH,
                    SizedBox(
                      height: 64.h,
                      child: Center(child: _buildRecorderVisual(state)),
                    ),
                    16.spaceH,
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      child: _headline(state).appText(
                        fontSize: 22,
                        fraunces: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    8.spaceH,
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      child: _subtitle(state).appText(
                        fontSize: 13.5,
                        color:
                            (state.recordingFailed ||
                                (state.awaitingConfirm &&
                                    state.previewText.trim().isEmpty))
                            ? const Color(0xFFB45309)
                            : greyColor6,
                        textAlign: TextAlign.center,
                        height: 1.4,
                      ),
                    ),
                    if (state.awaitingConfirm) ...<Widget>[
                      16.spaceH,
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF8F5),
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: const Color(0xFFE9E2DC)),
                        ),
                        child: TextField(
                          controller: _transcriptController,
                          minLines: 2,
                          maxLines: 4,
                          onChanged: cubit.setPreviewText,
                          style: getTextStyle(fontSize: 14.sp, color: darkBlue),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: AppLocale.tr(
                              context,
                              LocaleKeys.editBrainyHeardHint,
                              'Edit what Brainy heard (optional), or send voice note',
                            ),
                          ),
                        ),
                      ),
                      12.spaceH,
                      InkWell(
                        borderRadius: BorderRadius.circular(16.r),
                        onTap: cubit.toggleAutoSpeakReply,
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: state.autoSpeakReply
                                ? const Color(0xFFF3F1FD)
                                : const Color(0xFFF8F5F2),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: state.autoSpeakReply
                                  ? secondaryColor.withValues(alpha: 0.35)
                                  : const Color(0xFFE9E2DC),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                state.autoSpeakReply
                                    ? Icons.volume_up_rounded
                                    : Icons.volume_off_rounded,
                                size: 18.sp,
                                color: state.autoSpeakReply
                                    ? secondaryColor
                                    : greyColor6,
                              ),
                              10.spaceW,
                              Expanded(
                                child:
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.speakBrainyReplyAloud,
                                      "Speak Brainy's reply aloud",
                                    ).appText(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: state.autoSpeakReply
                                      ? secondaryColor
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                child:
                                    (state.autoSpeakReply
                                            ? AppLocale.tr(
                                                context,
                                                LocaleKeys.voiceToggleOn,
                                                'On',
                                              )
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys.voiceToggleOff,
                                                'Off',
                                              ))
                                        .appText(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: state.autoSpeakReply
                                              ? Colors.white
                                              : greyColor6,
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.previewText.trim().isNotEmpty &&
                          state.errorMessage.trim().isNotEmpty) ...<Widget>[
                        8.spaceH,
                        state.errorMessage.appText(
                          fontSize: 12,
                          color: const Color(0xFFB45309),
                          fontWeight: FontWeight.w600,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                    22.spaceH,
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: AppButton(
                            title: state.awaitingConfirm
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.recordAgain,
                                    'Record again',
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.cancel,
                                    'Cancel',
                                  ),
                            onTap: () async {
                              if (state.awaitingConfirm) {
                                await cubit.retryRecording();
                                return;
                              }
                              _submitted = false;
                              await cubit.cancelRecording();
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                            backgroundColor: Colors.white,
                            textColor: greyColor9,
                            padding: EdgeInsets.zero,
                            height: 48.h,
                            borderColor: const Color(0xFFE8E8E8),
                          ),
                        ),
                        14.spaceW,
                        Expanded(
                          child: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _transcriptController,
                            builder: (BuildContext _, TextEditingValue textVal, Widget? _) {
                              final bool needsTypedOrHeardText =
                                  state.awaitingConfirm &&
                                  !widget.addsToMessage &&
                                  textVal.text.trim().isEmpty;
                              final bool isDisabled =
                                  state.isProcessing || needsTypedOrHeardText;
                              return AppButton(
                                height: 48.h,
                                isLoading: state.isProcessing,
                                title: _primaryTitle(state),
                                onTap: isDisabled
                                    ? null
                                    : () async {
                                        if (state.recordingFailed) {
                                          await cubit.retryRecording();
                                          return;
                                        }
                                        if (!state.awaitingConfirm) {
                                          final (
                                            File? file,
                                            String text,
                                          ) = await cubit
                                              .stopAndPrepareTranscript();
                                          if (!context.mounted) return;
                                          if ((file == null ||
                                                  !await file.exists()) &&
                                              text.trim().isEmpty) {
                                            if (!context.mounted) return;
                                            showSnackBar(
                                              message:
                                                  cubit.state.errorMessage
                                                      .trim()
                                                      .isNotEmpty
                                                  ? cubit.state.errorMessage
                                                  : AppLocale.tr(
                                                      context,
                                                      LocaleKeys
                                                          .brainyNoAudioRecorded,
                                                      'No audio was recorded. Please speak and try again.',
                                                    ),
                                              type: SnackBarType.ERROR,
                                            );
                                            return;
                                          }
                                          if (widget.addsToMessage &&
                                              widget.onSendAudio != null &&
                                              widget.onSendVoiceQuestion ==
                                                  null) {
                                            if (!context.mounted) return;
                                            final Duration recordedDuration =
                                                Duration(
                                                  seconds: cubit
                                                      .state
                                                      .elapsedSeconds,
                                                );
                                            _submitted = true;
                                            Navigator.of(context).pop();
                                            widget.onSendAudio!(
                                              file,
                                              text,
                                              recordedDuration,
                                            );
                                          }
                                          return;
                                        }

                                        final NavigatorState navigator =
                                            Navigator.of(context);
                                        final (File? file, String text) = cubit
                                            .confirmPreparedNote();
                                        final String resolvedText =
                                            _transcriptController.text
                                                .trim()
                                                .isNotEmpty
                                            ? _transcriptController.text.trim()
                                            : text.trim();
                                        final bool fileExists =
                                            file != null && file.existsSync();
                                        if (!fileExists &&
                                            resolvedText.isEmpty) {
                                          if (!context.mounted) return;
                                          showSnackBar(
                                            message: AppLocale.tr(
                                              context,
                                              LocaleKeys.brainyNoAudioRecorded,
                                              'No audio was recorded. Please speak and try again.',
                                            ),
                                            type: SnackBarType.ERROR,
                                          );
                                          return;
                                        }

                                        final Duration recordedDuration =
                                            Duration(
                                              seconds:
                                                  cubit.state.elapsedSeconds,
                                            );
                                        final bool autoSpeak =
                                            cubit.state.autoSpeakReply;
                                        _submitted = true;
                                        if (navigator.canPop()) {
                                          navigator.pop();
                                        }
                                        if (widget.onSendVoiceQuestion !=
                                            null) {
                                          widget.onSendVoiceQuestion!(
                                            file,
                                            resolvedText,
                                            recordedDuration,
                                            autoSpeak,
                                          );
                                        } else if (widget.onSendAudio != null) {
                                          widget.onSendAudio!(
                                            file,
                                            resolvedText,
                                            recordedDuration,
                                          );
                                        } else {
                                          context.push(
                                            RoutePaths.brainyConversation,
                                            extra: <String, dynamic>{
                                              'initialChat': resolvedText,
                                              'initialAudioFile': file,
                                              'topic': widget.topic,
                                              'autoSpeak': autoSpeak,
                                            },
                                          );
                                        }
                                      },
                                backgroundColor: isDisabled
                                    ? secondaryColor.withValues(alpha: 0.4)
                                    : secondaryColor,
                                borderColor: isDisabled
                                    ? secondaryColor.withValues(alpha: 0.4)
                                    : secondaryColor,
                                textColor: Colors.white,
                                padding: EdgeInsets.zero,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecorderVisual(BrainyVoiceState state) {
    if (state.isRecording) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          final double t = _controller.value * 2 * math.pi;
          const List<double> baseHeights = <double>[18, 28, 40, 48, 40, 28, 18];
          const List<double> swings = <double>[8, 12, 16, 14, 16, 12, 8];
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List<Widget>.generate(baseHeights.length, (int i) {
              final double wave = (math.sin(t + (i * 0.7)) + 1) / 2;
              return _buildEqBar((baseHeights[i] + swings[i] * wave).h);
            }),
          );
        },
      );
    }

    if (state.awaitingConfirm) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F3FF),
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: secondaryColor.withValues(alpha: 0.28),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.graphic_eq_rounded, color: secondaryColor, size: 18.sp),
            8.spaceW,
            _clock(state.elapsedSeconds).appText(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: secondaryColor,
              letterSpacing: 0.2,
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  String _headline(BrainyVoiceState state) {
    if (state.recordingFailed) {
      if (state.recordingTooShort) {
        return AppLocale.tr(
          context,
          LocaleKeys.voiceNoSpeechDetectedHeadline,
          "Didn't catch any speech",
        );
      }
      return AppLocale.tr(
        context,
        LocaleKeys.microphoneUnavailable,
        'Microphone unavailable',
      );
    }
    if (state.isProcessing) {
      return AppLocale.tr(
        context,
        LocaleKeys.listeningToQuestion,
        'Listening to your question',
      );
    }
    if (state.awaitingConfirm) {
      if (state.previewText.trim().isNotEmpty) {
        return AppLocale.tr(
          context,
          LocaleKeys.readyToAskBrainy,
          'Ready to ask Brainy',
        );
      }
      if (state.transcriptionFailed) {
        return AppLocale.tr(
          context,
          LocaleKeys.voiceTranscriptionFailedHeadline,
          'Could not transcribe audio',
        );
      }
      return AppLocale.tr(
        context,
        LocaleKeys.voiceNoSpeechDetectedHeadline,
        "Didn't catch any speech",
      );
    }
    return _clock(state.elapsedSeconds);
  }

  String _subtitle(BrainyVoiceState state) {
    if (state.recordingFailed) {
      return state.errorMessage.trim().isNotEmpty
          ? state.errorMessage
          : AppLocale.tr(
              context,
              LocaleKeys.youCanStillTypeMessage,
              'You can still type your message.',
            );
    }
    if (state.isProcessing) {
      return AppLocale.tr(
        context,
        LocaleKeys.transcribingWhatYouSaid,
        'Transcribing what you said…',
      );
    }
    if (state.awaitingConfirm) {
      if (state.previewText.trim().isNotEmpty) {
        return AppLocale.tr(
          context,
          LocaleKeys.reviewOrEditHeard,
          'Review or edit what Brainy heard, then send.',
        );
      }
      return state.errorMessage.trim().isNotEmpty
          ? state.errorMessage
          : AppLocale.tr(
              context,
              LocaleKeys.voiceNoSpeechDetectedSubtitle,
              'Speak closer to the microphone and tap Record again, or type your question below.',
            );
    }
    return AppLocale.tr(
      context,
      LocaleKeys.speakQuestionMultilingualHint,
      'Speak your question in English, Malayalam, Hindi, or Tamil. Tap Done when finished.',
    );
  }

  String _primaryTitle(BrainyVoiceState state) {
    if (state.recordingFailed) {
      return AppLocale.tr(context, LocaleKeys.tryAgainAction, 'Try again');
    }
    if (state.isProcessing) {
      return AppLocale.tr(
        context,
        LocaleKeys.transcribingLoading,
        'Transcribing...',
      );
    }
    if (!state.awaitingConfirm) {
      return AppLocale.tr(context, LocaleKeys.done, 'Done');
    }
    final String custom = (widget.actionButtonTitle ?? '').trim();
    if (custom.isNotEmpty) return custom;
    return widget.addsToMessage
        ? AppLocale.tr(context, LocaleKeys.addToMessage, 'Add to message')
        : AppLocale.tr(context, LocaleKeys.askBrainyAction, 'Ask Brainy');
  }

  String _clock(int totalSeconds) {
    final int safe = totalSeconds < 0 ? 0 : totalSeconds;
    final int minutes = safe ~/ 60;
    final int seconds = safe % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildEqBar(double height) {
    return Container(
      width: 6.w,
      height: height,
      margin: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        color: secondaryColor,
        borderRadius: BorderRadius.circular(4.r),
      ),
    );
  }
}
