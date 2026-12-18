import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/journey/sheets/milestone_observation_sheet.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

import 'bloc/journey_cubit.dart';
import 'bloc/journey_state.dart';

/// Journey Home Screen matching Mockup 11 ("Journey and Little Milestones").
/// Replaces the standalone Family Timeline with age-attuned Little Milestones,
/// links Sleep & behaviour patterns, Saved guidance, Family hub, and displays
/// enrolled program progress and Clinic Care Pass when active.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<JourneyCubit>().init();
    });
  }

  String _childDisplayName(JourneyState state) {
    final String? stateName = state.child?.childName?.trim();
    if (stateName != null && stateName.isNotEmpty) {
      return stateName;
    }
    final String? prefName = preferences.getChildModel()?.childName?.trim();
    if (prefName != null && prefName.isNotEmpty) {
      return prefName;
    }
    return 'Child';
  }

  String _milestoneStatusText(
    BuildContext context,
    MilestoneObservationStatus status,
  ) {
    switch (status) {
      case MilestoneObservationStatus.noticed:
        return AppLocale.tr(context, LocaleKeys.noticedBadge, 'Noticed');
      case MilestoneObservationStatus.notYet:
        return AppLocale.tr(context, LocaleKeys.notYetOption, 'Not yet');
      case MilestoneObservationStatus.notSure:
        return AppLocale.tr(
          context,
          LocaleKeys.imNotSureOption,
          'I’m not sure',
        );
      case MilestoneObservationStatus.notAnswered:
        return AppLocale.tr(
          context,
          LocaleKeys.notAnsweredBadge,
          'Not answered',
        );
    }
  }

  void _openPatternsChooser(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.sleepAndBehaviourPatternsTitle,
                  'Sleep & behaviour patterns',
                ).appText(
                  fontSize: 21,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                14.spaceH,
                _NavListCard(
                  icon: Icons.nightlight_round,
                  iconBg: const Color(0xFFF3F1FC),
                  iconColor: secondaryColor,
                  title: 'Sleep this week',
                  subtitle: 'Recorded bedtimes and gentle weekly insights',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push(RoutePaths.sleepPattern);
                  },
                ),
                10.spaceH,
                _NavListCard(
                  icon: Icons.auto_graph_rounded,
                  iconBg: const Color(0xFFFFEFE9),
                  iconColor: const Color(0xFFD96443),
                  title: 'Behaviour patterns',
                  subtitle: 'Patterns from your recorded difficult moments',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push(RoutePaths.behaviourPattern);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JourneyCubit, JourneyState>(
      listener: (BuildContext context, JourneyState state) {
        final ApiResultStatus<dynamic> status = state.fetchStatus;
        if (status is Error<dynamic> && state.weeklyInsights == null) {
          showSnackBar(
            message: status.error.toString().replaceAll('Exception: ', ''),
            type: SnackBarType.ERROR,
          );
        }
      },
      builder: (BuildContext context, JourneyState state) {
        final JourneyCubit cubit = context.read<JourneyCubit>();
        final String childName = _childDisplayName(state);
        final PilotFeatureFlags flags = PilotFeatureFlags.instance;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: <Widget>[
              Positioned(
                left: -140.w,
                top: -140.h,
                child: IgnorePointer(
                  child: Container(
                    width: 360.w,
                    height: 360.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: <Color>[
                          const Color(0xFFFFD4C8).withValues(alpha: 0.65),
                          const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: SafeArea(
                  bottom: false,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            GestureDetector(
                              onTap: () async {
                                await showChildSwitcherSheet(context);
                                if (context.mounted) {
                                  await cubit.refresh();
                                }
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 7.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24.r),
                                  border: Border.all(
                                    color: const Color(0xFFF0E9E2),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    CircleAvatar(
                                      radius: 12.r,
                                      backgroundColor: const Color(0xFFF6C65B),
                                      child: Icon(
                                        Icons.person,
                                        size: 14.sp,
                                        color: Colors.white,
                                      ),
                                    ),
                                    8.spaceW,
                                    childName.appText(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                    ),
                                    4.spaceW,
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16.sp,
                                      color: greyColor6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(22.r),
                              onTap: () =>
                                  context.push(RoutePaths.parentProfile),
                              child: Container(
                                width: 38.w,
                                height: 38.w,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE06547),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.sentiment_satisfied_alt_rounded,
                                  color: Colors.white,
                                  size: 20.sp,
                                ),
                              ),
                            ),
                          ],
                        ),
                        14.spaceH,
                        'Journey'.appText(
                          fontSize: 30,
                          color: darkBlue,
                          fraunces: true,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        'How things have been changing for your family.'
                            .appText(
                              fontSize: 14,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                        16.spaceH,
                        _buildWeeklyReviewCard(context, state),
                        16.spaceH,
                        _buildLittleMilestonesCard(
                          context,
                          cubit,
                          state,
                          childName,
                        ),
                        14.spaceH,
                        _NavListCard(
                          icon: Icons.bedtime_outlined,
                          iconBg: const Color(0xFFF3F1FC),
                          iconColor: secondaryColor,
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.sleepAndBehaviourPatternsTitle,
                            'Sleep & behaviour patterns',
                          ),
                          subtitle: 'See weekly sleep windows & calm moments',
                          onTap: () => _openPatternsChooser(context),
                        ),
                        12.spaceH,
                        _buildSavedGuidanceCard(context, state),
                        12.spaceH,
                        _NavListCard(
                          icon: Icons.group_outlined,
                          iconBg: const Color(0xFFFFF4DC),
                          iconColor: const Color(0xFFB87000),
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.familyTitle,
                            'Family',
                          ),
                          subtitle:
                              'Shared updates, family notes & permissions',
                          onTap: () async {
                            await context.push(RoutePaths.family);
                            if (context.mounted) {
                              cubit.refresh();
                            }
                          },
                        ),
                        12.spaceH,
                        _buildConsistencyCard(context, state),
                        if (state.isRestTogetherEnrolled ||
                            flags.enableProgramsTab) ...<Widget>[
                          12.spaceH,
                          _buildRestTogetherCard(context, state),
                        ],
                        if (state.isSleepJourneyEnrolled) ...<Widget>[
                          12.spaceH,
                          _buildSleepJourneyCard(context, state),
                        ],
                        if (state.isCarePassActive) ...<Widget>[
                          12.spaceH,
                          _buildCareTimelineCard(context),
                        ],
                        if (flags.enableOneOnOneExperts) ...<Widget>[
                          12.spaceH,
                          _NavListCard(
                            icon: Icons.support_agent_rounded,
                            iconBg: const Color(0xFFFFF0E5),
                            iconColor: primaryColor,
                            title: 'My Experts (1-on-1)',
                            subtitle: 'Lactation · Sleep & Routine · Coach',
                            onTap: () async {
                              await context.push(RoutePaths.myExperts);
                              if (context.mounted) {
                                cubit.refresh();
                              }
                            },
                          ),
                        ],
                        if (state.postSessionPlan != null) ...<Widget>[
                          12.spaceH,
                          _NavListCard(
                            icon: Icons.assignment_turned_in_rounded,
                            iconBg: const Color(0xFFF1EEFF),
                            iconColor: secondaryColor,
                            title: 'Specialist Follow-Through Plan',
                            subtitle:
                                state.postSessionPlan?.summary ??
                                'View agreed non-medical plan',
                            onTap: () async {
                              await context.push(RoutePaths.postSessionPlan);
                              if (context.mounted) {
                                cubit.refresh();
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeeklyReviewCard(BuildContext context, JourneyState state) {
    final bool insightsReady = state.weeklyInsights != null;
    String chipTitle = 'Weekly review';
    String titleText = insightsReady
        ? 'This week’s review is ready'
        : 'Building this week’s review';
    String subtitleText = insightsReady
        ? 'See what changed and one small thing to try.'
        : 'Add a few daily updates to see how your week is shifting.';
    String buttonText = 'Open review';
    String imagePath = Assets.v2.images.imgJournyWeeklyReview.path;
    String targetRoute = RoutePaths.weeklyReview;

    if (state.mode == JourneyMode.learning) {
      chipTitle = 'Weekly review';
      titleText = 'This week’s review is ready';
      subtitleText = 'See what changed and one small thing to try.';
      buttonText = 'Open review';
      targetRoute = RoutePaths.weeklyReview;
    } else if (state.mode == JourneyMode.harder) {
      chipTitle = 'Disrupted week';
      titleText = 'This week took more out of you';
      subtitleText =
          state.weeklyInsights?.harderExplanation ??
          'Routines can wobble during illness or travel.';
      imagePath = Assets.v2.images.imgJourneyThisWeek.path;
      targetRoute = RoutePaths.harderWeek;
    } else if (state.mode == JourneyMode.trying) {
      chipTitle = 'Active focus';
      titleText = 'Trying one small change';
      final String experimentTitle =
          state.activeExperiment?.changeTitle.trim() ?? '';
      subtitleText = experimentTitle.isNotEmpty
          ? experimentTitle
          : 'Noticing how your evening focus feels this week.';
      buttonText = 'View progress';
      imagePath = Assets.v2.images.imgSprout.path;
      targetRoute = RoutePaths.tryingThisWeek;
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFFF4CA), Color(0xFFFFE58A)],
        ),
        borderRadius: BorderRadius.circular(26.r),
        border: Border.all(color: const Color(0xFFF3DE96)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: chipTitle.appText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7D5A00),
                  ),
                ),
                10.spaceH,
                titleText.appText(
                  fontSize: 20,
                  color: darkBlue,
                  fraunces: true,
                  textAlign: TextAlign.start,
                  height: 1.15,
                ),
                6.spaceH,
                subtitleText.appText(
                  fontSize: 13,
                  color: const Color(0xFF5D4C1D),
                  textAlign: TextAlign.start,
                  height: 1.35,
                ),
                14.spaceH,
                AppButton(
                  padding: EdgeInsets.zero,
                  height: 44.h,
                  backgroundColor: const Color(0xFFE06547),
                  borderColor: const Color(0xFFE06547),
                  title: buttonText,
                  onTap: () async {
                    await context.push(targetRoute);
                    if (context.mounted) {
                      context.read<JourneyCubit>().refresh();
                    }
                  },
                ),
              ],
            ),
          ),
          10.spaceW,
          Container(
            width: 96.w,
            height: 108.h,
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.contain,
                image: AssetImage(imagePath),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLittleMilestonesCard(
    BuildContext context,
    JourneyCubit cubit,
    JourneyState state,
    String childName,
  ) {
    final int? ageMonths = state.childAgeMonths;
    final String ageTitle = ageMonths != null
        ? (ageMonths == 1 ? '1 month old' : '$ageMonths months old')
        : 'Growing step by step';
    final List<MilestoneDefinition> topTwo = state.milestonePrompts
        .take(2)
        .toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEFE9),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.littleMilestonesTitle,
                            'Little Milestones',
                          ).appText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFC75B39),
                          ),
                    ),
                    10.spaceH,
                    ageTitle.appText(
                      fontSize: 21,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    4.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.littleMilestonesSubtitle,
                      'Discover little moments as your child grows.',
                    ).appText(
                      fontSize: 13,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                      height: 1.35,
                    ),
                  ],
                ),
              ),
              8.spaceW,
              Container(
                width: 82.w,
                height: 92.h,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    fit: BoxFit.contain,
                    image: AssetImage(Assets.v2.images.imgSprout.path),
                  ),
                ),
              ),
            ],
          ),
          14.spaceH,
          if (topTwo.isEmpty)
            'Tap below to explore age-based developmental prompts.'.appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            )
          else
            ...topTwo.map((MilestoneDefinition prompt) {
              final MilestoneObservationStatus status =
                  state.milestoneObservations[prompt.key]?.status ??
                  MilestoneObservationStatus.notAnswered;
              final bool noticed = status == MilestoneObservationStatus.noticed;

              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16.r),
                  onTap: () async {
                    final MilestoneObservationStatus? picked =
                        await showMilestoneObservationSheet(
                          context,
                          prompt: prompt,
                          childName: childName,
                          ageMonths: ageMonths,
                          initialStatus: status,
                        );
                    if (picked != null && context.mounted) {
                      await cubit.recordMilestoneObservation(
                        milestoneKey: prompt.key,
                        status: picked,
                      );
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 11.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF8F6),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 22.w,
                          height: 22.w,
                          decoration: BoxDecoration(
                            color: noticed
                                ? secondaryColor
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: noticed ? secondaryColor : greyColor4,
                            ),
                          ),
                          child: noticed
                              ? Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 13.sp,
                                )
                              : null,
                        ),
                        10.spaceW,
                        Expanded(
                          child: prompt.title.appText(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                        ),
                        8.spaceW,
                        _milestoneStatusText(context, status).appText(
                          fontSize: 12,
                          color: noticed ? secondaryColor : greyColor6,
                          fontWeight: FontWeight.w600,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          6.spaceH,
          InkWell(
            onTap: () async {
              await context.push(RoutePaths.littleMilestones);
              if (context.mounted) {
                cubit.refresh();
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.exploreMilestonesLink,
                        'Explore milestones',
                      ).appText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFC75B39),
                        textAlign: TextAlign.start,
                      ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: const Color(0xFFC75B39),
                  size: 18.sp,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedGuidanceCard(BuildContext context, JourneyState state) {
    final String countLabel = state.savedGuidanceCount == 1
        ? '1 saved answer'
        : '${state.savedGuidanceCount} saved answers';
    return _NavListCard(
      icon: Icons.bookmark_border_rounded,
      iconBg: const Color(0xFFF3F1FC),
      iconColor: secondaryColor,
      title: 'Saved guidance',
      subtitle: countLabel,
      onTap: () async {
        await context.push(RoutePaths.brainySaved);
        if (context.mounted) {
          context.read<JourneyCubit>().refresh();
        }
      },
    );
  }

  Widget _buildConsistencyCard(BuildContext context, JourneyState state) {
    final int days = state.weeklyInsights?.daysCheckedIn ?? 0;
    return _NavListCard(
      icon: Icons.favorite_border_rounded,
      iconBg: const Color(0xFFFFF0E5),
      iconColor: primaryColor,
      title: 'Consistency recognition',
      subtitle: days > 0
          ? "Checked in $days ${days == 1 ? 'day' : 'days'} this week"
          : 'Showing up for your family',
      onTap: () {
        context.push('${RoutePaths.consistencyRecognition}?days=$days');
      },
    );
  }

  Widget _buildRestTogetherCard(BuildContext context, JourneyState state) {
    final String subtitle = state.isRestTogetherEnrolled
        ? 'Day ${state.restTogetherDay} of 21 · Active cohort'
        : '21-day mentor-led sleep program';
    return _NavListCard(
      icon: Icons.nights_stay_outlined,
      iconBg: const Color(0xFFF1EEFF),
      iconColor: secondaryColor,
      title: AppLocale.tr(
        context,
        LocaleKeys.restTogetherTitle,
        'Rest Together',
      ),
      subtitle: subtitle,
      onTap: () async {
        await context.push(RoutePaths.restTogether);
        if (context.mounted) {
          context.read<JourneyCubit>().refresh();
        }
      },
    );
  }

  Widget _buildSleepJourneyCard(BuildContext context, JourneyState state) {
    return _NavListCard(
      icon: Icons.self_improvement_rounded,
      iconBg: const Color(0xFFF1EEFF),
      iconColor: secondaryColor,
      title: '6-Week Sleep Journey',
      subtitle:
          'Week ${state.sleepJourneyWeek} of ${state.sleepJourneyTotalWeeks}',
      onTap: () async {
        await context.push(RoutePaths.enrolledJourney);
        if (context.mounted) {
          context.read<JourneyCubit>().refresh();
        }
      },
    );
  }

  Widget _buildCareTimelineCard(BuildContext context) {
    return _NavListCard(
      icon: Icons.vaccines_outlined,
      iconBg: const Color(0xFFEAF7EF),
      iconColor: greenColor,
      title: 'Clinic Care Pass & Visits',
      subtitle: 'Next visit reminder, summary & past visits',
      onTap: () async {
        await context.push(RoutePaths.clinicCarePass);
        if (context.mounted) {
          context.read<JourneyCubit>().refresh();
        }
      },
    );
  }
}

class _NavListCard extends StatelessWidget {
  const _NavListCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: const Color(0xFFF0E9E2)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(icon, color: iconColor, size: 20.sp),
            ),
            12.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  title.appText(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  2.spaceH,
                  subtitle.appText(
                    fontSize: 12.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: greyColor6, size: 20.sp),
          ],
        ),
      ),
    );
  }
}
