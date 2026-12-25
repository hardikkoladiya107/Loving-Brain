import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/core/journey_insights_engine.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';

import 'bloc/weekly_family_review_cubit.dart';
import 'bloc/weekly_family_review_state.dart';

class WeeklyFamilyReviewScreen extends StatefulWidget {
  const WeeklyFamilyReviewScreen({super.key});

  @override
  State<WeeklyFamilyReviewScreen> createState() =>
      _WeeklyFamilyReviewScreenState();
}

class _WeeklyFamilyReviewScreenState extends State<WeeklyFamilyReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeeklyFamilyReviewCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WeeklyFamilyReviewCubit, WeeklyFamilyReviewState>(
      listener: (BuildContext context, WeeklyFamilyReviewState state) {
        final ApiResultStatus fetchStatus = state.fetchStatus;
        if (fetchStatus is Loging) {
          EasyLoading.show();
        } else if (fetchStatus is Data) {
          EasyLoading.dismiss();
        } else if (fetchStatus is Error) {
          EasyLoading.dismiss();
          showSnackBar(
            message: fetchStatus.error.toString().replaceAll('Exception: ', ''),
            type: SnackBarType.ERROR,
          );
        }

        final ApiResultStatus saveStatus = state.saveStatus;
        if (saveStatus is Loging) {
          EasyLoading.show();
        } else if (saveStatus is Data) {
          EasyLoading.dismiss();
          showSnackBar(
            message: LocaleKeys.journeyExperimentStarted.tr(),
            type: SnackBarType.SUCCESS,
          );
          context.push(RoutePaths.tryingThisWeek);
        } else if (saveStatus is Error) {
          EasyLoading.dismiss();
          showSnackBar(
            message: saveStatus.error.toString().replaceAll('Exception: ', ''),
            type: SnackBarType.ERROR,
          );
        }
      },
      builder: (BuildContext context, WeeklyFamilyReviewState state) {
        final String dateLabel =
            state.insights?.dateRangeLabel ??
            AppLocale.tr(context, LocaleKeys.thisWeekLabel, 'This week');

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150,
                top: -150,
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
                            padding: const EdgeInsets.all(8),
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
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.thisWeekLabel,
                            'This week',
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          dateLabel.appText(
                            fontSize: 14,
                            color: greyColor9,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          _buildPositiveChangeCard(state),
                          16.spaceH,
                          _buildContinuingDifficultyCard(state),
                          16.spaceH,
                          _buildUsefulPatternCard(state),
                          160.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context, state),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPositiveChangeCard(WeeklyFamilyReviewState state) {
    final String title =
        state.insights?.positiveTitle ??
        LocaleKeys.journeyPatternsInProgressTitle.tr();
    final String detail =
        state.insights?.positiveDetail ??
        LocaleKeys.journeyPatternsInProgressSubtitle.tr();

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
              LocaleKeys.onePositiveChangeChip,
              'One positive change',
            ),
            iconData: Icons.stars,
            color: yellowColor1,
            bgColor: lightYellowColor,
          ),
          16.spaceH,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 4,
                child: Image.asset(
                  Assets.v2.images.imgJourneyOnePositiveChange.path,
                  fit: BoxFit.contain,
                ),
              ),
              16.spaceW,
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title.appText(
                      fontSize: 20,
                      color: greyColor9,
                      fraunces: true,
                      textAlign: TextAlign.start,
                      height: 1.2,
                    ),
                    8.spaceH,
                    detail.appText(
                      fontSize: 12,
                      color: greyColor,
                      textAlign: TextAlign.start,
                      height: 1.4,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContinuingDifficultyCard(WeeklyFamilyReviewState state) {
    final String title =
        state.insights?.difficultyTitle ??
        LocaleKeys.journeyPatternsInProgressTitle.tr();
    final String detail =
        state.insights?.difficultyDetail ??
        LocaleKeys.journeyPatternsInProgressSubtitle.tr();

    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.oneContinuingDifficultyChip,
        'One continuing difficulty',
      ),
      chipIcon: Icons.info,
      chipColor: primaryColor,
      chipBgColor: orangeLightColor,
      title: title,
      titleFontSize: 20.sp,
      subtitle: detail,
    );
  }

  Widget _buildUsefulPatternCard(WeeklyFamilyReviewState state) {
    final String title =
        state.insights?.patternTitle ??
        LocaleKeys.journeyPatternsInProgressTitle.tr();
    final String detail =
        state.insights?.patternDetail ??
        LocaleKeys.journeyPatternsInProgressSubtitle.tr();

    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.oneUsefulPatternChip,
        'One useful pattern',
      ),
      chipIcon: Icons.info,
      chipColor: primaryColor,
      chipBgColor: orangeLightColor,
      title: title,
      titleFontSize: 20.sp,
      subtitle: detail,
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    WeeklyFamilyReviewState state,
  ) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(
            top: 20.h,
            bottom: 24.h,
            left: 20.w,
            right: 20.w,
          ),
          decoration: const BoxDecoration(color: Color(0xFFFEF2EA)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.insights?.isLearning != true) ...[
                AppButton(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.tryTheRecommendationBtn,
                    'Try the recommendation',
                  ),
                  onTap: () {
                    final WeeklyFamilyReviewCubit cubit = context
                        .read<WeeklyFamilyReviewCubit>();
                    if (cubit.state.activeExperiment != null &&
                        cubit.state.activeExperiment!.status == 'active') {
                      context.push(RoutePaths.tryingThisWeek);
                      return;
                    }
                    cubit.startRecommendedExperiment();
                  },
                ),
                16.spaceH,
              ],
              BaseButton(
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.askBrainyAboutThisWeekBtn,
                      'Ask Brainy about this week',
                    ).appText(
                      fontSize: 14,
                      color: greyColor,
                      fontWeight: FontWeight.w500,
                      textAlign: TextAlign.center,
                    ),
                onTap: () {
                  final WeeklyFamilyReviewCubit cubit = context
                      .read<WeeklyFamilyReviewCubit>();
                  final String prompt = cubit.buildBrainyPrompt();
                  final WeeklyInsightsResult? insights = cubit.state.insights;
                  final String? attached = insights == null
                      ? null
                      : AppLocale.tr(
                          context,
                          LocaleKeys.weeklyReviewSummaryShareText,
                          'Weekly review summary\n'
                          '- Positive: ${insights.positiveTitle}\n'
                          '- Difficulty: ${insights.difficultyTitle}\n'
                          '- Recommended: ${insights.recommendedChange}',
                          namedArgs: <String, String>{
                            'positive': insights.positiveTitle,
                            'difficulty': insights.difficultyTitle,
                            'recommended': insights.recommendedChange,
                          },
                        );
                  context.push(
                    RoutePaths.brainyConversation,
                    extra: BrainyEntryContext.fromWeeklyReview(
                      prompt: prompt,
                      attachedSummary: attached,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
