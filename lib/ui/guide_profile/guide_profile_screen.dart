import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';

import 'bloc/guide_profile_cubit.dart';
import 'bloc/guide_profile_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 46: Guide Profile.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class GuideProfileScreen extends StatefulWidget {
  final String? guideId;
  final String? supportArea;

  const GuideProfileScreen({super.key, this.guideId, this.supportArea});

  @override
  State<GuideProfileScreen> createState() => _GuideProfileScreenState();
}

class _GuideProfileScreenState extends State<GuideProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GuideProfileCubit>().init(
        guideId: widget.guideId,
        supportArea: widget.supportArea,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GuideProfileCubit, GuideProfileState>(
      listener: (BuildContext context, GuideProfileState state) {
        final ApiResultStatus status = state.fetchStatus;
        if (status is Loging) {
          EasyLoading.show();
        } else if (status is Data) {
          EasyLoading.dismiss();
        } else if (status is Error) {
          EasyLoading.dismiss();
          showSnackBar(
            message: status.error.toString().replaceAll('Exception: ', ''),
            type: SnackBarType.ERROR,
          );
        }
      },
      builder: (BuildContext context, GuideProfileState state) {
        final GuideProfileModel? guide = state.guide;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Container(
                  height: 400.h,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topCenter,
                      radius: 1.0,
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -150.w,
                bottom: 0,
                child: Container(
                  width: 400.w,
                  height: 400.h,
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
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          onTap: () => AppBackButton.popOrHome(context),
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
                    ),
                    Expanded(
                      child: guide == null
                          ? Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 24.w),
                                child:
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.guideNoLongerAvailablePeriod,
                                      "This guide is no longer available.",
                                    ).appText(
                                      fontSize: 16,
                                      color: greyColor,
                                      textAlign: TextAlign.center,
                                    ),
                              ),
                            )
                          : ListView(
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              children: [
                                16.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.guideProfileTitle,
                                  "Guide profile",
                                ).appText(
                                  fontSize: 32,
                                  color: greyColor9,
                                  fraunces: true,
                                  textAlign: TextAlign.center,
                                ),
                                32.spaceH,
                                Center(
                                  child: Container(
                                    width: 120.w,
                                    height: 120.w,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF4DD0E1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        Icons.person,
                                        size: 80.sp,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                16.spaceH,
                                guide.name.appText(
                                  fontSize: 24,
                                  color: greyColor9,
                                  fraunces: true,
                                  textAlign: TextAlign.center,
                                ),
                                if (guide.isVerified) ...[
                                  8.spaceH,
                                  Center(
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.w,
                                        vertical: 6.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8F5E9),
                                        borderRadius: BorderRadius.circular(
                                          20.r,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.check_circle,
                                            color: const Color(0xFF43A047),
                                            size: 16.sp,
                                          ),
                                          6.spaceW,
                                          AppLocale.tr(
                                            context,
                                            LocaleKeys.verifiedGuideBadge,
                                            "Verified guide",
                                          ).appText(
                                            fontSize: 12,
                                            color: const Color(0xFF43A047),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                24.spaceH,
                                Wrap(
                                  spacing: 8.w,
                                  runSpacing: 8.h,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    ...guide.languages.map(
                                      (String lang) => _buildTag(
                                        _localizedGuideTag(context, lang),
                                      ),
                                    ),
                                    ...guide.supportAreas.map(
                                      (String area) => _buildTag(
                                        _localizedGuideTag(context, area),
                                      ),
                                    ),
                                  ],
                                ),
                                32.spaceH,
                                _buildHowWorksCard(context, guide),
                                16.spaceH,
                                _buildEstimateCard(context, guide),
                                140.spaceH,
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              if (guide != null) _buildBottomActions(context, guide),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: greyColor.withValues(alpha: 0.2)),
      ),
      child: text.appText(fontSize: 14, color: greyColor9),
    );
  }

  Widget _buildHowWorksCard(BuildContext context, GuideProfileModel guide) {
    final String firstName = guide.name.split(' ').first;
    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.howGuideWorksTitle,
        "How $firstName works",
        namedArgs: <String, String>{'name': firstName},
      ),
      subtitle: guide.bio,
      chipColor: primaryColor,
      chipBgColor: orangeLightColor,
    );
  }

  Widget _buildEstimateCard(BuildContext context, GuideProfileModel guide) {
    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.estimateConfirmedAtBookingSub,
        "Estimate — confirmed at booking",
      ),
      title: AppLocale.tr(
        context,
        LocaleKeys.sessionsRunAboutMinutes,
        "Sessions run about ${guide.sessionDurationMinutes} minutes",
        namedArgs: <String, String>{
          'minutes': '${guide.sessionDurationMinutes}',
        },
      ),
      chipColor: const Color(0xFF9E9E9E),
      chipBgColor: const Color(0xFFF5F5F5),
    );
  }

  String _localizedGuideTag(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'english':
        return AppLocale.tr(context, LocaleKeys.languageEnglish, raw);
      case 'malayalam':
        return AppLocale.tr(context, LocaleKeys.languageMalayalam, raw);
      case 'hindi':
        return AppLocale.tr(context, LocaleKeys.languageHindi, raw);
      case 'tamil':
        return AppLocale.tr(context, LocaleKeys.languageTamil, raw);
      case 'sleep':
      case 'sleep & routine':
      case 'sleep guidance':
        return AppLocale.tr(context, LocaleKeys.sleepTitle, raw);
      case 'behaviour':
      case 'behavior':
        return AppLocale.tr(context, LocaleKeys.behaviourTitle, raw);
      case 'co-parenting':
        return AppLocale.tr(context, LocaleKeys.supportAreaCoParenting, raw);
      case 'parent wellbeing':
        return AppLocale.tr(context, LocaleKeys.parentWellbeingLabel, raw);
      case 'lactation':
        return AppLocale.tr(context, LocaleKeys.categoryLactation, raw);
      case 'parent coach':
        return AppLocale.tr(context, LocaleKeys.parentCoachLabel, raw);
      default:
        return raw;
    }
  }

  Widget _buildBottomActions(BuildContext context, GuideProfileModel guide) {
    final bool showSleepReset = guide.supportAreas.any(
      (String area) => area.toLowerCase().contains('sleep'),
    );

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(
            top: 12.h,
            bottom: 24.h,
            left: 20.w,
            right: 20.w,
          ),
          decoration: const BoxDecoration(color: Color(0xFFFEF2EA)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                title: AppLocale.tr(
                  context,
                  LocaleKeys.requestSessionBtn,
                  "Request a session",
                ),
                onTap: () {
                  context.push(RoutePaths.requestSession, extra: guide);
                },
              ),
              if (showSleepReset) ...[
                16.spaceH,
                BaseButton(
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.viewSleepResetProgrammeLink,
                        "View the Sleep Reset programme",
                      ).appText(
                        fontSize: 14,
                        color: greyColor,
                        fontWeight: FontWeight.w500,
                        textAlign: TextAlign.center,
                      ),
                  onTap: () {
                    context.push(RoutePaths.programmeDetail);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
