import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/sleep_forecast/sheets/add_sleep_popup_sheet.dart';
import 'package:loving_brain/ui/sleep_forecast/widgets/forecast_days_row.dart';
import 'package:loving_brain/ui/sleep_forecast/widgets/forecast_details_card.dart';
import 'package:loving_brain/ui/sleep_forecast/widgets/forecast_header.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

import 'bloc/sleep_forecast_cubit.dart';
import 'bloc/sleep_forecast_state.dart';

/// Sleep Home & Forecast detail view (Screen 23 & Mockup 5 Screen 1).
class SleepForecastScreen extends StatefulWidget {
  const SleepForecastScreen({super.key});

  @override
  State<SleepForecastScreen> createState() => _SleepForecastScreenState();
}

class _SleepForecastScreenState extends State<SleepForecastScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SleepForecastCubit>().init();
    });
  }

  String _formatNapRange(SleepLogModel? nap) {
    if (nap == null) {
      return AppLocale.tr(
        context,
        LocaleKeys.noNapRecordedYet,
        'No nap recorded yet',
      );
    }
    final String startStr = AppLocale.formatDate(
      nap.bedTime,
      'h:mm a',
      context: context,
    );
    if (nap.isStillSleeping) {
      return AppLocale.tr(
        context,
        LocaleKeys.sleepingSinceTime,
        'Sleeping since $startStr',
        namedArgs: <String, String>{'time': startStr},
      );
    }
    final String endStr = AppLocale.formatDate(
      nap.wakeTime,
      'h:mm a',
      context: context,
    );
    return '$startStr – $endStr';
  }

  Future<void> _openAddOrEditSleep({SleepLogModel? existingLog}) async {
    final bool saved = await showPhaseBAddSleepSheet(
      context,
      existingLog: existingLog,
      defaultIsNap: existingLog?.isNap ?? true,
    );
    if (saved && mounted) {
      await context.read<SleepForecastCubit>().init();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SleepForecastCubit, SleepForecastState>(
      listener: (BuildContext context, SleepForecastState state) {},
      builder: (BuildContext context, SleepForecastState state) {
        final TonightPlanStep? leadStep = state.planSteps.isNotEmpty
            ? state.planSteps.first
            : null;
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
            body: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  const ForecastHeader(),
                  16.spaceH,
                  _buildLastNapAndAddCard(context, state),
                  18.spaceH,
                  _buildTonightsPlanSection(context, state, leadStep),
                  14.spaceH,
                  _buildSleepThisWeekCard(context),
                  16.spaceH,
                  const ForecastDaysRow(),
                  16.spaceH,
                  const ForecastDetailsCard(),
                  24.spaceH,
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: AppButton(
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.viewDetailsBtn,
                        'View details',
                      ),
                      onTap: () {
                        context.push(RoutePaths.sleepDetails);
                      },
                      backgroundColor: primaryColor,
                      textColor: Colors.white,
                    ),
                  ),
                  100.spaceH,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLastNapAndAddCard(
    BuildContext context,
    SleepForecastState state,
  ) {
    final SleepLogModel? lastNap = state.lastNapLog;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: const Color(0xFFF0E9E2)),
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F2FF),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.nightlight_round,
                    color: secondaryColor,
                    size: 19.sp,
                  ),
                ),
                12.spaceW,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppLocale.tr(
                        context,
                        LocaleKeys.lastNapLabel,
                        'Last nap',
                      ).appText(
                        fontSize: 12.5,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                      ),
                      2.spaceH,
                      _formatNapRange(lastNap).appText(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                    ],
                  ),
                ),
                if (lastNap != null)
                  TextButton(
                    onPressed: () => _openAddOrEditSleep(existingLog: lastNap),
                    child: AppLocale.tr(context, LocaleKeys.edit, 'Edit')
                        .appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: secondaryColor,
                        ),
                  ),
              ],
            ),
            12.spaceH,
            AppButton(
              padding: EdgeInsets.zero,
              height: 48.h,
              backgroundColor: const Color(0xFFE06547),
              borderColor: const Color(0xFFE06547),
              title: AppLocale.tr(context, LocaleKeys.addSleepBtn, 'Add sleep'),
              onTap: () => _openAddOrEditSleep(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTonightsPlanSection(
    BuildContext context,
    SleepForecastState state,
    TonightPlanStep? leadStep,
  ) {
    final String? leadTimeLabel = leadStep?.timeLabel;
    final String timeTitle = (leadTimeLabel ?? '').trim().isNotEmpty
        ? AppLocale.tr(
            context,
            LocaleKeys.aroundTimeLabel,
            'Around $leadTimeLabel',
            namedArgs: <String, String>{'time': leadTimeLabel!},
          )
        : AppLocale.tr(
            context,
            LocaleKeys.aroundTimeLabel,
            'Around ${state.windowStart}',
            namedArgs: <String, String>{'time': state.windowStart},
          );
    final String actionText = (leadStep?.title ?? '').trim().isNotEmpty
        ? leadStep!.title
        : AppLocale.tr(
            context,
            LocaleKeys.startUsualBedtimeRoutine,
            'Start your usual bedtime routine.',
          );
    final String helperNote = (leadStep?.subtitle ?? '').trim().isNotEmpty
        ? leadStep!.subtitle
        : AppLocale.tr(
            context,
            LocaleKeys.startSoonerIfSleepy,
            'If ${state.childName} seems sleepy earlier, start sooner.',
            namedArgs: <String, String>{'childName': state.childName},
          );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppLocale.tr(
            context,
            LocaleKeys.tonightsPlanTitle,
            'Tonight’s plan',
          ).appText(
            fontSize: 20,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          10.spaceH,
          InkWell(
            borderRadius: BorderRadius.circular(22.r),
            onTap: () => context.push(RoutePaths.tonightsPlan),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: const Color(0xFFF0E9E2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 40.w,
                        height: 40.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF3F2FF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          color: secondaryColor,
                          size: 20.sp,
                        ),
                      ),
                      12.spaceW,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            timeTitle.appText(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                            2.spaceH,
                            actionText.appText(
                              fontSize: 13.5,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  12.spaceH,
                  const Divider(height: 1, color: Color(0xFFF2ECE6)),
                  10.spaceH,
                  helperNote.appText(
                    fontSize: 12.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSleepThisWeekCard(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(22.r),
        onTap: () => context.push(RoutePaths.sleepPattern),
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40.w,
                height: 40.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3F2FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.show_chart_rounded,
                  color: secondaryColor,
                  size: 20.sp,
                ),
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.sleepThisWeekTitle,
                      'Sleep this week',
                    ).appText(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    2.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.sleepThisWeekSubtitle,
                      'See how sleep is changing.',
                    ).appText(
                      fontSize: 13,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: greyColor6, size: 22.sp),
            ],
          ),
        ),
      ),
    );
  }
}
