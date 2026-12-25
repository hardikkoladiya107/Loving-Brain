import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';

import 'bloc/shared_child_summary_cubit.dart';
import 'bloc/shared_child_summary_state.dart';

/// Screen 52: Shared Child Summary / Handover View.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class SharedChildSummaryScreen extends StatefulWidget {
  const SharedChildSummaryScreen({super.key});

  @override
  State<SharedChildSummaryScreen> createState() =>
      _SharedChildSummaryScreenState();
}

class _SharedChildSummaryScreenState extends State<SharedChildSummaryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SharedChildSummaryCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SharedChildSummaryCubit, SharedChildSummaryState>(
      listener: (BuildContext context, SharedChildSummaryState state) {},
      builder: (BuildContext context, SharedChildSummaryState state) {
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
              // Bottom Right Glow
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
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
                          GestureDetector(
                            onTap: () {
                              context.push(RoutePaths.familyMenu);
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.manageAccessBtn,
                                    "Manage access",
                                  ).appText(
                                    fontSize: 14,
                                    color: greyColor9,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.sharedWithPartnerTitle,
                            "Shared with ${state.partnerName}",
                            namedArgs: <String, String>{
                              'partnerName': state.partnerName,
                            },
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.bothSeeingSamePictureChildWeekSub,
                            "You're both seeing the same picture of ${state.childName}'s week.",
                            namedArgs: <String, String>{
                              'childName': state.childName,
                            },
                          ).appText(
                            fontSize: 14,
                            color: greyColor,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          _buildTodaysPlanCard(context, state),
                          24.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.recentUpdatesUpper,
                            "RECENT UPDATES",
                          ).appText(
                            fontSize: 16,
                            color: greyColor11,
                            fontWeight: FontWeight.w700,
                            textAlign: TextAlign.start,
                          ),
                          12.spaceH,
                          _buildUpdatesCard(context, state),
                          16.spaceH,
                          _buildWhatWereTryingCard(context, state),
                          16.spaceH,
                          _buildInfoCard(context, state),
                          140.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTodaysPlanCard(
    BuildContext context,
    SharedChildSummaryState state,
  ) {
    final String planTitle = state.todaysPlanTitle == 'Wind-down at 7:30 PM'
        ? AppLocale.tr(
            context,
            LocaleKeys.windDownAt730Default,
            state.todaysPlanTitle,
          )
        : state.todaysPlanTitle;
    final String planSubtitle =
        state.todaysPlanSubtitle == 'Sleep window 7:45 – 8:15 PM.'
        ? AppLocale.tr(
            context,
            LocaleKeys.sleepWindow745to815Default,
            state.todaysPlanSubtitle,
          )
        : state.todaysPlanSubtitle;
    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.todaysPlanCurlyChip,
        'Today’s plan',
      ),
      chipIcon: Icons.stars_rounded,
      chipColor: primaryColor,
      chipBgColor: orangeLightColor,
      title: planTitle,
      titleFontSize: 20.sp,
      subtitle: planSubtitle,
    );
  }

  Widget _buildUpdatesCard(
    BuildContext context,
    SharedChildSummaryState state,
  ) {
    if (state.recentUpdates.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(24.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppLocale.tr(
              context,
              LocaleKeys.noUpdatesYetTodayTitle,
              "No updates yet today",
            ).appText(
              fontSize: 22,
              color: greyColor9,
              fraunces: true,
              textAlign: TextAlign.start,
            ),
            8.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.whenEitherParentLogsAppearHereDesc,
              "When either parent logs sleep or bedtime, updates will appear here.",
            ).appText(
              fontSize: 14,
              color: greyColor,
              textAlign: TextAlign.start,
            ),
          ],
        ),
      );
    }

    final int count = state.recentUpdates.length;
    final String updateTitle = count == 1
        ? AppLocale.tr(
            context,
            LocaleKeys.oneSleepUpdateTodayTitle,
            "One sleep update today",
          )
        : AppLocale.tr(
            context,
            LocaleKeys.countSleepUpdatesTodayTitle,
            "$count sleep updates today",
            namedArgs: <String, String>{'count': '$count'},
          );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          updateTitle.appText(
            fontSize: 22,
            color: greyColor9,
            fraunces: true,
            textAlign: TextAlign.start,
          ),
          16.spaceH,
          ...state.recentUpdates.map((HandoverLogItem item) {
            return Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _buildLogItem(
                authorName: item.authorName,
                isPartner: item.isPartner,
                actionDescription: item.actionDescription,
                timeAgo: item.timeAgo,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLogItem({
    required String authorName,
    required bool isPartner,
    required String actionDescription,
    required String timeAgo,
  }) {
    return Row(
      children: [
        Container(
          width: 32.w,
          height: 32.w,
          decoration: BoxDecoration(
            color: isPartner ? const Color(0xFFFDC21A) : primaryColor,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              isPartner ? Icons.face : Icons.person,
              size: 20.sp,
              color: Colors.white,
            ),
          ),
        ),
        12.spaceW,
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14.sp,
                color: greyColor9,
              ),
              children: [
                TextSpan(
                  text: authorName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: " $actionDescription · "),
                TextSpan(
                  text: timeAgo,
                  style: TextStyle(color: greyColor),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWhatWereTryingCard(
    BuildContext context,
    SharedChildSummaryState state,
  ) {
    final String weeklyFocus =
        state.activeWeeklyFocus ==
            'Move bedtime 15 minutes earlier and protect calm wind-down.'
        ? AppLocale.tr(
            context,
            LocaleKeys.moveBedtime15MinProtectWindDownDefault,
            state.activeWeeklyFocus,
          )
        : state.activeWeeklyFocus;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EEFF),
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.whatYoureTryingTogetherChip,
              "What you’re trying together",
            ),
            iconData: Icons.stars,
            color: secondaryColor,
            bgColor: Colors.white,
          ),
          16.spaceH,
          weeklyFocus.appText(
            fontSize: 18,
            color: greyColor9,
            fraunces: true,
            textAlign: TextAlign.start,
            fontWeight: FontWeight.w600,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, SharedChildSummaryState state) {
    final String handoverNote =
        state.handoverNote ==
            'Both seeing the same picture. Health notes and private reflections remain private by default.'
        ? AppLocale.tr(
            context,
            LocaleKeys.bothSeeingSamePictureHealthPrivateDefault,
            state.handoverNote,
          )
        : state.handoverNote;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: softPeachOrange,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: handoverNote.appText(
        fontSize: 14,
        color: greyColor9,
        textAlign: TextAlign.start,
        height: 1.4,
      ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(
            top: 32.h,
            bottom: 32.h,
            left: 20.w,
            right: 20.w,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFEF8F4).withValues(alpha: 0.0),
                const Color(0xFFFEF8F4),
                const Color(0xFFFEF8F4),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: AppButton(
            title: AppLocale.tr(
              context,
              LocaleKeys.viewChildEssentialsBtn,
              "View child essentials",
            ),
            onTap: () {
              context.push(RoutePaths.essentials);
            },
          ),
        ),
      ),
    );
  }
}
