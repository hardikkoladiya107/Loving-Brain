import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/vaccination_reminder_copy.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/care_timeline/sheets/dose_confirmation_sheet.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Care Partner + Vaccination & Routine Care v3 Reminder Card on TodayScreen.
/// Rules:
/// - Shows ONLY the next open useful care stage (never a huge vaccine grid).
/// - Hides the vaccination reminder completely when no stage is near due.
/// - Tracks clinic attendance separately from individual vaccine doses.
class CarePartnerCard extends StatelessWidget {
  const CarePartnerCard({super.key});

  Future<void> _handleVisitAttendedFlow(
    BuildContext context,
    TodayCubit cubit,
    ChildCareEventModel event,
    ClinicPartnerModel? clinic,
  ) async {
    await cubit.recordCareVisitAttendedFromToday(
      careEventId: event.resolvedStageId,
      attendedAt: DateTime.now(),
    );
    if (!context.mounted) {
      return;
    }
    final ChildCareEventModel updatedEvent = event.copyWith(
      visitStatus: StageVisitStatus.attended,
      visitAttendedAt: event.visitAttendedAt ?? DateTime.now(),
    );
    final DoseConfirmationResult? result = await showDoseConfirmationSheet(
      context,
      event: updatedEvent,
      clinic: clinic,
    );
    if (result != null && context.mounted) {
      await cubit.saveDoseOutcomesFromToday(
        stageId: event.resolvedStageId,
        result: result,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;
    final TodayCubit cubit = context.read<TodayCubit>();
    final CarePartnerSnapshot? snap = state.carePartnerSnapshot;
    if (snap == null) {
      return const SizedBox.shrink();
    }

    final ClinicPartnerModel? clinic = snap.clinicPartner;
    final CarePassModel pass = snap.carePass;
    final CarePassStatus passStatus = pass.effectiveStatus();
    final ChildCareEventModel? candidateEvent = snap.primaryCareEvent;
    final ChildCareEventModel? primaryEvent =
        (candidateEvent != null && candidateEvent.shouldShowTodayReminder())
        ? candidateEvent
        : null;
    final ChildCareEventModel? postVisitEvent = snap.postVisitPromptEvent;
    final bool hasPreOpdBrief = snap.preOpdBriefs.isNotEmpty;

    if (snap.isLinkedToClinic && clinic != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildLinkedCarePartnerCard(
            context: context,
            cubit: cubit,
            clinic: clinic,
            pass: pass,
            passStatus: passStatus,
            primaryEvent: primaryEvent,
            childName: state.childName,
            hasPreOpdBrief: hasPreOpdBrief,
          ),
          if (postVisitEvent != null &&
              postVisitEvent.resolvedStageId !=
                  primaryEvent?.resolvedStageId) ...<Widget>[
            12.spaceH,
            _buildPostVisitPromptCard(
              context: context,
              cubit: cubit,
              event: postVisitEvent,
              clinic: clinic,
            ),
          ],
        ],
      );
    }

    // Path B — Direct Parent (no clinic linkage)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (primaryEvent != null) ...<Widget>[
          _buildDirectCareReminderCard(
            context: context,
            cubit: cubit,
            event: primaryEvent,
            childName: state.childName,
          ),
          12.spaceH,
        ],
        if (passStatus != CarePassStatus.active)
          _buildDirectCarePassUpgradeCard(context, cubit),
      ],
    );
  }

  Widget _buildLinkedCarePartnerCard({
    required BuildContext context,
    required TodayCubit cubit,
    required ClinicPartnerModel clinic,
    required CarePassModel pass,
    required CarePassStatus passStatus,
    required ChildCareEventModel? primaryEvent,
    required String childName,
    required bool hasPreOpdBrief,
  }) {
    final bool hasUrgentVisit =
        primaryEvent != null &&
        (primaryEvent.isPartiallyComplete ||
            primaryEvent.status == CareEventStatus.dueSoon ||
            primaryEvent.status == CareEventStatus.booked ||
            primaryEvent.status == CareEventStatus.unknown);

    final String passBadgeText;
    final Color passBg;
    final Color passText;
    if (passStatus == CarePassStatus.expiringSoon) {
      passBadgeText = 'Pass Expiring Soon';
      passBg = const Color(0xFFFFF3E0);
      passText = const Color(0xFFB45309);
    } else if (passStatus == CarePassStatus.expired) {
      passBadgeText = 'Sponsored Pass Expired';
      passBg = const Color(0xFFFFEBEE);
      passText = const Color(0xFFD84315);
    } else if (pass.passType == CarePassType.personalPass) {
      passBadgeText = 'Personal Care Pass';
      passBg = const Color(0xFFF3F2FF);
      passText = secondaryColor;
    } else {
      passBadgeText = 'Active Care Pass';
      passBg = const Color(0xFFEAF7EF);
      passText = greenColor;
    }

    return GestureDetector(
      onTap: () async {
        await context.push(RoutePaths.careTimeline);
        if (context.mounted) {
          cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
        }
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: hasUrgentVisit
                ? primaryColor.withValues(alpha: 0.35)
                : const Color(0xFFF0E9E2),
            width: hasUrgentVisit ? 1.4 : 1,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Flexible(
                  child: InfoChip(
                    chipTitle: passBadgeText,
                    bgColor: passBg,
                    color: passText,
                  ),
                ),
                8.spaceW,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    'Care Timeline'.appText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: secondaryColor,
                    ),
                    2.spaceW,
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16.sp,
                      color: secondaryColor,
                    ),
                  ],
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
                      width: 40.w,
                      height: 40.w,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => CircleAvatar(
                        radius: 20.r,
                        backgroundColor: const Color(0xFFFFF0E5),
                        child: Icon(
                          Icons.local_hospital_rounded,
                          color: primaryColor,
                          size: 20.sp,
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
                        fontSize: 19,
                        fraunces: true,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                      if (clinic.doctorName.isNotEmpty ||
                          clinic.location.isNotEmpty) ...<Widget>[
                        4.spaceH,
                        <String>[
                              if (clinic.doctorName.isNotEmpty)
                                clinic.doctorName,
                              if (clinic.location.isNotEmpty) clinic.location,
                            ]
                            .join(' · ')
                            .appText(
                              fontSize: 12,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (hasPreOpdBrief) ...<Widget>[
              10.spaceH,
              InkWell(
                borderRadius: BorderRadius.circular(14.r),
                onTap: () async {
                  await context.push(RoutePaths.preOpdBrief);
                  if (context.mounted) {
                    cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                  }
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF7EF),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.assignment_turned_in_rounded,
                        color: greenColor,
                        size: 16.sp,
                      ),
                      6.spaceW,
                      Flexible(
                        child: 'Ready for your visit · Pre-OPD summary'.appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: greenColor,
                          textAlign: TextAlign.start,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (pass.expiresAt != null) ...<Widget>[
              4.spaceH,
              _passValidityLabel(pass: pass, passStatus: passStatus).appText(
                fontSize: 12,
                color: passStatus == CarePassStatus.expired
                    ? const Color(0xFFD84315)
                    : greyColor4,
                textAlign: TextAlign.start,
              ),
            ],
            if (primaryEvent != null && !primaryEvent.isFullyDone) ...<Widget>[
              12.spaceH,
              _buildCareWindowBanner(
                context: context,
                cubit: cubit,
                event: primaryEvent,
                clinic: clinic,
                childName: childName,
              ),
            ],
            14.spaceH,
            AppButton(
              padding: EdgeInsets.zero,
              height: 48.h,
              title: primaryEvent?.visitStatus == StageVisitStatus.booked
                  ? 'View / Change booking'
                  : 'Book Next OPD / Vaccination',
              onTap: cubit.openClinicBookingFromToday,
            ),
            if (primaryEvent?.visitStatus == StageVisitStatus.booked &&
                !hasPreOpdBrief) ...<Widget>[
              8.spaceH,
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    await context.push(RoutePaths.preOpdBrief);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: secondaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24.r),
                    ),
                  ),
                  child: 'Prepare Pre-OPD Summary'.appText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: secondaryColor,
                  ),
                ),
              ),
            ],
            if (passStatus == CarePassStatus.expiringSoon ||
                passStatus == CarePassStatus.expired) ...<Widget>[
              10.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await CarePartnerAnalytics.instance.logEvent(
                          CarePartnerAnalytics.clinicRenewalClicked,
                        );
                        if (context.mounted) {
                          await context.push(RoutePaths.carePassEntry);
                          if (context.mounted) {
                            cubit.refreshCarePartnerSnapshot(
                              syncCareSchedule: false,
                            );
                          }
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE5DDD5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      child: 'Renew via clinic'.appText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: darkBlue,
                      ),
                    ),
                  ),
                  8.spaceW,
                  Expanded(
                    child: OutlinedButton(
                      onPressed: cubit.activatePersonalCarePassFromToday,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: secondaryColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      child: 'Personal Pass'.appText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: secondaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCareWindowBanner({
    required BuildContext context,
    required TodayCubit cubit,
    required ChildCareEventModel event,
    required ClinicPartnerModel? clinic,
    required String childName,
  }) {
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
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6F0),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          title.appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          4.spaceH,
          subtitle.appText(
            fontSize: 12,
            color: greyColor6,
            textAlign: TextAlign.start,
            height: 1.35,
          ),
          if (event.items.isNotEmpty) ...<Widget>[
            8.spaceH,
            _buildCompactDoseChips(event),
          ],
          if (event.isPartiallyComplete) ...<Widget>[
            10.spaceH,
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: <Widget>[
                _miniActionChip(
                  label: 'Update doses',
                  highlighted: true,
                  onTap: () =>
                      _handleVisitAttendedFlow(context, cubit, event, clinic),
                ),
                _miniActionChip(
                  label: 'Open Care Timeline',
                  onTap: () async {
                    await context.push(RoutePaths.careTimeline);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                ),
              ],
            ),
          ] else if (event.needsPostVisitPrompt()) ...<Widget>[
            10.spaceH,
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: <Widget>[
                _miniActionChip(
                  label: 'Visit attended',
                  highlighted: true,
                  onTap: () =>
                      _handleVisitAttendedFlow(context, cubit, event, clinic),
                ),
                _miniActionChip(
                  label: 'Not yet',
                  onTap: () => cubit.updateCareEventFromToday(
                    careEventId: event.resolvedStageId,
                    status: CareEventStatus.unknown,
                  ),
                ),
                _miniActionChip(
                  label: 'Reschedule',
                  onTap: () async {
                    await context.push(RoutePaths.careTimeline);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPostVisitPromptCard({
    required BuildContext context,
    required TodayCubit cubit,
    required ChildCareEventModel event,
    required ClinicPartnerModel clinic,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          'Did you attend ${event.displayLabel}?'.appText(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          4.spaceH,
          'Confirm the visit and mark each vaccine given or deferred with ${clinic.name}.'
              .appText(
                fontSize: 12,
                color: greyColor6,
                textAlign: TextAlign.start,
              ),
          10.spaceH,
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: <Widget>[
              _miniActionChip(
                label: 'Visit attended',
                highlighted: true,
                onTap: () =>
                    _handleVisitAttendedFlow(context, cubit, event, clinic),
              ),
              _miniActionChip(
                label: 'Not yet',
                onTap: () => cubit.updateCareEventFromToday(
                  careEventId: event.resolvedStageId,
                  status: CareEventStatus.unknown,
                ),
              ),
              _miniActionChip(
                label: 'Reschedule',
                onTap: () async {
                  await context.push(RoutePaths.careTimeline);
                  if (context.mounted) {
                    cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDirectCareReminderCard({
    required BuildContext context,
    required TodayCubit cubit,
    required ChildCareEventModel event,
    required String childName,
  }) {
    final String title = VaccinationReminderCopy.titleForEvent(
      event: event,
      childName: childName,
    );
    final String subtitle = VaccinationReminderCopy.subtitleForEvent(
      event: event,
    );

    return Container(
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
          const InfoChip(chipTitle: 'CARE REMINDER'),
          8.spaceH,
          title.appText(
            fontSize: 17,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          4.spaceH,
          subtitle.appText(
            fontSize: 12,
            color: greyColor6,
            textAlign: TextAlign.start,
            height: 1.35,
          ),
          if (event.items.isNotEmpty) ...<Widget>[
            8.spaceH,
            _buildCompactDoseChips(event),
          ],
          12.spaceH,
          if (event.isPartiallyComplete) ...<Widget>[
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: <Widget>[
                _miniActionChip(
                  label: 'Update doses',
                  highlighted: true,
                  onTap: () =>
                      _handleVisitAttendedFlow(context, cubit, event, null),
                ),
              ],
            ),
            10.spaceH,
          ] else if (event.needsPostVisitPrompt()) ...<Widget>[
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: <Widget>[
                _miniActionChip(
                  label: 'Visit attended',
                  highlighted: true,
                  onTap: () =>
                      _handleVisitAttendedFlow(context, cubit, event, null),
                ),
                _miniActionChip(
                  label: 'Not yet',
                  onTap: () => cubit.updateCareEventFromToday(
                    careEventId: event.resolvedStageId,
                    status: CareEventStatus.unknown,
                  ),
                ),
                _miniActionChip(
                  label: 'Reschedule',
                  onTap: () async {
                    await context.push(RoutePaths.careTimeline);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                ),
              ],
            ),
            10.spaceH,
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: _miniActionChip(
                  label: 'Open Care Timeline',
                  onTap: () async {
                    await context.push(RoutePaths.careTimeline);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                ),
              ),
              8.spaceW,
              Expanded(
                child: _miniActionChip(
                  label: 'Link a Clinic Care Pass',
                  onTap: () async {
                    await context.push(RoutePaths.carePassEntry);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDirectCarePassUpgradeCard(
    BuildContext context,
    TodayCubit cubit,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F2FF),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: secondaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const InfoChip(chipTitle: 'CARE PASS'),
          8.spaceH,
          'Connect your clinic or unlock 0-3 programs'.appText(
            fontSize: 16,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          4.spaceH,
          'Enter a Clinic/Hospital Care Pass code or start a Personal Care Pass.'
              .appText(
                fontSize: 12,
                color: greyColor6,
                textAlign: TextAlign.start,
              ),
          12.spaceH,
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  padding: EdgeInsets.zero,
                  height: 42.h,
                  fontSize: 12,
                  title: 'Enter Clinic Code',
                  onTap: () async {
                    await context.push(RoutePaths.carePassEntry);
                    if (context.mounted) {
                      cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
                    }
                  },
                ),
              ),
              8.spaceW,
              Expanded(
                child: AppButton(
                  padding: EdgeInsets.zero,
                  height: 42.h,
                  fontSize: 12,
                  title: 'Personal Pass',
                  backgroundColor: secondaryColor,
                  borderColor: secondaryColor,
                  onTap: cubit.activatePersonalCarePassFromToday,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactDoseChips(ChildCareEventModel event) {
    return Wrap(
      spacing: 6.w,
      runSpacing: 6.h,
      children: event.items.map((RoutineVaccineItemModel item) {
        final VaccineDoseStatus dStatus = event.doseStatusFor(item.doseId);
        final bool isGiven = dStatus == VaccineDoseStatus.given;
        final bool isDeferred = dStatus == VaccineDoseStatus.deferred;
        final Color bgColor = isGiven
            ? const Color(0xFFEAF7EF)
            : isDeferred
            ? const Color(0xFFFFF3E0)
            : Colors.white;
        final Color textColor = isGiven
            ? greenColor
            : isDeferred
            ? const Color(0xFFB45309)
            : darkBlue;
        final String label = isGiven
            ? '${item.displayName} ✓'
            : isDeferred
            ? '${item.displayName} (Deferred)'
            : item.displayName;
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: isGiven
                  ? const Color(0xFFBFE4CE)
                  : isDeferred
                  ? const Color(0xFFF3D8B6)
                  : const Color(0xFFE5DDD5),
            ),
          ),
          child: label.appText(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: textColor,
            textAlign: TextAlign.start,
          ),
        );
      }).toList(),
    );
  }

  Widget _miniActionChip({
    required String label,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: highlighted ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: highlighted ? primaryColor : const Color(0xFFE3DBD3),
          ),
        ),
        child: label.appText(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: highlighted ? Colors.white : darkBlue,
        ),
      ),
    );
  }

  String _passValidityLabel({
    required CarePassModel pass,
    required CarePassStatus passStatus,
  }) {
    final String formatted = DateFormat('d MMM yyyy').format(pass.expiresAt!);
    if (passStatus == CarePassStatus.expired) {
      return 'Sponsored access expired on $formatted';
    }
    if (pass.passType == CarePassType.personalPass) {
      return 'Personal Care Pass valid until $formatted';
    }
    return 'Sponsored access valid until $formatted';
  }
}
