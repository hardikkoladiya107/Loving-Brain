import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/health/sheets/record_symptom_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/health_cubit.dart';
import 'bloc/health_state.dart';

/// Health History Screen matching Mockup 8 Screen 3.
class HealthHistoryScreen extends StatefulWidget {
  const HealthHistoryScreen({super.key});

  @override
  State<HealthHistoryScreen> createState() => _HealthHistoryScreenState();
}

class _HealthHistoryScreenState extends State<HealthHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HealthCubit>().init();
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
    return BlocConsumer<HealthCubit, HealthState>(
      listener: (BuildContext context, HealthState state) {},
      builder: (BuildContext context, HealthState state) {
        final HealthCubit cubit = context.read<HealthCubit>();
        final List<HealthLogModel> logs = cubit.filteredLogs();

        final Map<String, List<HealthLogModel>> grouped =
            <String, List<HealthLogModel>>{};
        for (final HealthLogModel log in logs) {
          final String label = _daySectionLabel(log.timestamp);
          grouped.putIfAbsent(label, () => <HealthLogModel>[]).add(log);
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
                            LocaleKeys.healthHistoryTitle,
                            'Health history',
                          ),
                          subtitle: AppLocale.tr(
                            context,
                            LocaleKeys.healthHistorySubtitle,
                            'Your family’s saved health updates.',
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
                        if (!state.canViewHealth)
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
                                  LocaleKeys.healthNotesRestrictedPrivacy,
                                  'Health notes are restricted by parent privacy settings.',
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
                                  LocaleKeys.noHealthUpdatesPeriod,
                                  'No health updates saved in this period.',
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                          )
                        else
                          ...grouped.entries.map((
                            MapEntry<String, List<HealthLogModel>> entry,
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
                                        i < entry.value.length;
                                        i++
                                      ) ...<Widget>[
                                        _HealthHistoryRow(
                                          log: entry.value[i],
                                          onEdit: () => showRecordSymptomSheet(
                                            context,
                                            initialSymptom:
                                                entry.value[i].issues.isNotEmpty
                                                ? entry.value[i].issues.first
                                                : 'Other',
                                            existingLog: entry.value[i],
                                          ),
                                          onDelete:
                                              (entry.value[i].id ?? '')
                                                  .trim()
                                                  .isNotEmpty
                                              ? () async {
                                                  final bool ok = await cubit
                                                      .deleteHealthLog(
                                                        entry.value[i],
                                                      );
                                                  if (ok && context.mounted) {
                                                    showSnackBar(
                                                      message: AppLocale.tr(
                                                        context,
                                                        LocaleKeys
                                                            .entryDeletedToast,
                                                        'Entry deleted.',
                                                      ),
                                                      type:
                                                          SnackBarType.SUCCESS,
                                                    );
                                                  }
                                                }
                                              : null,
                                        ),
                                        if (i < entry.value.length - 1)
                                          const Divider(
                                            height: 1,
                                            color: Color(0xFFF2ECE6),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                                14.spaceH,
                              ],
                            );
                          }),
                        InkWell(
                          borderRadius: BorderRadius.circular(20.r),
                          onTap: () => context.push(RoutePaths.preOpdBrief),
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
                                    Icons.assignment_outlined,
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
                                        LocaleKeys.doctorVisitSummaryTitle,
                                        'Doctor visit summary',
                                      ).appText(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: darkBlue,
                                        textAlign: TextAlign.start,
                                      ),
                                      2.spaceH,
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.reviewUpdatesBeforeSharing,
                                        'Review these updates before sharing.',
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
                if (state.canViewHealth)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      height: 50.h,
                      backgroundColor: const Color(0xFF4F467A),
                      borderColor: const Color(0xFF4F467A),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.addHealthUpdateBtn,
                        '+ Add health update',
                      ),
                      onTap: () => showRecordSymptomSheet(
                        context,
                        initialSymptom: 'Other',
                      ),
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

class _HealthHistoryRow extends StatelessWidget {
  const _HealthHistoryRow({
    required this.log,
    required this.onEdit,
    this.onDelete,
  });

  final HealthLogModel log;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final String meta = log.formatMetadataLine();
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
              color: const Color(0xFFFFEFE9),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              log.issues.contains('Fever')
                  ? Icons.thermostat_rounded
                  : Icons.medical_information_outlined,
              size: 18.sp,
              color: const Color(0xFFD96443),
            ),
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                (log.issues.isNotEmpty
                        ? log.issues
                              .map(HealthLogModel.localizeIssue)
                              .join(', ')
                        : AppLocale.tr(
                            context,
                            LocaleKeys.healthUpdateSheetTitle,
                            'Health update',
                          ))
                    .appText(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                if (meta.isNotEmpty) ...<Widget>[
                  2.spaceH,
                  meta.appText(
                    fontSize: 12.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
                if (log.notes.trim().isNotEmpty) ...<Widget>[
                  2.spaceH,
                  log.notes.trim().appText(
                    fontSize: 12.5,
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
