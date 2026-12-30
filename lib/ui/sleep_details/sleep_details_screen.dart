import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/today_screen/sheets/add_sleep_update_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/sleep_header.dart';

import 'bloc/sleep_details_cubit.dart';
import 'bloc/sleep_details_state.dart';

/// Screen 24 — Sleep Details screen.
class SleepDetailsScreen extends StatefulWidget {
  const SleepDetailsScreen({super.key});

  @override
  State<SleepDetailsScreen> createState() => _SleepDetailsScreenState();
}

class _SleepDetailsScreenState extends State<SleepDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SleepDetailsCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SleepDetailsCubit, SleepDetailsState>(
      listener: (BuildContext context, SleepDetailsState state) {},
      builder: (BuildContext context, SleepDetailsState state) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
          ),
          child: Scaffold(
            extendBodyBehindAppBar: true,
            backgroundColor: const Color(0xFFFEF8F4),
            body: ListView(
              padding: EdgeInsets.zero,
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SleepHeader(
                  showBackButton: true,
                  titleWidget:
                      AppLocale.tr(
                        context,
                        LocaleKeys.sleepDetailsTitle,
                        'Sleep details',
                      ).appText(
                        fontSize: 24,
                        color: Colors.white,
                        fraunces: true,
                        textAlign: TextAlign.start,
                      ),
                  chipText: AppLocale.tr(
                    context,
                    LocaleKeys.tonightTitle,
                    'Tonight',
                  ),
                  timeText: "${state.windowStart} - ${state.windowEnd}",
                  estimateText: AppLocale.tr(
                    context,
                    LocaleKeys.bedtimeEstimateLabel,
                    'Bedtime estimate ${state.bedtimeEstimate}',
                    namedArgs: <String, String>{'time': state.bedtimeEstimate},
                  ),
                  cloudImagePath: Assets.v2.images.imgNoriSleepDetails.path,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      16.spaceH,
                      _buildConfidenceRow(context, state),
                      24.spaceH,
                      _buildInfoCardsRow(context, state),
                      24.spaceH,
                      _buildLastSleepInfoCard(context, state),
                      32.spaceH,
                      AppButton(
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.updateSleepBtn,
                          'Update sleep',
                        ),
                        onTap: () async {
                          await showAddSleepUpdateSheet(context);
                          if (context.mounted) {
                            context.read<SleepDetailsCubit>().init();
                          }
                        },
                        backgroundColor: Colors.white,
                        textColor: Colors.black,
                      ),
                      12.spaceH,
                      AppButton(
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.viewTonightsPlanBtn,
                          "View tonight's plan",
                        ),
                        onTap: () {
                          context.push(RoutePaths.tonightsPlan);
                        },
                        backgroundColor: primaryColor,
                        textColor: Colors.white,
                      ),
                      SafeArea(top: false, child: 40.spaceH),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildConfidenceRow(BuildContext context, SleepDetailsState state) {
    return Row(
      children: [
        for (int i = 0; i < 3; i++) ...[
          Icon(
            Icons.circle,
            color: i < state.confidenceDots
                ? secondaryColor
                : secondaryColor.withValues(alpha: 0.2),
            size: 8.sp,
          ),
          if (i < 2) 4.spaceW,
        ],
        8.spaceW,
        Expanded(
          child:
              AppLocale.tr(
                context,
                LocaleKeys.confidenceLevelSuffix,
                '${state.confidenceLabel} confidence',
                namedArgs: <String, String>{
                  'level': AppLocale.localizeSleepConfidence(
                    context,
                    state.confidenceLabel,
                  ),
                },
              ).appText(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                textAlign: TextAlign.start,
              ),
        ),
      ],
    );
  }

  Widget _buildInfoCardsRow(BuildContext context, SleepDetailsState state) {
    return Row(
      children: [
        Expanded(
          child: _buildSmallInfoCard(
            AppLocale.tr(context, LocaleKeys.wokeUpperLabel, 'WOKE'),
            state.wakeUpTime,
            state.hasRealLogs
                ? AppLocale.tr(
                    context,
                    LocaleKeys.loggedWakeLabel,
                    'Logged wake',
                  )
                : AppLocale.tr(context, LocaleKeys.expectedLabel, 'Expected'),
            false,
          ),
        ),
        8.spaceW,
        Expanded(
          child: _buildSmallInfoCard(
            AppLocale.tr(context, LocaleKeys.bedtimeUpperLabel, 'BEDTIME'),
            state.wentToBed,
            state.hasRealLogs
                ? AppLocale.tr(
                    context,
                    LocaleKeys.lastLoggedLabel,
                    'Last logged',
                  )
                : AppLocale.tr(context, LocaleKeys.targetLabel, 'Target'),
            true,
          ),
        ),
        8.spaceW,
        Expanded(
          child: _buildSmallInfoCard(
            AppLocale.tr(context, LocaleKeys.qualityUpperLabel, 'QUALITY'),
            state.sleepQuality,
            state.hasRealLogs
                ? AppLocale.tr(
                    context,
                    LocaleKeys.restRatingLabel,
                    'Rest rating',
                  )
                : AppLocale.tr(context, LocaleKeys.baselineLabel, 'Baseline'),
            false,
          ),
        ),
      ],
    );
  }

  Widget _buildSmallInfoCard(
    String title,
    String time,
    String subtitle,
    bool isHighlighted,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 10.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: isHighlighted
            ? Border.all(color: secondaryColor, width: 1.w)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title.appText(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: greyColor4,
            letterSpacing: 1.0,
          ),
          8.spaceH,
          time.appText(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
          4.spaceH,
          subtitle.appText(fontSize: 11, color: greyColor4),
        ],
      ),
    );
  }

  Widget _buildLastSleepInfoCard(
    BuildContext context,
    SleepDetailsState state,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: const Color(0xFF6A5AE0),
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppLocale.tr(
            context,
            LocaleKeys.lastSleepInfoTitle,
            'Last sleep information',
          ).appText(fontSize: 20, color: Colors.white, fraunces: true),
          if (!state.hasRealLogs) ...<Widget>[
            10.spaceH,
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.noSleepRecordedYet,
                    'No sleep recorded yet',
                  ).appText(
                    fontSize: 12.5,
                    color: Colors.white,
                    textAlign: TextAlign.start,
                  ),
            ),
          ],
          24.spaceH,
          Row(
            children: [
              Expanded(
                child: _buildSleepInfoItem(
                  Assets.v2.icons.icTimeInSleep.path,
                  AppLocale.localizeDurationText(state.timeInSleep),
                  AppLocale.tr(
                    context,
                    LocaleKeys.timeInSleepLabel,
                    'Time in sleep',
                  ),
                ),
              ),
              Expanded(
                child: _buildSleepInfoItem(
                  Assets.v2.icons.icWakeUpTime.path,
                  state.wakeUpTime,
                  AppLocale.tr(
                    context,
                    LocaleKeys.wakeUpTimeLabel,
                    'Wake up time',
                  ),
                ),
              ),
            ],
          ),
          24.spaceH,
          Row(
            children: [
              Expanded(
                child: _buildSleepInfoItem(
                  Assets.v2.icons.icWentToBed.path,
                  state.wentToBed,
                  AppLocale.tr(
                    context,
                    LocaleKeys.wentToBedLabel,
                    'Went to bed',
                  ),
                ),
              ),
              Expanded(
                child: _buildSleepInfoItem(
                  Assets.v2.icons.icFellAsleep.path,
                  AppLocale.localizeDurationText(state.fellAsleepTime),
                  AppLocale.tr(
                    context,
                    LocaleKeys.nightWakingsLabel,
                    'Night wakings',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSleepInfoItem(String svgAsset, String value, String label) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SvgPicture.asset(svgAsset, width: 24.sp, height: 24.sp),
        8.spaceW,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              value.appText(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              4.spaceH,
              label.appText(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
