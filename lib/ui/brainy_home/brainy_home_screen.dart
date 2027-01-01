import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/permission_helper.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/brainy_ai/sheets/brainy_voice_sheet.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';

import 'bloc/brainy_home_cubit.dart';
import 'bloc/brainy_home_state.dart';

class BrainyHomeScreen extends StatefulWidget {
  const BrainyHomeScreen({super.key});

  @override
  State<BrainyHomeScreen> createState() => _BrainyHomeScreenState();
}

class _BrainyHomeScreenState extends State<BrainyHomeScreen> {
  final TextEditingController _textController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _voiceRepliesEnabled = true;

  @override
  void initState() {
    super.initState();
    _voiceRepliesEnabled =
        preferences.getBool(
          SharedPreference.brainyVoiceOutputAutoSpeak,
          defValue: false,
        ) ??
        false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BrainyHomeCubit>().init();
    });
  }

  void _syncVoiceRepliesPreference() {
    if (!mounted) return;
    final bool latest =
        preferences.getBool(
          SharedPreference.brainyVoiceOutputAutoSpeak,
          defValue: false,
        ) ??
        false;
    if (latest != _voiceRepliesEnabled) {
      setState(() => _voiceRepliesEnabled = latest);
    }
  }

  Future<void> _toggleVoiceReplies() async {
    final bool next = !_voiceRepliesEnabled;
    setState(() => _voiceRepliesEnabled = next);
    await preferences.putBool(
      SharedPreference.brainyVoiceOutputAutoSpeak,
      next,
    );
  }

  Future<void> _openVoiceAskSheet(BuildContext context, String topic) async {
    FocusScope.of(context).unfocus();
    final bool granted = await PermissionHelper.ensureMicrophonePermission(
      context,
    );
    if (!granted || !context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => BrainyVoiceSheet(
        topic: topic,
        initialAutoSpeak: _voiceRepliesEnabled,
        onSendVoiceQuestion:
            (
              File? audioFile,
              String text,
              Duration recordedDuration,
              bool autoSpeakReply,
            ) async {
              if (!mounted) {
                return;
              }
              setState(() => _voiceRepliesEnabled = autoSpeakReply);
              await preferences.putBool(
                SharedPreference.brainyVoiceOutputAutoSpeak,
                autoSpeakReply,
              );
              if (!context.mounted) return;
              final String draft = _textController.text.trim();
              final String spoken = text.trim();
              final String combined = draft.isNotEmpty && spoken.isNotEmpty
                  ? '$draft $spoken'
                  : (spoken.isNotEmpty ? spoken : draft);
              if (combined.isEmpty && audioFile == null) return;
              context.read<BrainyHomeCubit>().clearChatText();
              _textController.clear();
              await context.push(
                RoutePaths.brainyConversation,
                extra: <String, dynamic>{
                  'initialAudioFile': audioFile,
                  'initialChat': combined,
                  'topic': topic,
                  'autoSpeak': autoSpeakReply,
                },
              );
              _syncVoiceRepliesPreference();
            },
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _openConversation(
    BuildContext context, {
    required String initialChat,
    required String topic,
  }) async {
    final String trimmed = initialChat.trim();
    if (trimmed.isEmpty) return;
    context.read<BrainyHomeCubit>().clearChatText();
    _textController.clear();
    FocusScope.of(context).unfocus();
    await context.push(
      RoutePaths.brainyConversation,
      extra: <String, dynamic>{
        'initialChat': trimmed,
        'topic': topic,
        'autoSpeak': _voiceRepliesEnabled,
      },
    );
    _syncVoiceRepliesPreference();
  }

  Future<void> _showImageSourcePicker(
    BuildContext context,
    String topic,
  ) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
            ),
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: greyColor4,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ),
                  16.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.attachPhotosTitle,
                    "Attach Photos",
                  ).appText(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                    fraunces: true,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.attachPhotosSubtitle,
                    "Take a new photo or choose from your gallery",
                  ).appText(
                    fontSize: 13,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                  20.spaceH,
                  InkWell(
                    borderRadius: BorderRadius.circular(16.r),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      try {
                        final XFile? picked = await _imagePicker.pickImage(
                          source: ImageSource.camera,
                          imageQuality: 80,
                        );
                        if (picked != null && context.mounted) {
                          final String draft = _textController.text.trim();
                          context.read<BrainyHomeCubit>().clearChatText();
                          _textController.clear();
                          await context.push(
                            RoutePaths.brainyConversation,
                            extra: <String, dynamic>{
                              'initialImagePaths': <String>[picked.path],
                              if (draft.isNotEmpty) 'initialChat': draft,
                              'topic': topic,
                              'autoSpeak': _voiceRepliesEnabled,
                            },
                          );
                          _syncVoiceRepliesPreference();
                        }
                      } catch (_) {
                        if (context.mounted) {
                          showSnackBar(
                            message: AppLocale.tr(
                              context,
                              LocaleKeys.cameraAccessError,
                              'Could not open camera or photos right now. Check app permissions in Settings.',
                            ),
                            type: SnackBarType.ERROR,
                          );
                        }
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 14.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF9FD),
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: const Color(0xFFECEBFA)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44.w,
                            height: 44.w,
                            decoration: const BoxDecoration(
                              color: Color(0xFFEEEBFF),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.camera_alt_rounded,
                              color: secondaryColor,
                              size: 22.sp,
                            ),
                          ),
                          14.spaceW,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.pickFromCamera,
                                  "Camera",
                                ).appText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                                2.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.takeNewPhotoSubtitle,
                                  "Take a new photo using your camera",
                                ).appText(
                                  fontSize: 12,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: greyColor4,
                            size: 22.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                  12.spaceH,
                  InkWell(
                    borderRadius: BorderRadius.circular(16.r),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      try {
                        final List<XFile> pickedList = await _imagePicker
                            .pickMultiImage(imageQuality: 80);
                        if (pickedList.isNotEmpty && context.mounted) {
                          final String draft = _textController.text.trim();
                          context.read<BrainyHomeCubit>().clearChatText();
                          _textController.clear();
                          final List<String> paths = pickedList
                              .map((XFile e) => e.path)
                              .toList();
                          await context.push(
                            RoutePaths.brainyConversation,
                            extra: <String, dynamic>{
                              'initialImagePaths': paths,
                              if (draft.isNotEmpty) 'initialChat': draft,
                              'topic': topic,
                              'autoSpeak': _voiceRepliesEnabled,
                            },
                          );
                          _syncVoiceRepliesPreference();
                        }
                      } catch (_) {
                        if (context.mounted) {
                          showSnackBar(
                            message: AppLocale.tr(
                              context,
                              LocaleKeys.cameraAccessError,
                              'Could not open camera or photos right now. Check app permissions in Settings.',
                            ),
                            type: SnackBarType.ERROR,
                          );
                        }
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 14.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF9FD),
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: const Color(0xFFECEBFA)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44.w,
                            height: 44.w,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFF2EE),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.photo_library_rounded,
                              color: primaryColor,
                              size: 22.sp,
                            ),
                          ),
                          14.spaceW,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.pickGallery,
                                  "Gallery",
                                ).appText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                                2.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.selectPhotosGallerySubtitle,
                                  "Select one or multiple photos from gallery",
                                ).appText(
                                  fontSize: 12,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: greyColor4,
                            size: 22.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BrainyHomeCubit, BrainyHomeState>(
      builder: (context, state) {
        if (_textController.text != state.chatText) {
          _textController.value = _textController.value.copyWith(
            text: state.chatText,
            selection: TextSelection.collapsed(offset: state.chatText.length),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.w,
                top: -150.h,
                child: IgnorePointer(
                  child: Container(
                    width: 400.w,
                    height: 400.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                          const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _buildTopBar(context),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          10.spaceH,
                          Row(
                            children: [
                              Image.asset(
                                Assets.v2.images.imgBrainyHome.path,
                                width: 74.w,
                                height: 88.h,
                                fit: BoxFit.contain,
                              ),
                              14.spaceW,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.hiParentImBrainy,
                                      "Hi ${state.parentName}, I'm Brainy",
                                      namedArgs: <String, String>{
                                        'parentName': state.parentName,
                                      },
                                    ).appText(
                                      fontSize: 22,
                                      fraunces: true,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                      height: 1.18,
                                    ),
                                    6.spaceH,
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.brainyContextIntro,
                                      "I know ${state.childName}'s age, recent sleep and what you're working on.",
                                      namedArgs: <String, String>{
                                        'childName': state.childName,
                                      },
                                    ).appText(
                                      fontSize: 13.5,
                                      color: greyColor,
                                      textAlign: TextAlign.start,
                                      height: 1.35,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          18.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.topicsUpper,
                            "TOPICS",
                          ).appText(
                            fontSize: 12,
                            color: secondaryColor,
                            fontWeight: FontWeight.w700,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          ValueListenableBuilder<int>(
                            valueListenable: PilotFeatureFlags.instance.changes,
                            builder: (BuildContext context, int _, Widget? _) {
                              return Wrap(
                                spacing: 8.w,
                                runSpacing: 8.h,
                                children: [
                                  _buildTopicChip(context, state, "Sleep"),
                                  _buildTopicChip(context, state, "Behaviour"),
                                  _buildTopicChip(context, state, "Mood"),
                                  _buildTopicChip(context, state, "Health"),
                                  _buildTopicChip(context, state, "General"),
                                  if (PilotFeatureFlags
                                      .instance
                                      .enableMilestones)
                                    _buildTopicChip(
                                      context,
                                      state,
                                      "Milestones",
                                    ),
                                ],
                              );
                            },
                          ),
                          18.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.suggestedForTodayUpper,
                            "SUGGESTED FOR TODAY",
                          ).appText(
                            fontSize: 12,
                            color: greyColor4,
                            fontWeight: FontWeight.w700,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          ...state.suggestedQuestions.map(
                            (q) => Padding(
                              padding: EdgeInsets.only(bottom: 8.h),
                              child: _buildSuggestedCard(
                                context,
                                state,
                                _localizedQuestion(context, q),
                              ),
                            ),
                          ),
                          12.spaceH,
                        ],
                      ),
                    ),
                    _buildBottomInputAndNav(context, state),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Spacer(),
          Row(
            children: [
              _topActionButton(
                label: AppLocale.tr(context, LocaleKeys.history, 'History'),
                onTap: () {
                  context.push(RoutePaths.brainyHistory);
                },
              ),
              8.spaceW,
              _topActionButton(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.savedShortLabel,
                  'Saved',
                ),
                onTap: () {
                  context.push(RoutePaths.brainySaved);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _topActionButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 40.h, minWidth: 68.w),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: const Color(0xFFF0E9E2)),
        ),
        child: label.appText(
          fontSize: 13.5,
          color: greyColor9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
    );
  }

  Widget _buildTopicChip(
    BuildContext context,
    BrainyHomeState state,
    String title,
  ) {
    final bool isSelected = title == state.selectedTopic;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: isSelected ? indigoLight : Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: isSelected ? secondaryColor : const Color(0xFFF0E9E2),
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24.r),
          onTap: () => context.read<BrainyHomeCubit>().setTopic(title),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            child: _localizedTopicLabel(context, title).appText(
              fontSize: 13.5,
              color: isSelected ? secondaryColor : greyColor9,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  String _localizedTopicLabel(BuildContext context, String topic) {
    switch (topic) {
      case 'Sleep':
        return AppLocale.tr(context, LocaleKeys.sleep, 'Sleep');
      case 'Behaviour':
        return AppLocale.tr(
          context,
          LocaleKeys.quickUpdateBehaviour,
          'Behaviour',
        );
      case 'Mood':
        return AppLocale.tr(context, LocaleKeys.quickUpdateMood, 'Mood');
      case 'Health':
        return AppLocale.tr(context, LocaleKeys.healthTitle, 'Health');
      case 'General':
        return AppLocale.tr(context, LocaleKeys.topicGeneral, 'General');
      case 'Milestones':
        return AppLocale.tr(
          context,
          LocaleKeys.milestonesTopicLabel,
          'Milestones',
        );
      default:
        return topic;
    }
  }

  String _localizedQuestion(BuildContext context, String q) {
    if (q == 'Why is bedtime harder lately?') {
      return AppLocale.tr(
        context,
        LocaleKeys.defaultQuestionBedtimeHarder,
        'Why is bedtime harder lately?',
      );
    }
    if (q == 'What can I try tonight?') {
      return AppLocale.tr(
        context,
        LocaleKeys.qWhatCanITryTonight,
        'What can I try tonight?',
      );
    }
    if (q == 'How to handle evening meltdowns?') {
      return AppLocale.tr(
        context,
        LocaleKeys.qEveningMeltdowns,
        'How to handle evening meltdowns?',
      );
    }
    return q;
  }

  Widget _buildSuggestedCard(
    BuildContext context,
    BrainyHomeState state,
    String text,
  ) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: const Color(0xFFF2ECE6)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20.r),
            onTap: () => _openConversation(
              context,
              initialChat: text,
              topic: state.selectedTopic,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
              child: text.appText(
                fontSize: 13.5,
                color: greyColor9,
                fontWeight: FontWeight.w500,
                textAlign: TextAlign.start,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomInputAndNav(BuildContext context, BrainyHomeState state) {
    final bool hasText = state.chatText.trim().isNotEmpty;
    final bool isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const <double>[0.0, 0.14],
          colors: <Color>[
            const Color(0xFFFEF8F4).withValues(alpha: 0.0),
            const Color(0xFFFEF8F4),
          ],
        ),
      ),
      padding: EdgeInsets.only(top: 6.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isKeyboardOpen)
            Padding(
              padding: EdgeInsets.only(left: 20.w, right: 20.w, bottom: 8.h),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F1FD),
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(
                            color: secondaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18.r),
                          onTap: () =>
                              _openVoiceAskSheet(context, state.selectedTopic),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 8.h,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(
                                  Icons.mic_rounded,
                                  color: secondaryColor,
                                  size: 16.sp,
                                ),
                                5.spaceW,
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.askByVoice,
                                          'Ask by voice',
                                        ).appText(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: secondaryColor,
                                          maxLines: 1,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  8.spaceW,
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        decoration: BoxDecoration(
                          color: _voiceRepliesEnabled
                              ? secondaryColor
                              : Colors.white,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(
                            color: _voiceRepliesEnabled
                                ? secondaryColor
                                : const Color(0xFFE6DFD8),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18.r),
                          onTap: _toggleVoiceReplies,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 8.h,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(
                                  _voiceRepliesEnabled
                                      ? Icons.volume_up_rounded
                                      : Icons.volume_off_rounded,
                                  color: _voiceRepliesEnabled
                                      ? Colors.white
                                      : greyColor6,
                                  size: 16.sp,
                                ),
                                5.spaceW,
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.voiceRepliesOnOffStatus,
                                          'Voice replies: ${_voiceRepliesEnabled ? 'On' : 'Off'}',
                                          namedArgs: <String, String>{
                                            'status': _voiceRepliesEnabled
                                                ? AppLocale.tr(
                                                    context,
                                                    LocaleKeys.voiceToggleOn,
                                                    'On',
                                                  )
                                                : AppLocale.tr(
                                                    context,
                                                    LocaleKeys.voiceToggleOff,
                                                    'Off',
                                                  ),
                                          },
                                        ).appText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: _voiceRepliesEnabled
                                              ? Colors.white
                                              : darkBlue,
                                          maxLines: 1,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.only(
              right: 20.w,
              left: 20.w,
              top: 0.h,
              bottom: isKeyboardOpen ? 8.h : 10.h,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _textController,
                    hint: AppLocale.tr(
                      context,
                      LocaleKeys.askBrainyInputHint,
                      'Ask Brainy...',
                    ),
                    hintMaxLines: 1,
                    hintStyle: getTextStyle(
                      fontSize: 14.sp,
                      color: greyColor4,
                      fontWeight: FontWeight.w400,
                    ),
                    tfType: TFTYPE.FILLED,
                    filled: true,
                    fillColor: Colors.white,
                    border: Border.all(color: const Color(0xFFF0E9E2)),
                    borderRadius: BorderRadius.circular(27.r),
                    maxLines: 4,
                    minLines: 1,
                    textAlignVertical: TextAlignVertical.center,
                    rowCrossAxisAlignment: CrossAxisAlignment.center,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 10.h,
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(
                            minWidth: 32.w,
                            minHeight: 32.w,
                          ),
                          onPressed: () => _showImageSourcePicker(
                            context,
                            state.selectedTopic,
                          ),
                          icon: Icon(
                            Icons.image_outlined,
                            color: greyColor4,
                            size: 20.sp,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(
                            minWidth: 34.w,
                            minHeight: 34.w,
                          ),
                          tooltip: AppLocale.tr(
                            context,
                            LocaleKeys.askByVoice,
                            'Ask by voice',
                          ),
                          onPressed: () =>
                              _openVoiceAskSheet(context, state.selectedTopic),
                          icon: Icon(
                            Icons.mic_none_rounded,
                            color: secondaryColor,
                            size: 21.sp,
                          ),
                        ),
                        6.spaceW,
                      ],
                    ),
                    onChanged: (val) {
                      context.read<BrainyHomeCubit>().updateChatText(val);
                    },
                    onSubmitted: (val) => _openConversation(
                      context,
                      initialChat: val,
                      topic: state.selectedTopic,
                    ),
                  ),
                ),
                12.spaceW,
                Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: hasText
                          ? secondaryColor
                          : secondaryColor.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(27.r),
                      onTap: hasText
                          ? () => _openConversation(
                              context,
                              initialChat: state.chatText,
                              topic: state.selectedTopic,
                            )
                          : null,
                      child: SizedBox(
                        width: 54.h,
                        height: 54.h,
                        child: Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 22.sp,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isKeyboardOpen)
            SizedBox(
              height: 90.h,
            ), // padding so it floats above the actual base_screen navigation bar
        ],
      ),
    );
  }
}
