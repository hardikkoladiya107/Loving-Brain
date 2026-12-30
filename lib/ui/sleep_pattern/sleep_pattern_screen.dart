import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_cubit.dart';
import 'package:loving_brain/ui/sleep_forecast/sheets/add_sleep_popup_sheet.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';
import 'package:loving_brain/ui/widget/base_button.dart';

import 'bloc/sleep_pattern_cubit.dart';
import 'bloc/sleep_pattern_state.dart';

/// Sleep This Week (Screen 26 & Mockup 5 Screen 2).
/// Displays ONLY recorded bedtimes, plain-language explanation, one action
/// to try, expandable editable entries, and flag-gated Rest Together offer.
class SleepPatternScreen extends StatefulWidget {
  const SleepPatternScreen({super.key});

  @override
  State<SleepPatternScreen> createState() => _SleepPatternScreenState();
}

class _SleepPatternScreenState extends State<SleepPatternScreen> {
  bool _showAllEntries = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SleepPatternCubit>().init();
    });
  }

  Future<void> _editSleepEntry(SleepLogModel entry) async {
    final bool saved = await showPhaseBAddSleepSheet(
      context,
      existingLog: entry,
      defaultIsNap: entry.isNap,
    );
    if (saved && mounted) {
      await context.read<SleepPatternCubit>().init();
      if (mounted) {
        await context.read<SleepForecastCubit>().init();
      }
    }
  }

  Future<void> _deleteSleepEntry(SleepLogModel entry) async {
    final String? logId = entry.id;
    final String childId =
        entry.childId ?? TodayLogRepo.instance.resolveActiveChildId() ?? '';
    if (logId == null || logId.isEmpty || childId.isEmpty) {
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: AppLocale.tr(
          dialogContext,
          LocaleKeys.delete,
          'Delete',
        ).appText(fontSize: 18, fontWeight: FontWeight.w700),
        content: AppLocale.tr(
          dialogContext,
          LocaleKeys.deleteJournalConfirm,
          'This entry will be removed.',
        ).appText(fontSize: 14, color: greyColor6, textAlign: TextAlign.start),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: AppLocale.tr(
              dialogContext,
              LocaleKeys.cancel,
              'Cancel',
            ).appText(color: greyColor6),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: AppLocale.tr(
              dialogContext,
              LocaleKeys.delete,
              'Delete',
            ).appText(color: primaryColor, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await TodayLogRepo.instance.deleteSleepLog(childId: childId, logId: logId);
    if (!mounted) {
      return;
    }
    await context.read<SleepPatternCubit>().init();
    if (mounted) {
      await context.read<SleepForecastCubit>().init();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SleepPatternCubit, SleepPatternState>(
      listener: (BuildContext context, SleepPatternState state) {},
      builder: (BuildContext context, SleepPatternState state) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Color(0xFFFEF8F4),
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: Scaffold(
            backgroundColor: const Color(0xFFFEF8F4),
            body: state.isLoading
                ? const Center(child: AppLoadingIndicator())
                : ListView(
                    padding: EdgeInsets.zero,
                    children: <Widget>[
                      _buildHeader(context, state),
                      16.spaceH,
                      _buildBedtimesCard(context, state),
                      16.spaceH,
                      _buildWhatYouCanTryCard(context, state),
                      if (PilotFeatureFlags
                              .instance
                              .enableRestTogetherRecommendations &&
                          state.offerRestTogether &&
                          !MembershipRepo.instance
                              .loadState()
                              .restTogetherEnrolled) ...<Widget>[
                        16.spaceH,
                        _buildRestTogetherCard(context),
                      ],
                      48.spaceH,
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, SleepPatternState state) {
    final String? savedName = preferences.getChildModel()?.childName?.trim();
    final String childDisplay = (savedName != null && savedName.isNotEmpty)
        ? savedName
        : (state.childName.trim().isNotEmpty
              ? state.childName.trim()
              : AppLocale.tr(context, LocaleKeys.child, 'Child'));

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.cover,
                image: AssetImage(Assets.v2.images.imgSleepBackground.path),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 14.h,
          right: 16.w,
          child: Container(
            height: 112.h,
            width: 112.w,
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.contain,
                image: AssetImage(Assets.v2.images.imgNoriSleepPattern.path),
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 24.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    BaseButton(
                      onTap: () => AppBackButton.popOrHome(context),
                      child: Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: darkBlue,
                          size: 20.sp,
                        ),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () async {
                        await showChildSwitcherSheet(context);
                        if (context.mounted) {
                          await context.read<SleepPatternCubit>().init();
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            CircleAvatar(
                              radius: 11.r,
                              backgroundColor: const Color(0xFFF6C65B),
                              child: Icon(
                                Icons.person,
                                size: 13.sp,
                                color: Colors.white,
                              ),
                            ),
                            6.spaceW,
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 120.w),
                              child: childDisplay.appText(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                  ],
                ),
                24.spaceH,
                Padding(
                  padding: EdgeInsets.only(right: 120.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppLocale.tr(
                        context,
                        LocaleKeys.sleepThisWeekTitle,
                        'Sleep this week',
                      ).appText(
                        fontSize: 28,
                        color: Colors.white,
                        fraunces: true,
                        textAlign: TextAlign.start,
                      ),
                      6.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.nightsOfLast7Added,
                        '${state.nightsLoggedThisWeek} of the last 7 nights added',
                        namedArgs: <String, String>{
                          'count': '${state.nightsLoggedThisWeek}',
                        },
                      ).appText(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.85),
                        textAlign: TextAlign.start,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBedtimesCard(BuildContext context, SleepPatternState state) {
    final bool hasRange =
        state.earliestBedtime.isNotEmpty && state.latestBedtime.isNotEmpty;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: const Color(0xFFF0E9E2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppLocale.tr(
              context,
              LocaleKeys.bedtimesThisWeekTitle,
              'Bedtimes this week',
            ).appText(
              fontSize: 20,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
            ),
            4.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.fromTheSleepTimesAdded,
              'From the sleep times you added',
            ).appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
            16.spaceH,
            if (hasRange) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatTimeBox(
                      label: AppLocale.tr(
                        context,
                        LocaleKeys.earliestBedtimeLabel,
                        'Earliest bedtime',
                      ),
                      value: state.earliestBedtime,
                    ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: _StatTimeBox(
                      label: AppLocale.tr(
                        context,
                        LocaleKeys.latestBedtimeLabel,
                        'Latest bedtime',
                      ),
                      value: state.latestBedtime,
                    ),
                  ),
                ],
              ),
              if (state.bedtimeSpreadSummary.isNotEmpty) ...<Widget>[
                14.spaceH,
                state.bedtimeSpreadSummary.appText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
              ],
              if (state.patternInsight.isNotEmpty) ...<Widget>[
                8.spaceH,
                state.patternInsight.appText(
                  fontSize: 13,
                  color: greyColor6,
                  height: 1.4,
                  textAlign: TextAlign.start,
                ),
              ],
            ] else ...<Widget>[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F4FC),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child:
                    (!TodayLogRepo.instance.canCurrentCaregiverViewSleep()
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.sleepRecordsRestrictedPrivacy,
                                'Sleep records are restricted by parent privacy settings.',
                              )
                            : state.patternInsight.isNotEmpty
                            ? state.patternInsight
                            : AppLocale.tr(
                                context,
                                LocaleKeys.addSleepUpdateForForecast,
                                'Add a sleep update to see a likely bedtime window.',
                              ))
                        .appText(
                          fontSize: 13.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                          height: 1.4,
                        ),
              ),
            ],
            if (state.recordedSleepLogs.isNotEmpty) ...<Widget>[
              14.spaceH,
              const Divider(height: 1, color: Color(0xFFF1EAE3)),
              10.spaceH,
              InkWell(
                onTap: () => setState(() => _showAllEntries = !_showAllEntries),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.seeAllSleepEntries,
                              'See all sleep entries',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: secondaryColor,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      8.spaceW,
                      Icon(
                        _showAllEntries
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: secondaryColor,
                        size: 20.sp,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showAllEntries) ...<Widget>[
                10.spaceH,
                ...state.recordedSleepLogs.map(
                  (SleepLogModel entry) => _SleepEntryRow(
                    entry: entry,
                    onEdit: () => _editSleepEntry(entry),
                    onDelete: entry.id != null && entry.id!.isNotEmpty
                        ? () => _deleteSleepEntry(entry)
                        : null,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWhatYouCanTryCard(
    BuildContext context,
    SleepPatternState state,
  ) {
    final bool canViewSleep = TodayLogRepo.instance
        .canCurrentCaregiverViewSleep();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: const Color(0xFF5D53D0),
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppLocale.tr(
              context,
              LocaleKeys.whatYouCanTryTitle,
              'What you can try',
            ).appText(
              fontSize: 21,
              fraunces: true,
              color: Colors.white,
              textAlign: TextAlign.start,
            ),
            10.spaceH,
            (!canViewSleep
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.sleepRecordsRestrictedPrivacy,
                        'Sleep records are restricted by parent privacy settings.',
                      )
                    : state.patternDetail ==
                          'Four of the last five ended early, which tends to show up as harder evenings.'
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.sleepPatternFourOfFiveDefault,
                        'Four of the last five ended early, which tends to show up as harder evenings.',
                      )
                    : state.patternDetail)
                .appText(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.92),
                  height: 1.45,
                  textAlign: TextAlign.start,
                ),
            10.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.adjustIfChildSeemsTired,
              'Adjust if ${state.childName} seems tired earlier or later.',
              namedArgs: <String, String>{'childName': state.childName},
            ).appText(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: 0.78),
              textAlign: TextAlign.start,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestTogetherCard(BuildContext context) {
    final int priceInr =
        PilotConfigRepo.instance.activeConfig.restTogetherPriceInr;
    final String formattedPrice =
        '₹${NumberFormat.decimalPattern('en_IN').format(priceInr)}';
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFE9),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.needMoreSleepSupport,
                    'Need more sleep support?',
                  ).appText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
            ),
            10.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.restTogetherTitle,
              'Rest Together',
            ).appText(
              fontSize: 22,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
            ),
            4.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.sleepSupport21DaysMentor,
              '21 days · Sleep support with a mentor',
            ).appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
            14.spaceH,
            Row(
              children: <Widget>[
                formattedPrice.appText(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: darkBlue,
                ),
                16.spaceW,
                Expanded(
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 44.h,
                    backgroundColor: const Color(0xFFE06547),
                    borderColor: const Color(0xFFE06547),
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.journeyViewProgram,
                      'View program',
                    ),
                    onTap: () => context.push(RoutePaths.restTogether),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTimeBox extends StatelessWidget {
  const _StatTimeBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FC),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          label.appText(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: secondaryColor,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          value.appText(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }
}

class _SleepEntryRow extends StatelessWidget {
  const _SleepEntryRow({
    required this.entry,
    required this.onEdit,
    this.onDelete,
  });

  final SleepLogModel entry;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final String typeLabel = entry.isNap
        ? AppLocale.tr(context, LocaleKeys.napLabel, 'Nap')
        : AppLocale.tr(context, LocaleKeys.nightSleepLabel, 'Night sleep');
    final String startStr = AppLocale.formatDate(
      entry.bedTime,
      'd MMM · h:mm a',
      context: context,
    );
    final String endStr = entry.isStillSleeping
        ? AppLocale.tr(context, LocaleKeys.stillSleepingLabel, 'Still sleeping')
        : AppLocale.formatDate(entry.wakeTime, 'h:mm a', context: context);

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F6),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                typeLabel.appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                2.spaceH,
                '$startStr → $endStr'.appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: AppLocale.tr(context, LocaleKeys.edit, 'Edit').appText(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: secondaryColor,
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: AppLocale.tr(context, LocaleKeys.delete, 'Delete'),
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20.sp,
                color: primaryColor,
              ),
            ),
        ],
      ),
    );
  }
}
