import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/behaviour/sheets/behaviour_log_sheet.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/behaviour_cubit.dart';
import 'bloc/behaviour_state.dart';

/// Behaviour History Screen matching Mockup 10 Screen 2.
class BehaviourHistoryScreen extends StatefulWidget {
  const BehaviourHistoryScreen({super.key});

  @override
  State<BehaviourHistoryScreen> createState() => _BehaviourHistoryScreenState();
}

class _BehaviourHistoryScreenState extends State<BehaviourHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BehaviourCubit>().init();
    });
  }

  String _daySectionLabel(DateTime dt) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(dt.year, dt.month, dt.day);
    final String formatted = AppLocale.formatDate(
      dt,
      'd MMM',
      context: context,
    );
    if (day == today) {
      return AppLocale.tr(
        context,
        LocaleKeys.todayCommaTime,
        'Today, $formatted',
        namedArgs: <String, String>{'time': formatted},
      );
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return AppLocale.tr(
        context,
        LocaleKeys.yesterdayCommaTime,
        'Yesterday, $formatted',
        namedArgs: <String, String>{'time': formatted},
      );
    }
    return AppLocale.formatDate(dt, 'EEEE, d MMM', context: context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BehaviourCubit, BehaviourState>(
      listener: (BuildContext context, BehaviourState state) {},
      builder: (BuildContext context, BehaviourState state) {
        final BehaviourCubit cubit = context.read<BehaviourCubit>();
        final List<TantrumLogModel> logs = cubit.filteredLogs();
        final Map<String, List<TantrumLogModel>> grouped =
            <String, List<TantrumLogModel>>{};
        for (final TantrumLogModel log in logs) {
          grouped
              .putIfAbsent(
                _daySectionLabel(log.timestamp),
                () => <TantrumLogModel>[],
              )
              .add(log);
        }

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
                            LocaleKeys.behaviourHistoryTitle,
                            'Behaviour history',
                          ),
                          subtitle: AppLocale.tr(
                            context,
                            LocaleKeys.behaviourHistorySubtitle,
                            'Moments your family has recorded.',
                          ),
                          childName: state.childName,
                          onChildChanged: cubit.init,
                        ),
                        16.spaceH,
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: state.selectedRangeDays,
                              isExpanded: true,
                              items: <DropdownMenuItem<int>>[
                                DropdownMenuItem<int>(
                                  value: 7,
                                  child: Text(
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.last7DaysFilter,
                                      'Last 7 days',
                                    ),
                                  ),
                                ),
                                DropdownMenuItem<int>(
                                  value: 30,
                                  child: Text(
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.last30DaysFilter,
                                      'Last 30 days',
                                    ),
                                  ),
                                ),
                                DropdownMenuItem<int>(
                                  value: 0,
                                  child: Text(
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.allRecordsFilter,
                                      'All records',
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (int? val) {
                                if (val != null) {
                                  cubit.setRangeDays(val);
                                }
                              },
                            ),
                          ),
                        ),
                        16.spaceH,
                        if (!cubit.canViewBehaviour)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.behaviourRecordsRestrictedPrivacy,
                                  'Behaviour records are restricted by parent privacy settings.',
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                          )
                        else if (grouped.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.noDifficultMomentsSavedPeriod,
                                  'No difficult moments saved in this period.',
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                          )
                        else
                          ...grouped.entries.map((
                            MapEntry<String, List<TantrumLogModel>> entry,
                          ) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                entry.key.appText(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                                8.spaceH,
                                ...entry.value.map(
                                  (TantrumLogModel log) => _BehaviourLogCard(
                                    log: log,
                                    onEdit: () => showBehaviourLogSheet(
                                      context,
                                      existingLog: log,
                                    ),
                                    onDelete: (log.id ?? '').trim().isNotEmpty
                                        ? () async {
                                            final bool ok = await cubit
                                                .deleteBehaviourLog(log);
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
                                ),
                                8.spaceH,
                              ],
                            );
                          }),
                        10.spaceH,
                        InkWell(
                          borderRadius: BorderRadius.circular(20.r),
                          onTap: () => AppBackButton.popOrHome(context),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(16.w),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBE8FA),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 38.w,
                                  height: 38.w,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12.r),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.patternsYouNoticedTitle,
                                        'Patterns you’ve noticed',
                                      ).appText(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: darkBlue,
                                        textAlign: TextAlign.start,
                                      ),
                                      2.spaceH,
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.fromYourRecordedMomentsDot,
                                        'From your recorded moments.',
                                      ).appText(
                                        fontSize: 12.5,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: secondaryColor,
                                  size: 20.sp,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (cubit.canViewBehaviour)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      height: 50.h,
                      backgroundColor: const Color(0xFF4F467A),
                      borderColor: const Color(0xFF4F467A),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.logDifficultMomentPlus,
                        '+ Log a difficult moment',
                      ),
                      onTap: () => showBehaviourLogSheet(context),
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

class _BehaviourLogCard extends StatelessWidget {
  const _BehaviourLogCard({
    required this.log,
    required this.onEdit,
    this.onDelete,
  });

  final TantrumLogModel log;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final String timeStr = AppLocale.formatDate(
      log.timestamp,
      'h:mm a',
      context: context,
    );
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F1FC),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.access_time_rounded,
                  size: 18.sp,
                  color: secondaryColor,
                ),
              ),
              10.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    timeStr.appText(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    if (log.caregiverName.isNotEmpty)
                      AppLocale.tr(
                        context,
                        LocaleKeys.addedByCaregiver,
                        'Added by ${log.caregiverName}',
                        namedArgs: <String, String>{'name': log.caregiverName},
                      ).appText(
                        fontSize: 12.5,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onEdit,
                child: AppLocale.tr(context, LocaleKeys.edit, 'Edit').appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                ),
              ),
              if (onDelete != null)
                TextButton(
                  onPressed: onDelete,
                  child: AppLocale.tr(context, LocaleKeys.delete, 'Delete')
                      .appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFD94A38),
                      ),
                ),
            ],
          ),
          if (log.triggers.isNotEmpty ||
              log.whatHelped.trim().isNotEmpty) ...<Widget>[
            10.spaceH,
            const Divider(height: 1, color: Color(0xFFF2ECE6)),
            10.spaceH,
          ],
          if (log.triggers.isNotEmpty)
            _kvRow(
              AppLocale.tr(context, LocaleKeys.beforeSectionLabel, 'Before'),
              log.triggers.map(TantrumLogModel.localizeTrigger).join(', '),
            ),
          if (log.whatHelped.trim().isNotEmpty) ...<Widget>[
            4.spaceH,
            _kvRow(
              AppLocale.tr(context, LocaleKeys.helpedSectionLabel, 'Helped'),
              TantrumLogModel.localizeWhatHelped(log.whatHelped.trim()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kvRow(String label, String val) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 64.w,
          child: label.appText(
            fontSize: 13,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
        ),
        Expanded(
          child: val.appText(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
        ),
      ],
    );
  }
}
