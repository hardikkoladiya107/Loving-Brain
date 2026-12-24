import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/mentorship_unavailable/mentorship_unavailable_screen.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';

import 'bloc/mentorship_landing_cubit.dart';
import 'bloc/mentorship_landing_state.dart';

/// Screen 43: Guided Mentorship Landing.
/// Conforms to AGENTS.md §5 (StatefulWidget + BlocConsumer wrapping Scaffold).
class MentorshipLandingScreen extends StatefulWidget {
  const MentorshipLandingScreen({super.key});

  @override
  State<MentorshipLandingScreen> createState() =>
      _MentorshipLandingScreenState();
}

class _MentorshipLandingScreenState extends State<MentorshipLandingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MentorshipLandingCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MentorshipLandingCubit, MentorshipLandingState>(
      listener: (BuildContext context, MentorshipLandingState state) {},
      builder: (BuildContext context, MentorshipLandingState state) {
        if (!state.isAvailable) {
          return _buildUnavailableScaffold(context);
        }
        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.r,
                top: -150.r,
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
                right: -150.r,
                bottom: 0,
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
              SafeArea(
                bottom: false,
                child: ListView(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  children: [
                    16.spaceH,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: Colors.transparent,
                        child: Ink(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24.r),
                            onTap: () {
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              }
                            },
                            child: Padding(
                              padding: EdgeInsets.all(8.r),
                              child: Icon(
                                Icons.arrow_back,
                                color: darkBlue,
                                size: 24.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    24.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.guidedMentorshipTitle,
                      "Guided mentorship",
                    ).appText(
                      fontSize: 28,
                      color: greyColor9,
                      fraunces: true,
                      textAlign: TextAlign.start,
                    ),
                    8.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.talkToExpertMentorsDesc,
                      "Talk to our expert mentors who are deeply trained on Loving Brain methodologies and child psychology.",
                    ).appText(
                      fontSize: 16,
                      color: greyColor9,
                      textAlign: TextAlign.start,
                      height: 1.4,
                    ),
                    24.spaceH,
                    _buildMainMentorshipCard(context),
                    14.spaceH,
                    GestureDetector(
                      onTap: () => context.push(RoutePaths.myExperts),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 14.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: const Color(0xFFF0E9E2)),
                        ),
                        child: Row(
                          children: <Widget>[
                            InfoChip(
                              chipTitle: AppLocale.tr(
                                context,
                                LocaleKeys.myExpertsUpper,
                                'MY EXPERTS',
                              ),
                            ),
                            10.spaceW,
                            Expanded(
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.oneOnOneLactationSleepCoachSub,
                                    '1-on-1 Lactation, Sleep & Parent Coach',
                                  ).appText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: greyColor,
                              size: 20.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                    24.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.moreGuidanceOptionsUpper,
                      "MORE GUIDANCE OPTIONS",
                    ).appText(
                      fontSize: 12,
                      color: secondaryColor,
                      fontWeight: FontWeight.w700,
                      textAlign: TextAlign.start,
                    ),
                    16.spaceH,
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildGridCard(
                              onTap: () {
                                context.push(RoutePaths.programmeDetail);
                              },
                              iconPath: Assets
                                  .v2
                                  .images
                                  .imgGuidedMentorshipSleepReset
                                  .path,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.sleepResetTitle,
                                "Sleep Reset",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.sleepResetSubtitle,
                                "For returning back to better sleep",
                              ),
                              isSelected: false,
                            ),
                          ),
                          16.spaceW,
                          Expanded(
                            child: _buildGridCard(
                              onTap: () {
                                context.push(
                                  RoutePaths.chooseSupportArea,
                                  extra: 'Behaviour',
                                );
                              },
                              iconPath: Assets
                                  .v2
                                  .images
                                  .imgGuidedMentorshipTantrumUnderstanding
                                  .path,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.tantrumUnderstandingTitle,
                                "Tantrum Understanding",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.tantrumUnderstandingSubtitle,
                                "For big feelings that keep repeating",
                              ),
                              isSelected: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                    16.spaceH,
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildGridCard(
                              onTap: () {
                                context.push(
                                  RoutePaths.chooseSupportArea,
                                  extra: 'Parent Wellbeing',
                                );
                              },
                              iconPath: Assets
                                  .v2
                                  .images
                                  .imgGuidedMentorshipParentCalm
                                  .path,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.parentCalmAndConfidenceTitle,
                                "Parent Calm & Confidence",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.parentCalmConfidenceSubtitle,
                                "Support for you, not just your child",
                              ),
                              isSelected: false,
                            ),
                          ),
                          16.spaceW,
                          Expanded(
                            child: _buildGridCard(
                              onTap: () {
                                context.push(
                                  RoutePaths.chooseSupportArea,
                                  extra: 'Co-parenting',
                                );
                              },
                              iconPath: Assets
                                  .v2
                                  .images
                                  .imgGuidedMentorshipParentingSupport
                                  .path,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.coparentingSupportTitle,
                                "Co-parenting Support",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.coparentingSupportSubtitle,
                                "Getting on the same page together",
                              ),
                              isSelected: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                    120.spaceH,
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMainMentorshipCard(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push(RoutePaths.chooseSupportArea);
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InfoChip(
                    chipTitle: AppLocale.tr(
                      context,
                      LocaleKeys.popularBadge,
                      "Popular",
                    ),
                    iconData: Icons.star,
                    color: const Color(0xFFF5A623),
                    bgColor: const Color(0xFFFFF7EB),
                  ),
                  12.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.parentingSupportTroubleshootingTitle,
                    "Parenting Support & Troubleshooting",
                  ).appText(
                    fontSize: 22,
                    color: darkBlue,
                    fraunces: true,
                    textAlign: TextAlign.start,
                    height: 1.2,
                  ),
                  8.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.parentingSupportTroubleshootingDesc,
                    "A single session or short series to tackle a specific challenge like nap transitions, ongoing tantrums, or adjusting to childcare.",
                  ).appText(
                    fontSize: 14,
                    color: greyColor,
                    textAlign: TextAlign.start,
                    height: 1.4,
                  ),
                ],
              ),
            ),
            16.spaceW,
            Image.asset(
              Assets.v2.images.imgGuidedMentorshipHumanSupport.path,
              width: 90.w,
              height: 90.w,
              fit: BoxFit.contain,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridCard({
    VoidCallback? onTap,
    required String iconPath,
    required String title,
    required String subtitle,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF1EEFF) : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isSelected ? secondaryColor : Colors.transparent,
            width: 1.5.w,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48.w,
              height: 48.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Center(
                child: Image.asset(
                  iconPath,
                  width: 24.w,
                  height: 24.w,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            16.spaceH,
            title.appText(
              fontSize: 15,
              color: greyColor9,
              fontWeight: FontWeight.w600,
              textAlign: TextAlign.start,
              maxLines: 2,
            ),
            8.spaceH,
            subtitle.appText(
              fontSize: 12,
              color: greyColor,
              textAlign: TextAlign.start,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnavailableScaffold(BuildContext context) {
    return Stack(
      children: [
        const MentorshipUnavailableScreen(),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () {
                context.read<MentorshipLandingCubit>().toggleAvailability();
              },
              child: Container(
                padding: EdgeInsets.all(8.r),
                color: Colors.transparent,
                child: AppLocale.tr(
                  context,
                  LocaleKeys.tapHereToToggleAvailable,
                  "Tap here to toggle available",
                ).appText(color: Colors.grey, fontSize: 10),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
