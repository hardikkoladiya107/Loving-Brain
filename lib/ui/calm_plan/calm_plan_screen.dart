import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/core/energy_bridge_behaviour_calculator.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/v2_notification_scheduler.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

import 'bloc/calm_plan_cubit.dart';
import 'bloc/calm_plan_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

class CalmPlanScreen extends StatefulWidget {
  final BehaviourForecastResult? forecast;

  const CalmPlanScreen({super.key, this.forecast});

  @override
  State<CalmPlanScreen> createState() => _CalmPlanScreenState();
}

class _CalmPlanScreenState extends State<CalmPlanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CalmPlanCubit>().init(forecast: widget.forecast);
      final ChildModel? child = preferences.getChildModel();
      final String childId = child?.reference?.id ?? '';
      if (childId.isNotEmpty) {
        V2NotificationScheduler.cancelCalmHeadsUp(childId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CalmPlanCubit, CalmPlanState>(
      listener: (BuildContext context, CalmPlanState state) {},
      builder: (BuildContext context, CalmPlanState state) {
        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.w,
                top: -150.h,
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
              // Bottom Right Glow
              Positioned(
                right: -150.w,
                bottom: -150.h,
                child: Container(
                  width: 400.w,
                  height: 400.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.6),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  children: [
                    16.spaceH,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: () => AppBackButton.popOrHome(context),
                        borderRadius: BorderRadius.circular(24.r),
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            color: darkBlue,
                            size: 24.sp,
                          ),
                        ),
                      ),
                    ),
                    24.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.calmHeadsUpChip,
                      'Calm Heads-Up',
                    ).appText(
                      fontSize: 32,
                      color: darkBlue,
                      fraunces: true,
                      textAlign: TextAlign.start,
                    ),
                    24.spaceH,
                    _buildRightNowCard(context, state),
                    16.spaceH,
                    _buildAvoidCard(context, state),
                    16.spaceH,
                    _buildAudioCard(context, state),
                    24.spaceH,
                    AppButton(
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.tellUsWhatHappenedBtn,
                        'Tell us what happened',
                      ),
                      onTap: () {
                        context.push(RoutePaths.afterReflection);
                      },
                      backgroundColor: primaryColor,
                      textColor: Colors.white,
                    ),
                    16.spaceH,
                    Center(
                      child: TextButton(
                        onPressed: () {
                          final CalmPlanState planState = context
                              .read<CalmPlanCubit>()
                              .state;
                          final List<String> steps = planState.actions
                              .map(
                                (CalmPlanAction a) =>
                                    '${a.stepNumber}. ${a.title}: ${a.description}',
                              )
                              .toList();
                          final BehaviourForecastResult? forecast =
                              planState.forecast;
                          final String? window = forecast == null
                              ? null
                              : '${forecast.windowStart}–${forecast.windowEnd}';
                          context.push(
                            RoutePaths.brainyConversation,
                            extra: BrainyEntryContext.fromCalmPlan(
                              childName: planState.childName,
                              planSteps: steps,
                              windowLabel: window,
                            ),
                          );
                        },
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.askBrainyAction,
                              'Ask Brainy',
                            ).appText(
                              fontSize: 16,
                              color: greyColor,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                    100.spaceH,
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRightNowCard(BuildContext context, CalmPlanState state) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.rightNowBadge,
              'Right now',
            ),
            iconData: Icons.info,
            color: primaryColor,
            bgColor: orangeLightColor,
          ),
          24.spaceH,
          for (int i = 0; i < state.actions.length; i++) ...[
            _buildStepItem(
              state.actions[i].stepNumber,
              _localizedActionTitle(context, state.actions[i].title),
              _localizedActionDesc(
                context,
                state.actions[i].description,
                state.childName,
              ),
            ),
            if (i < state.actions.length - 1) 16.spaceH,
          ],
        ],
      ),
    );
  }

  String _localizedActionTitle(BuildContext context, String raw) {
    switch (raw) {
      case 'Lower stimulation now':
        return AppLocale.tr(context, LocaleKeys.calmActionLowerStimTitle, raw);
      case 'Offer a quiet, familiar activity':
        return AppLocale.tr(
          context,
          LocaleKeys.calmActionQuietActivityTitle,
          raw,
        );
      case 'Stay close and steady':
        return AppLocale.tr(context, LocaleKeys.calmActionStayCloseTitle, raw);
      default:
        return raw;
    }
  }

  String _localizedActionDesc(
    BuildContext context,
    String raw,
    String childName,
  ) {
    final String safeChild =
        childName.trim().isNotEmpty && childName != 'your child'
        ? childName.trim()
        : AppLocale.tr(context, LocaleKeys.yourChild, 'your child');
    switch (raw) {
      case 'Dim the room, turn off background noise, and pause high-energy play.':
        return AppLocale.tr(context, LocaleKeys.calmActionLowerStimDesc, raw);
      case 'Choose something familiar without demands.':
        return AppLocale.tr(
          context,
          LocaleKeys.calmActionQuietActivityDesc,
          raw,
          namedArgs: <String, String>{'childName': safeChild},
        );
      case 'Your calm physical presence is the clearest safety signal.':
        return AppLocale.tr(
          context,
          LocaleKeys.calmActionStayCloseDesc,
          raw,
          namedArgs: <String, String>{'childName': safeChild},
        );
      default:
        return raw;
    }
  }

  String _localizedAvoidTitle(BuildContext context, String raw) {
    if (raw == "Don't introduce a new demand right now") {
      return AppLocale.tr(context, LocaleKeys.calmActionNoDemandTitle, raw);
    }
    return raw;
  }

  String _localizedAvoidSubtitle(
    BuildContext context,
    String raw,
    String childName,
  ) {
    final String safeChild =
        childName.trim().isNotEmpty && childName != 'your child'
        ? childName.trim()
        : AppLocale.tr(context, LocaleKeys.yourChild, 'your child');
    if (raw ==
        'Requests, transitions, and boundary debates can wait until your child has settled.') {
      return AppLocale.tr(
        context,
        LocaleKeys.calmActionNoDemandDesc,
        raw,
        namedArgs: <String, String>{'childName': safeChild},
      );
    }
    return raw;
  }

  Widget _buildStepItem(String number, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28.w,
          height: 28.w,
          decoration: const BoxDecoration(
            color: indigoLight,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: number.appText(
            color: secondaryColor,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        12.spaceW,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title.appText(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                textAlign: TextAlign.start,
                color: greyColor9,
              ),
              4.spaceH,
              subtitle.appText(
                fontSize: 13,
                color: greyColor10,
                textAlign: TextAlign.start,
                height: 1.3,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvoidCard(BuildContext context, CalmPlanState state) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.oneThingToAvoidTitle,
              'One thing to avoid',
            ),
            iconData: Icons.cancel,
            color: primaryColor,
            bgColor: orangeLightColor,
          ),
          16.spaceH,
          _localizedAvoidTitle(context, state.avoidInstructionTitle).appText(
            fontSize: 24,
            fraunces: true,
            textAlign: TextAlign.start,
            height: 1.2,
          ),
          12.spaceH,
          _localizedAvoidSubtitle(
            context,
            state.avoidInstructionSubtitle,
            state.childName,
          ).appText(
            fontSize: 14,
            color: greyColor,
            height: 1.5,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }

  Widget _buildAudioCard(BuildContext context, CalmPlanState state) {
    final int minutes = state.audioPositionSeconds ~/ 60;
    final int seconds = state.audioPositionSeconds % 60;
    final String timeStr = '$minutes:${seconds.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: state.isAudioPlaying
            ? Border.all(
                color: secondaryColor.withValues(alpha: 0.5),
                width: 1.5.w,
              )
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16.r),
          onTap: () => context.read<CalmPlanCubit>().toggleAudio(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48.w,
                      height: 48.w,
                      decoration: const BoxDecoration(
                        color: secondaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        state.isAudioPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 28.sp,
                      ),
                    ),
                    16.spaceW,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppLocale.tr(
                            context,
                            LocaleKeys.calmAudioGuideTitle,
                            'Calm audio guide',
                          ).appText(fontSize: 16, fontWeight: FontWeight.w600),
                          4.spaceH,
                          (state.isAudioPlaying
                                  ? AppLocale.tr(
                                      context,
                                      LocaleKeys.playingTimeOf3Min,
                                      'Playing · $timeStr / 3:00',
                                      namedArgs: <String, String>{
                                        'time': timeStr,
                                      },
                                    )
                                  : AppLocale.tr(
                                      context,
                                      LocaleKeys.threeMinVoiceFollowSub,
                                      '3 min · a voice to follow along with',
                                    ))
                              .appText(
                                fontSize: 13,
                                color: state.isAudioPlaying
                                    ? secondaryColor
                                    : greyColor4,
                                fontWeight: state.isAudioPlaying
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (state.isAudioPlaying) ...[
                  12.spaceH,
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4.r),
                    child: LinearProgressIndicator(
                      value:
                          (state.audioPositionSeconds /
                                  (state.audioDurationSeconds > 0
                                      ? state.audioDurationSeconds
                                      : 180))
                              .clamp(0.0, 1.0),
                      backgroundColor: secondaryColor.withValues(alpha: 0.15),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        secondaryColor,
                      ),
                      minHeight: 4.h,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
