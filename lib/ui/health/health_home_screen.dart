import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/health/sheets/record_symptom_sheet.dart';
import 'package:loving_brain/ui/safety_concern/safety_concern_screen.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/health_cubit.dart';
import 'bloc/health_state.dart';

/// Health Home Screen matching Mockup 8 Screen 1.
class HealthHomeScreen extends StatefulWidget {
  const HealthHomeScreen({super.key});

  @override
  State<HealthHomeScreen> createState() => _HealthHomeScreenState();
}

class _HealthHomeScreenState extends State<HealthHomeScreen> {
  static const List<({String label, IconData icon})> _symptoms =
      <({String label, IconData icon})>[
        (label: 'Fever', icon: Icons.thermostat_rounded),
        (label: 'Cough', icon: Icons.air_rounded),
        (label: 'Cold', icon: Icons.ac_unit_rounded),
        (label: 'Vomiting', icon: Icons.sick_outlined),
        (label: 'Loose stools', icon: Icons.water_drop_outlined),
        (label: 'Other', icon: Icons.add_circle_outline_rounded),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HealthCubit>().init();
    });
  }

  String _relativeDateTimeLabel(DateTime dt) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime d = DateTime(dt.year, dt.month, dt.day);
    final String timeStr = AppLocale.formatDate(dt, 'h:mm a', context: context);
    if (d == today) {
      return AppLocale.tr(
        context,
        LocaleKeys.todayDotTime,
        'Today · $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    if (d == today.subtract(const Duration(days: 1))) {
      return AppLocale.tr(
        context,
        LocaleKeys.yesterdayDotTime,
        'Yesterday · $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    return '${AppLocale.formatDate(dt, 'd MMM', context: context)} · $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HealthCubit, HealthState>(
      listener: (BuildContext context, HealthState state) {},
      builder: (BuildContext context, HealthState state) {
        final HealthCubit cubit = context.read<HealthCubit>();
        final List<HealthLogModel> recent = state.logs.take(3).toList();

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PhaseBHubHeader(
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.healthTitle,
                      'Health',
                    ),
                    childName: state.childName,
                    onChildChanged: cubit.init,
                  ),
                  18.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2BC),
                      borderRadius: BorderRadius.circular(24.r),
                      border: Border.all(color: const Color(0xFFF3DE96)),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              AppLocale.tr(
                                context,
                                LocaleKeys.healthBannerTitle,
                                'How is {childName} feeling today?',
                                namedArgs: <String, String>{
                                  'childName': state.childName,
                                },
                              ).appText(
                                fontSize: 20,
                                fraunces: true,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                                height: 1.2,
                              ),
                              6.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.healthBannerSubtitle,
                                'Record anything unusual.',
                              ).appText(
                                fontSize: 13,
                                color: const Color(0xFF6B5924),
                                textAlign: TextAlign.start,
                              ),
                            ],
                          ),
                        ),
                        10.spaceW,
                        Container(
                          width: 82.w,
                          height: 92.h,
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              fit: BoxFit.contain,
                              image: AssetImage(Assets.v2.images.imgHumi.path),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  20.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.quickHealthUpdateTitle,
                    'Quick health update',
                  ).appText(
                    fontSize: 19,
                    fraunces: true,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  12.spaceH,
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10.w,
                      mainAxisSpacing: 10.h,
                      childAspectRatio: 1.15,
                    ),
                    itemCount: _symptoms.length,
                    itemBuilder: (BuildContext context, int index) {
                      final ({String label, IconData icon}) item =
                          _symptoms[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(18.r),
                        onTap: () {
                          if (!state.canViewHealth) {
                            showSnackBar(
                              message: AppLocale.tr(
                                context,
                                LocaleKeys.healthNotesRestrictedPrivacy,
                                'Health notes are restricted by parent privacy settings.',
                              ),
                              type: SnackBarType.None,
                            );
                            return;
                          }
                          showRecordSymptomSheet(
                            context,
                            initialSymptom: item.label,
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Container(
                                width: 32.w,
                                height: 32.w,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEFE9),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 18.sp,
                                  color: const Color(0xFFD96443),
                                ),
                              ),
                              7.spaceH,
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: HealthLogModel.localizeIssue(item.label)
                                    .appText(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  22.spaceH,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.recentUpdatesTitle,
                              'Recent updates',
                            ).appText(
                              fontSize: 19,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      TextButton(
                        onPressed: () => context.push(RoutePaths.healthHistory),
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.history,
                              'History',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: secondaryColor,
                            ),
                      ),
                    ],
                  ),
                  if (!state.canViewHealth)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(14.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.healthNotesRestrictedPrivacy,
                            'Health notes are restricted by parent privacy settings.',
                          ).appText(
                            fontSize: 13,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                    )
                  else if (recent.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(14.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.noHealthUpdatesYet,
                            'No health updates recorded yet.',
                          ).appText(
                            fontSize: 13,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                    )
                  else
                    ...recent.map(
                      (HealthLogModel log) => InkWell(
                        borderRadius: BorderRadius.circular(18.r),
                        onTap: () => showRecordSymptomSheet(
                          context,
                          initialSymptom: log.issues.isNotEmpty
                              ? log.issues.first
                              : 'Other',
                          existingLog: log,
                        ),
                        child: Container(
                          width: double.infinity,
                          margin: EdgeInsets.only(bottom: 10.h),
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 36.w,
                                height: 36.w,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEFE9),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  Icons.thermostat_rounded,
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
                                                  .map(
                                                    HealthLogModel
                                                        .localizeIssue,
                                                  )
                                                  .join(', ')
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys
                                                    .healthUpdateSheetTitle,
                                                'Health update',
                                              ))
                                        .appText(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: darkBlue,
                                          textAlign: TextAlign.start,
                                        ),
                                    2.spaceH,
                                    _relativeDateTimeLabel(
                                      log.timestamp,
                                    ).appText(
                                      fontSize: 12.5,
                                      color: greyColor6,
                                      textAlign: TextAlign.start,
                                    ),
                                  ],
                                ),
                              ),
                              if (log.caregiverName.isNotEmpty)
                                log.caregiverName.appText(
                                  fontSize: 12.5,
                                  color: greyColor6,
                                ),
                              4.spaceW,
                              Icon(
                                Icons.chevron_right_rounded,
                                color: greyColor6,
                                size: 20.sp,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  14.spaceH,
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
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                  LocaleKeys.doctorVisitSummarySubtitle,
                                  'Review updates for your doctor.',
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
                  16.spaceH,
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.push(
                        RoutePaths.safetyConcern,
                        extra: <String, dynamic>{
                          'mode': SafetyConcernMode.acute,
                        },
                      ),
                      icon: Icon(
                        Icons.shield_outlined,
                        color: const Color(0xFFB54224),
                        size: 18.sp,
                      ),
                      label:
                          AppLocale.tr(
                            context,
                            LocaleKeys.urgentConcernGetHelp,
                            'Urgent concern? Get medical help',
                          ).appText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFB54224),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
