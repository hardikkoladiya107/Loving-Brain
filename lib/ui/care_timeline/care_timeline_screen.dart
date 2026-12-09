import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/vaccination_reminder_copy.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';

import 'bloc/care_timeline_cubit.dart';
import 'bloc/care_timeline_state.dart';

class CareTimelineScreen extends StatefulWidget {
  const CareTimelineScreen({super.key});

  @override
  State<CareTimelineScreen> createState() => _CareTimelineScreenState();
}

class _CareTimelineScreenState extends State<CareTimelineScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CareTimelineCubit>().init();
    });
  }

  @override
  void dispose() {
    if (EasyLoading.isShow) {
      unawaited(EasyLoading.dismiss(animation: false));
    }
    super.dispose();
  }

  Future<void> _pickBookedDateAndSave(
    BuildContext context,
    ChildCareEventModel event,
  ) async {
    final CareTimelineCubit cubit = context.read<CareTimelineCubit>();
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: event.confirmedDate ?? today.add(const Duration(days: 3)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null && context.mounted) {
      await cubit.updateEventStatus(
        careEventId: event.careEventId,
        status: CareEventStatus.booked,
        confirmedDate: picked,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CareTimelineCubit, CareTimelineState>(
      listener: (BuildContext context, CareTimelineState state) {
        state.loadStatus.whenOrNull(
          error: (Exception error) {
            if (state.snapshot == null) {
              showSnackBar(
                message: error.toString().replaceAll('Exception: ', ''),
                type: SnackBarType.ERROR,
              );
            }
          },
        );

        state.actionStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message: msg?.toString() ?? 'Updated',
              type: SnackBarType.SUCCESS,
            );
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, CareTimelineState state) {
        final CareTimelineCubit cubit = context.read<CareTimelineCubit>();
        final CarePartnerSnapshot? snap = state.snapshot;
        final ClinicPartnerModel? clinic = snap?.clinicPartner;
        final CarePassModel? pass = snap?.carePass;
        final CarePassStatus passStatus =
            pass?.effectiveStatus() ?? CarePassStatus.directFree;
        final ChildCareEventModel? nextEvent = snap?.primaryCareEvent;
        final PreOpdBriefModel? latestBrief =
            (snap?.preOpdBriefs.isNotEmpty ?? false)
            ? snap!.preOpdBriefs.first
            : null;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 10.h,
                  ),
                  child: Row(
                    children: <Widget>[
                      InkWell(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(RoutePaths.base);
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            color: darkBlue,
                            size: 22.sp,
                          ),
                        ),
                      ),
                      12.spaceW,
                      Expanded(
                        child: 'Care Partner & Timeline'.appText(
                          fontSize: 20,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.loadStatus is Loging && snap == null
                      ? const Center(child: AppLoadingIndicator())
                      : RefreshIndicator(
                          onRefresh: () => cubit.init(syncSchedule: true),
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 32.h),
                            children: <Widget>[
                              if (clinic != null)
                                _buildClinicPartnerCard(
                                  context,
                                  cubit,
                                  clinic,
                                  pass!,
                                  passStatus,
                                )
                              else
                                _buildDirectModeCard(context),
                              16.spaceH,
                              if (nextEvent != null) ...<Widget>[
                                _buildHighlightedEventCard(
                                  context,
                                  cubit,
                                  nextEvent,
                                  clinic,
                                  state.childName,
                                ),
                                16.spaceH,
                              ],
                              _buildPreOpdCard(context, latestBrief),
                              16.spaceH,
                              if ((snap?.careEvents.isNotEmpty ??
                                  false)) ...<Widget>[
                                'CARE & VACCINATION SCHEDULE'.appText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: secondaryColor,
                                  textAlign: TextAlign.start,
                                ),
                                10.spaceH,
                                ...snap!.careEvents.map(
                                  (ChildCareEventModel ev) => Padding(
                                    padding: EdgeInsets.only(bottom: 10.h),
                                    child: _buildScheduleRow(
                                      context,
                                      cubit,
                                      ev,
                                      clinic,
                                      state.childName,
                                    ),
                                  ),
                                ),
                                12.spaceH,
                              ] else ...<Widget>[
                                _buildEmptyScheduleCard(context, state.childId),
                                16.spaceH,
                              ],
                              'CLINIC VISIT TIMELINE'.appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: secondaryColor,
                                textAlign: TextAlign.start,
                              ),
                              10.spaceH,
                              if (snap == null || snap.visits.isEmpty)
                                Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  child:
                                      'Completed and booked clinic visits will appear here once you confirm or log a visit.'
                                          .appText(
                                            fontSize: 13,
                                            color: greyColor6,
                                            textAlign: TextAlign.start,
                                            height: 1.4,
                                          ),
                                )
                              else
                                ...snap.visits.map(
                                  (ClinicVisitModel visit) => Padding(
                                    padding: EdgeInsets.only(bottom: 10.h),
                                    child: _buildVisitRow(visit),
                                  ),
                                ),
                            ],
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

  Widget _buildClinicPartnerCard(
    BuildContext context,
    CareTimelineCubit cubit,
    ClinicPartnerModel clinic,
    CarePassModel pass,
    CarePassStatus passStatus,
  ) {
    final String passLabel;
    if (passStatus == CarePassStatus.expiringSoon) {
      passLabel = 'Pass Expiring Soon';
    } else if (passStatus == CarePassStatus.expired) {
      passLabel = 'Sponsored Pass Expired';
    } else if (pass.passType == CarePassType.personalPass) {
      passLabel = 'Personal Care Pass';
    } else {
      passLabel = 'Active Care Pass';
    }

    return Container(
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: InfoChip(
                  chipTitle: passLabel,
                  bgColor: passStatus == CarePassStatus.expiringSoon
                      ? const Color(0xFFFFF3E0)
                      : const Color(0xFFEAF7EF),
                  color: passStatus == CarePassStatus.expiringSoon
                      ? const Color(0xFFB45309)
                      : greenColor,
                ),
              ),
              8.spaceW,
              TextButton(
                onPressed: () async {
                  await context.push(RoutePaths.carePassEntry);
                  if (context.mounted) {
                    cubit.init(syncSchedule: false);
                  }
                },
                child: 'Manage Pass'.appText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
          10.spaceH,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (clinic.photoUrl.trim().isNotEmpty ||
                  clinic.badgeUrl.trim().isNotEmpty) ...<Widget>[
                ClipOval(
                  child: Image.network(
                    clinic.photoUrl.trim().isNotEmpty
                        ? clinic.photoUrl.trim()
                        : clinic.badgeUrl.trim(),
                    width: 44.w,
                    height: 44.w,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => CircleAvatar(
                      radius: 22.r,
                      backgroundColor: const Color(0xFFFFF0E5),
                      child: Icon(
                        Icons.local_hospital_rounded,
                        color: primaryColor,
                        size: 22.sp,
                      ),
                    ),
                  ),
                ),
                12.spaceW,
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    clinic.name.appText(
                      fontSize: 22,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    if (clinic.doctorName.isNotEmpty) ...<Widget>[
                      4.spaceH,
                      clinic.doctorName.appText(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: greyColor9,
                        textAlign: TextAlign.start,
                      ),
                    ],
                    if (clinic.location.isNotEmpty) ...<Widget>[
                      4.spaceH,
                      clinic.location.appText(
                        fontSize: 13,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (pass.expiresAt != null) ...<Widget>[
            8.spaceH,
            'Valid until ${DateFormat('d MMM yyyy').format(pass.expiresAt!)}'
                .appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
          ],
          14.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            title: 'Book Next OPD / Vaccination',
            onTap: cubit.openClinicBooking,
          ),
          if (passStatus == CarePassStatus.expiringSoon ||
              passStatus == CarePassStatus.expired) ...<Widget>[
            12.spaceH,
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EE),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: const Color(0xFFF3D8B6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  'Continue your 0-3 program access'.appText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  'Your pediatrician relationship stays visible either way. Renew with your clinic or continue with a Personal Care Pass.'
                      .appText(
                        fontSize: 12,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                        height: 1.35,
                      ),
                  10.spaceH,
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: AppButton(
                          padding: EdgeInsets.zero,
                          height: 42.h,
                          fontSize: 13,
                          title: 'Renew via Clinic',
                          backgroundColor: Colors.white,
                          borderColor: const Color(0xFFE6DFD8),
                          textColor: darkBlue,
                          onTap: () async {
                            await CarePartnerAnalytics.instance.logEvent(
                              CarePartnerAnalytics.clinicRenewalClicked,
                            );
                            if (context.mounted) {
                              await context.push(RoutePaths.carePassEntry);
                              if (context.mounted) {
                                cubit.init(syncSchedule: false);
                              }
                            }
                          },
                        ),
                      ),
                      8.spaceW,
                      Expanded(
                        child: AppButton(
                          padding: EdgeInsets.zero,
                          height: 42.h,
                          fontSize: 13,
                          title: 'Personal Pass',
                          backgroundColor: secondaryColor,
                          borderColor: secondaryColor,
                          onTap: cubit.renewWithPersonalPass,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDirectModeCard(BuildContext context) {
    return Container(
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
          const InfoChip(chipTitle: 'CARE REMINDERS'),
          10.spaceH,
          'Link your pediatrician or clinic'.appText(
            fontSize: 20,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          'If your clinic gave you a Care Pass code, link it anytime to unlock full 0-3 programs and direct OPD booking without losing your history.'
              .appText(
                fontSize: 13,
                color: greyColor6,
                textAlign: TextAlign.start,
                height: 1.4,
              ),
          14.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            title: 'Link a Clinic Care Pass',
            onTap: () async {
              await context.push(RoutePaths.carePassEntry);
              if (context.mounted) {
                context.read<CareTimelineCubit>().init(syncSchedule: false);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedEventCard(
    BuildContext context,
    CareTimelineCubit cubit,
    ChildCareEventModel event,
    ClinicPartnerModel? clinic,
    String childName,
  ) {
    final String title = VaccinationReminderCopy.titleForEvent(
      event: event,
      childName: childName,
    );
    final String subtitle = VaccinationReminderCopy.subtitleForEvent(
      event: event,
      clinic: clinic,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5EE),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InfoChip(
            chipTitle: event.status == CareEventStatus.dueSoon
                ? 'DUE AROUND THIS STAGE'
                : event.status.name.toUpperCase(),
          ),
          10.spaceH,
          title.appText(
            fontSize: 19,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          subtitle.appText(
            fontSize: 13,
            color: greyColor,
            textAlign: TextAlign.start,
            height: 1.4,
          ),
          14.spaceH,
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: <Widget>[
              if (clinic != null)
                _smallPillButton(
                  label: event.status == CareEventStatus.booked
                      ? 'View / Change booking'
                      : 'Book / Return',
                  filled: true,
                  onTap: cubit.openClinicBooking,
                ),
              _smallPillButton(
                label: 'Confirm date booked',
                onTap: () => _pickBookedDateAndSave(context, event),
              ),
              _smallPillButton(
                label: 'Yes, completed',
                onTap: () => cubit.updateEventStatus(
                  careEventId: event.careEventId,
                  status: CareEventStatus.completed,
                  confirmedDate: DateTime.now(),
                ),
              ),
              _smallPillButton(
                label: 'Not yet',
                onTap: () => cubit.updateEventStatus(
                  careEventId: event.careEventId,
                  status: CareEventStatus.unknown,
                ),
              ),
              _smallPillButton(
                label: 'Reschedule',
                onTap: () => cubit.updateEventStatus(
                  careEventId: event.careEventId,
                  status: CareEventStatus.postponed,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreOpdCard(BuildContext context, PreOpdBriefModel? latestBrief) {
    return Container(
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
          const InfoChip(chipTitle: 'PRE-OPD BRIEF'),
          10.spaceH,
          (latestBrief != null
                  ? 'Ready for your visit'
                  : 'Prepare 3-bullet summary for the doctor')
              .appText(
                fontSize: 18,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
          6.spaceH,
          (latestBrief != null
                  ? latestBrief.bullets.join('\n• ')
                  : 'Answer 3 quick questions about sleep, feeding/routine, and your top question to read in 10 seconds at the clinic.')
              .appText(
                fontSize: 13,
                color: greyColor6,
                textAlign: TextAlign.start,
                height: 1.4,
              ),
          14.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            height: 46.h,
            title: latestBrief != null
                ? 'View or Update Pre-OPD Brief'
                : 'Create Pre-OPD Brief',
            backgroundColor: const Color(0xFFF3F2FF),
            borderColor: secondaryColor.withValues(alpha: 0.35),
            textColor: secondaryColor,
            onTap: () async {
              if (latestBrief != null) {
                await CarePartnerAnalytics.instance.logEvent(
                  CarePartnerAnalytics.preOpdViewedBeforeVisit,
                );
              }
              if (context.mounted) {
                await context.push(RoutePaths.preOpdBrief);
                if (context.mounted) {
                  context.read<CareTimelineCubit>().init(syncSchedule: false);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleRow(
    BuildContext context,
    CareTimelineCubit cubit,
    ChildCareEventModel ev,
    ClinicPartnerModel? clinic,
    String childName,
  ) {
    final bool isDone = ev.status == CareEventStatus.completed;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isDone ? const Color(0xFFBFE4CE) : const Color(0xFFF0E9E2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.event_available_rounded,
            color: isDone ? greenColor : secondaryColor,
            size: 22.sp,
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ev.displayLabel.appText(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                4.spaceH,
                VaccinationReminderCopy.subtitleForEvent(
                  event: ev,
                  clinic: clinic,
                ).appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                  height: 1.35,
                ),
              ],
            ),
          ),
          if (!isDone)
            TextButton(
              onPressed: () => cubit.updateEventStatus(
                careEventId: ev.careEventId,
                status: CareEventStatus.completed,
                confirmedDate: DateTime.now(),
              ),
              child: 'Done'.appText(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVisitRow(ClinicVisitModel visit) {
    final DateTime? date = visit.completedAt ?? visit.bookedAt ?? visit.dueAt;
    final String dateText = date != null
        ? DateFormat('d MMM yyyy').format(date)
        : 'Window tracked';
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                visit.title.appText(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                4.spaceH,
                '$dateText · ${visit.status}'.appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallPillButton({
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(24.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: filled ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: filled ? primaryColor : const Color(0xFFE2DAD2),
          ),
        ),
        child: label.appText(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: filled ? Colors.white : darkBlue,
        ),
      ),
    );
  }

  Widget _buildEmptyScheduleCard(BuildContext context, String childId) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const InfoChip(chipTitle: 'CARE SCHEDULE'),
          8.spaceH,
          'Age-based care windows need a birth or due date'.appText(
            fontSize: 16,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          'Add your child\'s date of birth or expected due date to see upcoming routine care and vaccination reminders.'
              .appText(
                fontSize: 13,
                color: greyColor6,
                textAlign: TextAlign.start,
                height: 1.4,
              ),
          12.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            height: 44.h,
            fontSize: 13,
            title: 'Update Child Profile',
            backgroundColor: const Color(0xFFF3F2FF),
            borderColor: secondaryColor.withValues(alpha: 0.35),
            textColor: secondaryColor,
            onTap: () async {
              final String uid = preferences.getUserModel()?.uid ?? '';
              await context.push(RoutePaths.childProfilePath(uid));
              if (context.mounted) {
                context.read<CareTimelineCubit>().init(syncSchedule: true);
              }
            },
          ),
        ],
      ),
    );
  }
}
