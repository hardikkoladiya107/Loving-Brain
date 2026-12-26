import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/core/vaccination_reminder_copy.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/care_timeline/sheets/dose_confirmation_sheet.dart';
import 'package:loving_brain/ui/care_timeline/sheets/optional_vaccine_sheet.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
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
    final DateTime firstDate = today;
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(
        event.effectiveConfirmedAppointment ??
            today.add(const Duration(days: 3)),
        firstDate,
        lastDate,
      ),
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && context.mounted) {
      await cubit.updateEventStatus(
        careEventId: event.resolvedStageId,
        status: CareEventStatus.booked,
        confirmedDate: picked,
      );
    }
  }

  Future<void> _handleVisitAttendedFlow(
    BuildContext context,
    CareTimelineCubit cubit,
    ChildCareEventModel event,
    ClinicPartnerModel? clinic,
  ) async {
    // Critical Rule: Record visit attendance immediately without auto-marking doses.
    await cubit.recordVisitAttendedOnly(
      careEventId: event.resolvedStageId,
      attendedAt: event.visitAttendedAt ?? DateTime.now(),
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
      await cubit.saveDoseOutcomes(
        stageId: event.resolvedStageId,
        result: result,
      );
    }
  }

  Future<void> _handleRescheduleFlow(
    BuildContext context,
    CareTimelineCubit cubit,
    ChildCareEventModel event,
  ) async {
    final DateTime? chosenDate = await showDialog<DateTime?>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFEF8F4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          title:
              AppLocale.tr(
                context,
                LocaleKeys.rescheduleVisitTitle,
                'Reschedule visit',
              ).appText(
                fontSize: 19,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
          content:
              AppLocale.tr(
                context,
                LocaleKeys.rescheduleWithoutGuessingDesc,
                'Did your pediatrician give you a confirmed follow-up date? If not, keep this open without guessing a date.',
              ).appText(
                fontSize: 13,
                color: greyColor6,
                textAlign: TextAlign.start,
                height: 1.4,
              ),
          actions: <Widget>[
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop<DateTime?>(DateTime(1900)),
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.saveWithoutDateBtn,
                    'Save without date',
                  ).appText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                  ),
            ),
            TextButton(
              onPressed: () async {
                final DateTime now = DateTime.now();
                final DateTime today = DateTime(now.year, now.month, now.day);
                final DateTime lastDate = today.add(const Duration(days: 365));
                final DateTime? picked = await showDatePicker(
                  context: dialogContext,
                  initialDate: clampPickerDate(
                    event.clinicConfirmedFollowupAt ??
                        today.add(const Duration(days: 7)),
                    today,
                    lastDate,
                  ),
                  firstDate: today,
                  lastDate: lastDate,
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop<DateTime?>(picked);
                }
              },
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.enterClinicDateBtn,
                    'Enter clinic date',
                  ).appText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
            ),
          ],
        );
      },
    );

    if (chosenDate == null || !context.mounted) {
      return;
    }
    if (chosenDate.year == 1900) {
      await cubit.rescheduleStage(
        careEventId: event.resolvedStageId,
        confirmedFollowupDate: null,
      );
    } else {
      await cubit.rescheduleStage(
        careEventId: event.resolvedStageId,
        confirmedFollowupDate: chosenDate,
      );
    }
  }

  Future<void> _handleAddOptionalVaccine(
    BuildContext context,
    CareTimelineCubit cubit,
  ) async {
    final OptionalVaccineDraft? draft = await showOptionalVaccineSheet(context);
    if (draft != null && context.mounted) {
      await cubit.addOptionalVaccine(draft);
    }
  }

  Future<void> _handleOptionalReminderToggle(
    BuildContext context,
    CareTimelineCubit cubit,
    OptionalChildVaccineModel item,
    bool enable,
  ) async {
    if (!enable) {
      await cubit.toggleOptionalVaccineReminder(
        optionalVaccineId: item.optionalVaccineId,
        remindMe: false,
      );
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime lastDate = today.add(const Duration(days: 730));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(
        item.reminderDate ?? today.add(const Duration(days: 7)),
        today,
        lastDate,
      ),
      firstDate: today,
      lastDate: lastDate,
    );
    if (picked != null && context.mounted) {
      await cubit.toggleOptionalVaccineReminder(
        optionalVaccineId: item.optionalVaccineId,
        remindMe: true,
        reminderDate: picked,
      );
    }
  }

  Future<void> _handleAddOptionalToPreOpd(
    BuildContext context,
    CareTimelineCubit cubit,
    OptionalChildVaccineModel item,
  ) async {
    await cubit.markOptionalAddedToPreOpd(item.optionalVaccineId);
    if (!context.mounted) {
      return;
    }
    await context.push(
      RoutePaths.preOpdBrief,
      extra: <String, dynamic>{
        'initialQuestion': AppLocale.tr(
          context,
          LocaleKeys.discussOptionalVaccinePreOpd,
          'Discuss optional ${item.vaccineName} vaccine',
          namedArgs: <String, String>{'vaccineName': item.vaccineName},
        ),
      },
    );
    if (context.mounted) {
      cubit.init(syncSchedule: false);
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
              message:
                  msg?.toString() ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.updatedGenericToast,
                    'Updated',
                  ),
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
        final List<ChildCareEventModel> nextUpEvents =
            snap?.nextUpEvents ?? const <ChildCareEventModel>[];
        final List<ChildCareEventModel> doneEvents =
            snap?.doneEvents ?? const <ChildCareEventModel>[];
        final List<OptionalChildVaccineModel> optionalVaccines =
            snap?.optionalVaccines ?? const <OptionalChildVaccineModel>[];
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
                            size: 22.sp,
                          ),
                        ),
                      ),
                      12.spaceW,
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.carePartnerTimelineTitle,
                              'Care Partner & Timeline',
                            ).appText(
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
                              _buildPreOpdCard(context, latestBrief),
                              20.spaceH,

                              // SECTION 1: NEXT UP (Open stages + open deferred doses)
                              AppLocale.tr(
                                context,
                                LocaleKeys.nextUpUpper,
                                'NEXT UP',
                              ).appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: secondaryColor,
                                textAlign: TextAlign.start,
                              ),
                              10.spaceH,
                              if (snap == null || snap.careEvents.isEmpty)
                                _buildEmptyScheduleCard(context, state.childId)
                              else if (nextUpEvents.isEmpty)
                                Container(
                                  padding: EdgeInsets.all(16.w),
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
                                        LocaleKeys.allUpcomingStagesComplete,
                                        'All upcoming care stages in this window are complete.',
                                      ).appText(
                                        fontSize: 13,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                      ),
                                )
                              else
                                ...nextUpEvents.asMap().entries.map((
                                  MapEntry<int, ChildCareEventModel> entry,
                                ) {
                                  return Padding(
                                    padding: EdgeInsets.only(bottom: 12.h),
                                    child: _buildNextUpStageCard(
                                      context: context,
                                      cubit: cubit,
                                      event: entry.value,
                                      clinic: clinic,
                                      childName: state.childName,
                                      isPrimary: entry.key == 0,
                                    ),
                                  );
                                }),

                              16.spaceH,

                              // SECTION 2: DONE (Only stages with ALL routine doses GIVEN)
                              AppLocale.tr(
                                context,
                                LocaleKeys.doneUpperSection,
                                'DONE',
                              ).appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: greenColor,
                                textAlign: TextAlign.start,
                              ),
                              10.spaceH,
                              if (doneEvents.isEmpty)
                                Container(
                                  padding: EdgeInsets.all(16.w),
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
                                        LocaleKeys.stageMovesToDoneRuleDesc,
                                        'A care stage moves to Done only when every expected routine dose for that stage is individually recorded as given.',
                                      ).appText(
                                        fontSize: 13,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                        height: 1.4,
                                      ),
                                )
                              else
                                ...doneEvents.map(
                                  (ChildCareEventModel ev) => Padding(
                                    padding: EdgeInsets.only(bottom: 10.h),
                                    child: _buildDoneStageRow(ev, clinic),
                                  ),
                                ),

                              16.spaceH,

                              // SECTION 3: OPTIONAL / ASK YOUR PEDIATRICIAN
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Expanded(
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys
                                              .optionalAskPediatricianUpper,
                                          'OPTIONAL / ASK YOUR PEDIATRICIAN',
                                        ).appText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: secondaryColor,
                                          textAlign: TextAlign.start,
                                        ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _handleAddOptionalVaccine(
                                      context,
                                      cubit,
                                    ),
                                    icon: Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 16.sp,
                                      color: primaryColor,
                                    ),
                                    label:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.addOptionalBtn,
                                          'Add Optional',
                                        ).appText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: primaryColor,
                                        ),
                                  ),
                                ],
                              ),
                              6.spaceH,
                              if (optionalVaccines.isEmpty)
                                Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20.r),
                                    border: Border.all(
                                      color: const Color(0xFFF0E9E2),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys
                                            .optionalDiscussWithPediatrician,
                                        'Optional · Discuss with your pediatrician',
                                      ).appText(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: darkBlue,
                                        textAlign: TextAlign.start,
                                      ),
                                      4.spaceH,
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.optionalVaccinesHelperDesc,
                                        'Keep doctor-recommended optional vaccines here (reminders are OFF by default and never marked overdue).',
                                      ).appText(
                                        fontSize: 12,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                        height: 1.4,
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ...optionalVaccines.map(
                                  (OptionalChildVaccineModel item) => Padding(
                                    padding: EdgeInsets.only(bottom: 10.h),
                                    child: _buildOptionalVaccineCard(
                                      context,
                                      cubit,
                                      item,
                                    ),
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

  Widget _buildNextUpStageCard({
    required BuildContext context,
    required CareTimelineCubit cubit,
    required ChildCareEventModel event,
    required ClinicPartnerModel? clinic,
    required String childName,
    required bool isPrimary,
  }) {
    final String title = VaccinationReminderCopy.titleForEvent(
      event: event,
      childName: childName,
    );
    final String subtitle = VaccinationReminderCopy.subtitleForEvent(
      event: event,
      clinic: clinic,
    );

    final String statusChipLabel;
    final Color chipBg;
    final Color chipColor;
    if (event.isPartiallyComplete) {
      statusChipLabel = AppLocale.tr(
        context,
        LocaleKeys.visitAttendedOpenDosesUpper,
        'VISIT ATTENDED · OPEN DOSES',
      );
      chipBg = const Color(0xFFFFF3E0);
      chipColor = const Color(0xFFB45309);
    } else if (event.visitStatus == StageVisitStatus.booked) {
      statusChipLabel = AppLocale.tr(
        context,
        LocaleKeys.bookedUpperBadge,
        'BOOKED',
      );
      chipBg = const Color(0xFFEAF7EF);
      chipColor = greenColor;
    } else if (event.status == CareEventStatus.dueSoon) {
      statusChipLabel = AppLocale.tr(
        context,
        LocaleKeys.dueAroundThisStageUpper,
        'DUE AROUND THIS STAGE',
      );
      chipBg = orangeLightColor;
      chipColor = primaryColor;
    } else if (event.visitStatus == StageVisitStatus.rescheduled) {
      statusChipLabel = AppLocale.tr(
        context,
        LocaleKeys.rescheduledUpperBadge,
        'RESCHEDULED',
      );
      chipBg = const Color(0xFFF3F2FF);
      chipColor = secondaryColor;
    } else {
      switch (event.status) {
        case CareEventStatus.upcoming:
          statusChipLabel = AppLocale.tr(
            context,
            LocaleKeys.careStatusUpcomingUpper,
            'UPCOMING',
          );
        case CareEventStatus.dueSoon:
          statusChipLabel = AppLocale.tr(
            context,
            LocaleKeys.dueAroundThisStageUpper,
            'DUE AROUND THIS STAGE',
          );
        case CareEventStatus.booked:
          statusChipLabel = AppLocale.tr(
            context,
            LocaleKeys.bookedUpperBadge,
            'BOOKED',
          );
        case CareEventStatus.completed:
          statusChipLabel = AppLocale.tr(
            context,
            LocaleKeys.doneUpperSection,
            'DONE',
          );
        case CareEventStatus.postponed:
          statusChipLabel = AppLocale.tr(
            context,
            LocaleKeys.careStatusPostponedUpper,
            'POSTPONED',
          );
        case CareEventStatus.unknown:
          statusChipLabel = AppLocale.tr(
            context,
            LocaleKeys.careStatusUnknownUpper,
            'OPEN',
          );
      }
      chipBg = orangeLightColor;
      chipColor = primaryColor;
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isPrimary ? const Color(0xFFFFF5EE) : Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: isPrimary
              ? primaryColor.withValues(alpha: 0.35)
              : const Color(0xFFF0E9E2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Flexible(
                child: InfoChip(
                  chipTitle: statusChipLabel,
                  bgColor: chipBg,
                  color: chipColor,
                ),
              ),
              if (event.scheduleVersion.isNotEmpty) ...<Widget>[
                8.spaceW,
                event.scheduleVersion.appText(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: greyColor6,
                  letterSpacing: 0.3,
                  textAlign: TextAlign.start,
                ),
              ],
            ],
          ),
          10.spaceH,
          title.appText(
            fontSize: isPrimary ? 19 : 16,
            fraunces: isPrimary,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          4.spaceH,
          subtitle.appText(
            fontSize: 13,
            color: greyColor,
            textAlign: TextAlign.start,
            height: 1.4,
          ),
          if (event.items.isNotEmpty) ...<Widget>[
            12.spaceH,
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: event.items.map((RoutineVaccineItemModel item) {
                final VaccineDoseStatus dStatus = event.doseStatusFor(
                  item.doseId,
                );
                return _buildDoseBadge(item, dStatus);
              }).toList(),
            ),
          ],
          14.spaceH,
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: <Widget>[
              if (clinic != null)
                _smallPillButton(
                  label: event.visitStatus == StageVisitStatus.booked
                      ? AppLocale.tr(
                          context,
                          LocaleKeys.viewChangeBookingBtn,
                          'View / Change booking',
                        )
                      : AppLocale.tr(
                          context,
                          LocaleKeys.bookReturnBtn,
                          'Book / Return',
                        ),
                  filled: !event.isPartiallyComplete,
                  onTap: cubit.openClinicBooking,
                ),
              _smallPillButton(
                label: event.isPartiallyComplete
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.updateDosesBtn,
                        'Update doses',
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.visitAttendedBtn,
                        'Visit attended',
                      ),
                filled: event.isPartiallyComplete || clinic == null,
                onTap: () =>
                    _handleVisitAttendedFlow(context, cubit, event, clinic),
              ),
              if (!event.isPartiallyComplete)
                _smallPillButton(
                  label: AppLocale.tr(
                    context,
                    LocaleKeys.confirmDateBookedBtn,
                    'Confirm date booked',
                  ),
                  onTap: () => _pickBookedDateAndSave(context, event),
                ),
              if (event.visitStatus != StageVisitStatus.attended)
                _smallPillButton(
                  label: AppLocale.tr(
                    context,
                    LocaleKeys.notYetOption,
                    'Not yet',
                  ),
                  onTap: () => cubit.updateEventStatus(
                    careEventId: event.resolvedStageId,
                    status: CareEventStatus.unknown,
                  ),
                ),
              _smallPillButton(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.rescheduleBtn,
                  'Reschedule',
                ),
                onTap: () => _handleRescheduleFlow(context, cubit, event),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDoneStageRow(
    ChildCareEventModel event,
    ClinicPartnerModel? clinic,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFBFE4CE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.check_circle_rounded, color: greenColor, size: 20.sp),
              8.spaceW,
              Expanded(
                child:
                    AppLocale.localizeCareStageLabel(
                      event.resolvedStageId,
                      event.displayLabel,
                    ).appText(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
              ),
            ],
          ),
          4.spaceH,
          VaccinationReminderCopy.subtitleForEvent(
            event: event,
            clinic: clinic,
          ).appText(
            fontSize: 12,
            color: greyColor6,
            textAlign: TextAlign.start,
            height: 1.35,
          ),
          if (event.items.isNotEmpty) ...<Widget>[
            8.spaceH,
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: event.items
                  .map(
                    (RoutineVaccineItemModel item) =>
                        _buildDoseBadge(item, VaccineDoseStatus.given),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionalVaccineCard(
    BuildContext context,
    CareTimelineCubit cubit,
    OptionalChildVaccineModel item,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFE7E2F7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Flexible(
                child: InfoChip(
                  chipTitle: AppLocale.tr(
                    context,
                    LocaleKeys.optionalDiscussWithPediatrician,
                    'Optional · Discuss with your pediatrician',
                  ),
                  bgColor: const Color(0xFFF3F2FF),
                  color: secondaryColor,
                ),
              ),
              IconButton(
                tooltip: AppLocale.tr(
                  context,
                  LocaleKeys.removeOptionalVaccineBtn,
                  'Remove optional vaccine',
                ),
                onPressed: () =>
                    cubit.deleteOptionalVaccine(item.optionalVaccineId),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18.sp,
                  color: greyColor6,
                ),
              ),
            ],
          ),
          6.spaceH,
          item.vaccineName.appText(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          if (item.doctorNote.isNotEmpty) ...<Widget>[
            4.spaceH,
            item.doctorNote.appText(
              fontSize: 12,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
          ],
          10.spaceH,
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.remindMeLabel,
                      'Remind me',
                    ).appText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    (item.remindMe && item.reminderDate != null
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.reminderDateShortValue,
                                'Reminder: {date}',
                                namedArgs: <String, String>{
                                  'date': AppLocale.formatDate(
                                    item.reminderDate!,
                                    'd MMM yyyy',
                                    context: context,
                                  ),
                                },
                              )
                            : item.remindMe
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.reminderEnabledLabel,
                                'Reminder enabled',
                              )
                            : AppLocale.tr(
                                context,
                                LocaleKeys.offByDefaultLabel,
                                'OFF by default',
                              ))
                        .appText(
                          fontSize: 11,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: item.remindMe,
                activeTrackColor: secondaryColor,
                onChanged: (bool val) =>
                    _handleOptionalReminderToggle(context, cubit, item, val),
              ),
            ],
          ),
          8.spaceH,
          _smallPillButton(
            label: item.addedToPreOpd
                ? AppLocale.tr(
                    context,
                    LocaleKeys.updateInPreOpdQuestions,
                    'Update in Pre-OPD Questions',
                  )
                : AppLocale.tr(
                    context,
                    LocaleKeys.addToPreOpdQuestion,
                    'Add to Pre-OPD question',
                  ),
            onTap: () => _handleAddOptionalToPreOpd(context, cubit, item),
          ),
        ],
      ),
    );
  }

  Widget _buildDoseBadge(
    RoutineVaccineItemModel item,
    VaccineDoseStatus status,
  ) {
    final String suffix;
    final Color bg;
    final Color border;
    final Color fg;
    switch (status) {
      case VaccineDoseStatus.given:
        suffix = AppLocale.tr(context, LocaleKeys.doseSuffixGiven, ' ✓ Given');
        bg = const Color(0xFFEAF7EF);
        border = const Color(0xFFBFE4CE);
        fg = greenColor;
      case VaccineDoseStatus.deferred:
        suffix = AppLocale.tr(
          context,
          LocaleKeys.doseSuffixDeferred,
          ' · Deferred',
        );
        bg = const Color(0xFFFFF3E0);
        border = const Color(0xFFF3D8B6);
        fg = const Color(0xFFB45309);
      case VaccineDoseStatus.notGiven:
        suffix = AppLocale.tr(
          context,
          LocaleKeys.doseSuffixNotGiven,
          ' · Not given',
        );
        bg = const Color(0xFFF3F2FF);
        border = const Color(0xFFD8D5F5);
        fg = secondaryColor;
      case VaccineDoseStatus.unknown:
        suffix = AppLocale.tr(context, LocaleKeys.doseSuffixOpen, ' · Open');
        bg = Colors.white;
        border = const Color(0xFFE3DBD3);
        fg = darkBlue;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: border),
      ),
      child:
          '${AppLocale.localizeVaccineName(item.doseId, item.displayName)}$suffix'
              .appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
                textAlign: TextAlign.start,
              ),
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
      passLabel = AppLocale.tr(
        context,
        LocaleKeys.passExpiringSoon,
        'Pass Expiring Soon',
      );
    } else if (passStatus == CarePassStatus.expired) {
      passLabel = AppLocale.tr(
        context,
        LocaleKeys.sponsoredPassExpiredLabel,
        'Sponsored Pass Expired',
      );
    } else if (pass.passType == CarePassType.personalPass) {
      passLabel = AppLocale.tr(
        context,
        LocaleKeys.personalCarePassLabel,
        'Personal Care Pass',
      );
    } else {
      passLabel = AppLocale.tr(
        context,
        LocaleKeys.activeCarePassTitle,
        'Active Care Pass',
      );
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
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.managePassBtn,
                      'Manage Pass',
                    ).appText(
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
                  child: CachedNetworkImage(
                    imageUrl: clinic.photoUrl.trim().isNotEmpty
                        ? clinic.photoUrl.trim()
                        : clinic.badgeUrl.trim(),
                    width: 44.w,
                    height: 44.w,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => CircleAvatar(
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
            AppLocale.tr(
              context,
              LocaleKeys.carePassValidUntil,
              'Valid until {date}',
              namedArgs: <String, String>{
                'date': AppLocale.formatDate(
                  pass.expiresAt!,
                  'd MMM yyyy',
                  context: context,
                ),
              },
            ).appText(
              fontSize: 12,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
          ],
          14.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            title: AppLocale.tr(
              context,
              LocaleKeys.bookNextOpdVaccinationBtn,
              'Book Next OPD / Vaccination',
            ),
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
                  AppLocale.tr(
                    context,
                    LocaleKeys.continueProgramAccessTitle,
                    'Continue your 0-3 program access',
                  ).appText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.renewOrPersonalPassDesc,
                    'Your pediatrician relationship stays visible either way. Renew with your clinic or continue with a Personal Care Pass.',
                  ).appText(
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
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.renewViaClinicBtn,
                            'Renew via Clinic',
                          ),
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
                      if (PilotFeatureFlags
                          .instance
                          .enablePaidSubscriptions) ...<Widget>[
                        8.spaceW,
                        Expanded(
                          child: AppButton(
                            padding: EdgeInsets.zero,
                            height: 42.h,
                            fontSize: 13,
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.personalPassBtn,
                              'Personal Pass',
                            ),
                            backgroundColor: secondaryColor,
                            borderColor: secondaryColor,
                            onTap: cubit.renewWithPersonalPass,
                          ),
                        ),
                      ],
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
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.careRemindersUpper,
              'CARE REMINDERS',
            ),
          ),
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.linkPediatricianOrClinicTitle,
            'Link your pediatrician or clinic',
          ).appText(
            fontSize: 20,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.linkClinicAnytimeDesc,
            'If your clinic gave you a Care Pass code, link it anytime to unlock full 0-3 programs and direct OPD booking without losing your history.',
          ).appText(
            fontSize: 13,
            color: greyColor6,
            textAlign: TextAlign.start,
            height: 1.4,
          ),
          14.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            title: AppLocale.tr(
              context,
              LocaleKeys.linkClinicCarePassBtn,
              'Link a Clinic Care Pass',
            ),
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
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.preOpdBriefUpper,
              'PRE-OPD BRIEF',
            ),
          ),
          10.spaceH,
          (latestBrief != null
                  ? AppLocale.tr(
                      context,
                      LocaleKeys.readyForYourVisitTitle,
                      'Ready for your visit',
                    )
                  : AppLocale.tr(
                      context,
                      LocaleKeys.prepare3BulletDoctorSummaryTitle,
                      'Prepare 3-bullet summary for the doctor',
                    ))
              .appText(
                fontSize: 18,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
          6.spaceH,
          (latestBrief != null
                  ? latestBrief.bullets.join('\n• ')
                  : AppLocale.tr(
                      context,
                      LocaleKeys.answer3QuickQuestionsDesc,
                      'Answer 3 quick questions about sleep, feeding/routine, and your top question to read in 10 seconds at the clinic.',
                    ))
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
                ? AppLocale.tr(
                    context,
                    LocaleKeys.viewOrUpdatePreOpdBriefBtn,
                    'View or Update Pre-OPD Brief',
                  )
                : AppLocale.tr(
                    context,
                    LocaleKeys.createPreOpdBriefBtn,
                    'Create Pre-OPD Brief',
                  ),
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
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.careScheduleUpper,
              'CARE SCHEDULE',
            ),
          ),
          8.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.ageBasedCareNeedsBirthOrDueDateTitle,
            'Age-based care windows need a birth or due date',
          ).appText(
            fontSize: 16,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.addBirthOrDueDateCareRemindersDesc,
            "Add your child's date of birth or expected due date to see upcoming routine care and vaccination reminders.",
          ).appText(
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
            title: AppLocale.tr(
              context,
              LocaleKeys.updateChildProfileBtn,
              'Update Child Profile',
            ),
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
