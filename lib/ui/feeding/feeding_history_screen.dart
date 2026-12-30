import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/feeding/sheets/add_feeding_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/feeding_cubit.dart';
import 'bloc/feeding_state.dart';

/// Feeding History Screen matching Mockup 6 Screen 3.
class FeedingHistoryScreen extends StatefulWidget {
  const FeedingHistoryScreen({super.key});

  @override
  State<FeedingHistoryScreen> createState() => _FeedingHistoryScreenState();
}

class _FeedingHistoryScreenState extends State<FeedingHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FeedingCubit>().init();
    });
  }

  String _formatDateSelector(DateTime? date) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime d = date ?? today;
    final DateTime target = DateTime(d.year, d.month, d.day);
    final String formatted = AppLocale.formatDate(
      target,
      'd MMM',
      context: context,
    );
    if (target == today) {
      return AppLocale.tr(
        context,
        LocaleKeys.todayCommaTime,
        'Today, $formatted',
        namedArgs: <String, String>{'time': formatted},
      );
    }
    if (target == today.subtract(const Duration(days: 1))) {
      return AppLocale.tr(
        context,
        LocaleKeys.yesterdayCommaTime,
        'Yesterday, $formatted',
        namedArgs: <String, String>{'time': formatted},
      );
    }
    return AppLocale.formatDate(target, 'EEE, d MMM', context: context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedingCubit, FeedingState>(
      listener: (BuildContext context, FeedingState state) {},
      builder: (BuildContext context, FeedingState state) {
        final FeedingCubit cubit = context.read<FeedingCubit>();
        final List<FeedingLogModel> dayLogs = cubit.logsForSelectedDate();
        final DateTime now = DateTime.now();
        final DateTime today = DateTime(now.year, now.month, now.day);
        final DateTime selected = state.selectedHistoryDate ?? today;
        final bool isToday =
            selected.year == today.year &&
            selected.month == today.month &&
            selected.day == today.day;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        PhaseBHubHeader(
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.feedingHistoryTitle,
                            'Feeding history',
                          ),
                          subtitle: AppLocale.tr(
                            context,
                            LocaleKeys.feedingHistorySubtitle,
                            'See feeds added by your family.',
                          ),
                          childName: state.childName,
                          onChildChanged: cubit.init,
                        ),
                        16.spaceH,
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              _NavCircleBtn(
                                icon: Icons.arrow_back_rounded,
                                enabled: true,
                                onTap: () => cubit.shiftHistoryDay(-1),
                              ),
                              _formatDateSelector(
                                state.selectedHistoryDate,
                              ).appText(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                              ),
                              _NavCircleBtn(
                                icon: Icons.arrow_forward_rounded,
                                enabled: !isToday,
                                onTap: () => cubit.shiftHistoryDay(1),
                              ),
                            ],
                          ),
                        ),
                        16.spaceH,
                        AppLocale.tr(
                          context,
                          dayLogs.length == 1
                              ? LocaleKeys.feedsRecordedOne
                              : LocaleKeys.feedsRecordedMany,
                          '${dayLogs.length} feed${dayLogs.length == 1 ? '' : 's'} recorded',
                          namedArgs: <String, String>{
                            if (dayLogs.length != 1)
                              'count': '${dayLogs.length}',
                          },
                        ).appText(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                        10.spaceH,
                        if (!cubit.canViewFeeding)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.feedingNotesRestrictedPrivacy,
                                  'Feeding records are restricted by parent privacy settings.',
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                          )
                        else if (dayLogs.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.noFeedingUpdatesThisDay,
                                  'No feeding updates recorded for this day.',
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child: Column(
                              children: <Widget>[
                                for (
                                  int i = 0;
                                  i < dayLogs.length;
                                  i++
                                ) ...<Widget>[
                                  _FeedingHistoryItem(
                                    log: dayLogs[i],
                                    onEdit: () => showAddFeedingSheet(
                                      context,
                                      existingLog: dayLogs[i],
                                    ),
                                    onDelete:
                                        (dayLogs[i].id ?? '').trim().isNotEmpty
                                        ? () async {
                                            final bool ok = await cubit
                                                .deleteFeedingLog(dayLogs[i]);
                                            if (ok && context.mounted) {
                                              showSnackBar(
                                                message: AppLocale.tr(
                                                  context,
                                                  LocaleKeys.entryDeletedToast,
                                                  'Entry deleted.',
                                                ),
                                                type: SnackBarType.SUCCESS,
                                              );
                                            }
                                          }
                                        : null,
                                  ),
                                  if (i < dayLogs.length - 1)
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFF2ECE6),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        16.spaceH,
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(18.w),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F1FC),
                            borderRadius: BorderRadius.circular(22.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              AppLocale.tr(
                                context,
                                LocaleKeys.thisWeekLabel,
                                'This week',
                              ).appText(
                                fontSize: 18,
                                fraunces: true,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                              ),
                              2.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.fromYourSavedFeeds,
                                'From your saved feeds',
                              ).appText(
                                fontSize: 12.5,
                                color: greyColor6,
                                textAlign: TextAlign.start,
                              ),
                              14.spaceH,
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _WeekCountTile(
                                      count: state.weeklyBreastfeeds,
                                      label: AppLocale.tr(
                                        context,
                                        LocaleKeys.breastfeedsLabel,
                                        'Breastfeeds',
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _WeekCountTile(
                                      count: state.weeklyBottles,
                                      label: AppLocale.tr(
                                        context,
                                        LocaleKeys.bottlesLabel,
                                        'Bottles',
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _WeekCountTile(
                                      count: state.weeklyMealsSnacks,
                                      label: AppLocale.tr(
                                        context,
                                        LocaleKeys.mealsSnacksLabel,
                                        'Meals / snacks',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (cubit.canViewFeeding)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      height: 50.h,
                      backgroundColor: const Color(0xFF4F467A),
                      borderColor: const Color(0xFF4F467A),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.addFeedingBtn,
                        '+ Add feeding',
                      ),
                      onTap: () => showAddFeedingSheet(context),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeedingHistoryItem extends StatelessWidget {
  const _FeedingHistoryItem({
    required this.log,
    required this.onEdit,
    this.onDelete,
  });

  final FeedingLogModel log;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final String detail = log.formatDetailSummary();
    final String timeStr = AppLocale.formatDate(
      log.timestamp,
      'h:mm a',
      context: context,
    );
    return Padding(
      padding: EdgeInsets.all(14.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: log.type == FeedingType.breastfeed
                  ? const Color(0xFFF3F1FC)
                  : const Color(0xFFFFF4DC),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              log.type == FeedingType.breastfeed
                  ? Icons.favorite_border_rounded
                  : log.type == FeedingType.food
                  ? Icons.restaurant_rounded
                  : Icons.local_drink_outlined,
              size: 18.sp,
              color: log.type == FeedingType.breastfeed
                  ? secondaryColor
                  : const Color(0xFFB87000),
            ),
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                log.displayTitle.appText(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                if (detail.isNotEmpty) ...<Widget>[
                  2.spaceH,
                  detail.appText(
                    fontSize: 13,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
                if (log.caregiverName.trim().isNotEmpty) ...<Widget>[
                  2.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.addedByCaregiver,
                    'Added by ${log.caregiverName}',
                    namedArgs: <String, String>{'name': log.caregiverName},
                  ).appText(
                    fontSize: 12,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              timeStr.appText(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: darkBlue,
              ),
              4.spaceH,
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  GestureDetector(
                    onTap: onEdit,
                    child: AppLocale.tr(context, LocaleKeys.edit, 'Edit')
                        .appText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: secondaryColor,
                        ),
                  ),
                  if (onDelete != null) ...<Widget>[
                    10.spaceW,
                    GestureDetector(
                      onTap: onDelete,
                      child: AppLocale.tr(context, LocaleKeys.delete, 'Delete')
                          .appText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFD94A38),
                          ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekCountTile extends StatelessWidget {
  const _WeekCountTile({required this.count, required this.label});

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        '$count'.appText(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: darkBlue,
        ),
        2.spaceH,
        label.appText(fontSize: 11.5, color: greyColor6),
      ],
    );
  }
}

class _NavCircleBtn extends StatelessWidget {
  const _NavCircleBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18.r),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 34.w,
        height: 34.w,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFF3F1FC) : const Color(0xFFF5F3F1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18.sp,
          color: enabled ? secondaryColor : greyColor4,
        ),
      ),
    );
  }
}
