import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/care_timeline_cubit.dart';
import 'bloc/care_timeline_state.dart';

/// Clinic Care Pass Hub matching Mockup 4 Screen 1.
/// Keeps doctor-suggested follow-up dates separate from confirmed appointments.
class ClinicCarePassScreen extends StatefulWidget {
  const ClinicCarePassScreen({super.key});

  @override
  State<ClinicCarePassScreen> createState() => _ClinicCarePassScreenState();
}

class _ClinicCarePassScreenState extends State<ClinicCarePassScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CareTimelineCubit>().init();
    });
  }

  Future<void> _recordBookedAppointment(
    BuildContext context,
    CareTimelineCubit cubit,
    ClinicVisitModel? existingBooked,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime initialDate = clampPickerDate(
      existingBooked?.bookedAt ?? today.add(const Duration(days: 3)),
      today,
      today.add(const Duration(days: 365)),
    );
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !context.mounted) {
      return;
    }
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: existingBooked?.bookedAt != null
          ? TimeOfDay.fromDateTime(existingBooked!.bookedAt!)
          : const TimeOfDay(hour: 10, minute: 30),
    );
    if (pickedTime == null || !context.mounted) {
      return;
    }
    final DateTime bookedAt = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    await cubit.saveParentClinicVisit(
      visitId: existingBooked?.visitId ?? '',
      title:
          existingBooked?.title ??
          AppLocale.tr(
            context,
            LocaleKeys.scheduledOpdVisitLabel,
            'Scheduled OPD visit',
          ),
      status: 'booked',
      bookedAt: bookedAt,
      dueAt: bookedAt,
    );
  }

  Future<void> _editSuggestedDate(
    BuildContext context,
    CareTimelineCubit cubit,
    ClinicVisitModel? visitWithSuggestion,
    DateTime? currentDate,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(
        currentDate ?? today.add(const Duration(days: 14)),
        today,
        lastDate,
      ),
      firstDate: today,
      lastDate: lastDate,
    );
    if (picked == null || !context.mounted) {
      return;
    }
    await cubit.saveParentClinicVisit(
      visitId: visitWithSuggestion?.visitId ?? '',
      title:
          visitWithSuggestion?.title ??
          AppLocale.tr(
            context,
            LocaleKeys.followUpVisitLabel,
            'Follow-up visit',
          ),
      status: visitWithSuggestion?.status ?? 'upcoming',
      completedAt: visitWithSuggestion?.completedAt,
      doctorAdvice: visitWithSuggestion?.doctorAdvice ?? '',
      notes: visitWithSuggestion?.notes ?? '',
      suggestedNextVisitAt: picked,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CareTimelineCubit, CareTimelineState>(
      listener: (BuildContext context, CareTimelineState state) {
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
        final List<ClinicVisitModel> visits =
            snap?.visits ?? const <ClinicVisitModel>[];

        ClinicVisitModel? bookedVisit;
        ClinicVisitModel? visitWithSuggestion;
        for (final ClinicVisitModel v in visits) {
          if (bookedVisit == null &&
              v.status == 'booked' &&
              v.bookedAt != null) {
            bookedVisit = v;
          }
          if (visitWithSuggestion == null && v.suggestedNextVisitAt != null) {
            visitWithSuggestion = v;
          }
        }

        final ChildCareEventModel? primaryEvent = snap?.primaryCareEvent;
        final DateTime? confirmedAppointment =
            bookedVisit?.bookedAt ?? primaryEvent?.confirmedAppointmentAt;
        final DateTime? suggestedDate =
            visitWithSuggestion?.suggestedNextVisitAt ??
            primaryEvent?.clinicConfirmedFollowupAt;

        final bool canViewPlansOrVax =
            cubit.canViewPlans || cubit.canViewVaccination;
        final bool canViewVisitSummary =
            TodayLogRepo.instance.canCurrentCaregiverViewSleep() ||
            TodayLogRepo.instance.canCurrentCaregiverViewFeeding() ||
            TodayLogRepo.instance.canCurrentCaregiverViewHealth() ||
            TodayLogRepo.instance.canCurrentCaregiverViewBehaviour();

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
                      LocaleKeys.clinicCarePassTitle,
                      'Clinic Care Pass',
                    ),
                    subtitle: '',
                    childName: state.childName,
                    onChildChanged: cubit.init,
                  ),
                  if (!canViewPlansOrVax) ...<Widget>[
                    16.spaceH,
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(18.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.caregiverNoPermissionPostSession,
                            'Caregiver does not have permission to view this care plan.',
                          ).appText(
                            fontSize: 14,
                            color: greyColor6,
                            height: 1.4,
                            textAlign: TextAlign.start,
                          ),
                    ),
                  ] else ...<Widget>[
                    14.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.yourNextStepLabel,
                      'Your next step',
                    ).appText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                    10.spaceH,
                    _buildNextStepCard(
                      context: context,
                      cubit: cubit,
                      confirmedAppointment: confirmedAppointment,
                      bookedVisit: bookedVisit,
                      suggestedDate: suggestedDate,
                      visitWithSuggestion: visitWithSuggestion,
                    ),
                  ],
                  if (canViewVisitSummary) ...<Widget>[
                    20.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.beforeYourVisitLabel,
                      'Before your visit',
                    ).appText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                    10.spaceH,
                    _NavActionTile(
                      icon: Icons.description_outlined,
                      iconBg: const Color(0xFFF3F1FC),
                      iconColor: secondaryColor,
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.visitSummaryTitle,
                        'Visit summary',
                      ),
                      subtitle: AppLocale.tr(
                        context,
                        LocaleKeys.visitSummarySubtitle,
                        'Review notes for your doctor.',
                      ),
                      onTap: () => context.push(RoutePaths.preOpdBrief),
                    ),
                  ],
                  20.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.yourClinicLabel,
                    'Your clinic',
                  ).appText(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                  10.spaceH,
                  if (clinic != null)
                    _buildClinicCard(context, clinic, pass)
                  else if (pass?.passType == CarePassType.personalPass &&
                      pass!.hasFullProgramAccess())
                    _buildPersonalPassCard(context, pass)
                  else
                    _buildEmptyClinicCard(context),
                  if (canViewPlansOrVax) ...<Widget>[
                    12.spaceH,
                    _NavActionTile(
                      icon: Icons.calendar_today_outlined,
                      iconBg: const Color(0xFFFFF4DC),
                      iconColor: const Color(0xFFB87000),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.pastVisitsTitle,
                        'Past visits',
                      ),
                      subtitle: AppLocale.tr(
                        context,
                        LocaleKeys.pastVisitsSubtitle,
                        'See past visits and advice.',
                      ),
                      onTap: () => context.push(RoutePaths.pastVisits),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNextStepCard({
    required BuildContext context,
    required CareTimelineCubit cubit,
    required DateTime? confirmedAppointment,
    required ClinicVisitModel? bookedVisit,
    required DateTime? suggestedDate,
    required ClinicVisitModel? visitWithSuggestion,
  }) {
    final bool hasConfirmed = confirmedAppointment != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2BC),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFF3DE96)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          (hasConfirmed
                  ? AppLocale.tr(
                      context,
                      LocaleKeys.yourUpcomingAppointmentTitle,
                      'Your upcoming appointment',
                    )
                  : AppLocale.tr(
                      context,
                      LocaleKeys.bookYourNextVisitTitle,
                      'Book your next visit',
                    ))
              .appText(
                fontSize: 21,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
          12.spaceH,
          if (hasConfirmed) ...<Widget>[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF7EF),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.event_available_rounded,
                      color: greenColor,
                      size: 19.sp,
                    ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.formatDate(
                          confirmedAppointment,
                          'EEE, d MMM · h:mm a',
                          context: context,
                        ).appText(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        2.spaceH,
                        (bookedVisit?.isClinicVerified == true
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.confirmedByClinicBadge,
                                    'Confirmed by clinic',
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.savedByYouBadge,
                                    'Saved by you',
                                  ))
                            .appText(
                              fontSize: 12.5,
                              color: greenColor,
                              fontWeight: FontWeight.w600,
                              textAlign: TextAlign.start,
                            ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _recordBookedAppointment(context, cubit, bookedVisit),
                    child: AppLocale.tr(context, LocaleKeys.edit, 'Edit')
                        .appText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFD96443),
                        ),
                  ),
                ],
              ),
            ),
            12.spaceH,
          ] else ...<Widget>[
            if (suggestedDate != null) ...<Widget>[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFAEB),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFECC0),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        Icons.calendar_today_outlined,
                        color: const Color(0xFF9E6200),
                        size: 18.sp,
                      ),
                    ),
                    12.spaceW,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          AppLocale.formatDate(
                            suggestedDate,
                            'EEE, d MMM',
                            context: context,
                          ).appText(
                            fontSize: 17,
                            fraunces: true,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          2.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.dateSuggestedByDoctor,
                            'Date suggested by your doctor',
                          ).appText(
                            fontSize: 12.5,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                          if (visitWithSuggestion?.isClinicVerified != true)
                            AppLocale.tr(
                              context,
                              LocaleKeys.addedByYouLabel,
                              'Added by you',
                            ).appText(
                              fontSize: 11.5,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _editSuggestedDate(
                        context,
                        cubit,
                        visitWithSuggestion,
                        suggestedDate,
                      ),
                      child: AppLocale.tr(context, LocaleKeys.edit, 'Edit')
                          .appText(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFD96443),
                          ),
                    ),
                  ],
                ),
              ),
              10.spaceH,
            ],
            Row(
              children: <Widget>[
                Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFB87000),
                    shape: BoxShape.circle,
                  ),
                ),
                8.spaceW,
                Expanded(
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.noAppointmentSaved,
                        'No appointment saved',
                      ).appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B5924),
                        textAlign: TextAlign.start,
                      ),
                ),
              ],
            ),
            14.spaceH,
          ],
          AppButton(
            padding: EdgeInsets.zero,
            height: 48.h,
            backgroundColor: const Color(0xFFE06547),
            borderColor: const Color(0xFFE06547),
            title: AppLocale.tr(
              context,
              LocaleKeys.bookWithClinicBtn,
              'Book with clinic',
            ),
            onTap: cubit.openClinicBooking,
          ),
          8.spaceH,
          Center(
            child: AppLocale.tr(
              context,
              LocaleKeys.bookOnlineOrCallClinicDesc,
              'Book online or call the clinic.',
            ).appText(fontSize: 12, color: const Color(0xFF6B5924)),
          ),
          Center(
            child: TextButton(
              onPressed: () =>
                  _recordBookedAppointment(context, cubit, bookedVisit),
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.alreadyBookedAddDate,
                    'Already booked? Add date & time',
                  ).appText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFD96443),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalPassCard(BuildContext context, CarePassModel pass) {
    final String formattedValidDate = pass.expiresAt != null
        ? AppLocale.formatDate(pass.expiresAt!, 'd MMM yyyy', context: context)
        : '';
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
          Row(
            children: <Widget>[
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F1FC),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Icons.verified_user_outlined,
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
                      LocaleKeys.personalPassBtn,
                      'Personal Pass',
                    ).appText(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    if (formattedValidDate.isNotEmpty)
                      AppLocale.tr(
                        context,
                        LocaleKeys.carePassValidUntil,
                        'Valid until $formattedValidDate',
                        namedArgs: <String, String>{'date': formattedValidDate},
                      ).appText(
                        fontSize: 12.5,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                      ),
                  ],
                ),
              ),
            ],
          ),
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.personalPassActiveDesc,
            'Your Personal Care Pass is active with full Foundations & Growth programs.',
          ).appText(
            fontSize: 13,
            color: greyColor6,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          10.spaceH,
          TextButton(
            onPressed: () => context.push(RoutePaths.carePassEntry),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child:
                AppLocale.tr(
                  context,
                  LocaleKeys.connectClinicCtaTitle,
                  'Connect a clinic',
                ).appText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyClinicCard(BuildContext context) {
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
          AppLocale.tr(
            context,
            LocaleKeys.linkPediatricianOrClinicTitle,
            'Link your pediatrician or clinic',
          ).appText(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.connectClinicCtaSubtitle,
            'Have a clinic partner code? Enter or scan it anytime without losing existing history.',
          ).appText(
            fontSize: 13,
            color: greyColor6,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          12.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            height: 44.h,
            title: AppLocale.tr(
              context,
              LocaleKeys.connectClinicCtaTitle,
              'Connect a clinic',
            ),
            onTap: () => context.push(RoutePaths.carePassEntry),
          ),
        ],
      ),
    );
  }

  Widget _buildClinicCard(
    BuildContext context,
    ClinicPartnerModel clinic,
    CarePassModel? pass,
  ) {
    final CarePassStatus status =
        pass?.effectiveStatus() ?? CarePassStatus.active;
    final bool isExpired = status == CarePassStatus.expired;
    final bool isExpiringSoon = status == CarePassStatus.expiringSoon;
    final Color accentColor = isExpired
        ? const Color(0xFFD94A38)
        : (isExpiringSoon ? const Color(0xFFB45309) : greenColor);
    final Color badgeBg = isExpired
        ? const Color(0xFFFFEFE9)
        : (isExpiringSoon ? const Color(0xFFFFF3E0) : const Color(0xFFEAF7EF));
    final String statusLabel = isExpired
        ? AppLocale.tr(
            context,
            LocaleKeys.sponsoredPassExpiredLabel,
            'Sponsored Pass Expired',
          )
        : (isExpiringSoon
              ? AppLocale.tr(
                  context,
                  LocaleKeys.passExpiringSoon,
                  'Pass Expiring Soon',
                )
              : AppLocale.tr(
                  context,
                  LocaleKeys.carePassActiveLabel,
                  'Care Pass active',
                ));
    final String formattedValidDate = pass?.expiresAt != null
        ? AppLocale.formatDate(pass!.expiresAt!, 'd MMM yyyy', context: context)
        : '';
    final String validText = formattedValidDate.isNotEmpty
        ? AppLocale.tr(
            context,
            LocaleKeys.carePassValidUntil,
            'Valid until $formattedValidDate',
            namedArgs: <String, String>{'date': formattedValidDate},
          )
        : '';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: (isExpired || isExpiringSoon)
              ? accentColor.withValues(alpha: 0.35)
              : const Color(0xFFF0E9E2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Icons.local_hospital_rounded,
                  color: accentColor,
                  size: 20.sp,
                ),
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    clinic.name.appText(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    if (clinic.location.isNotEmpty) ...<Widget>[
                      2.spaceH,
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
          12.spaceH,
          const Divider(height: 1, color: Color(0xFFF2ECE6)),
          10.spaceH,
          Row(
            children: <Widget>[
              Icon(
                isExpired
                    ? Icons.error_outline_rounded
                    : (isExpiringSoon
                          ? Icons.schedule_rounded
                          : Icons.check_circle_outline_rounded),
                color: accentColor,
                size: 16.sp,
              ),
              6.spaceW,
              Expanded(
                child: statusLabel.appText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  textAlign: TextAlign.start,
                ),
              ),
              if (validText.isNotEmpty) ...<Widget>[
                8.spaceW,
                Flexible(
                  child: validText.appText(
                    fontSize: 12.5,
                    color: greyColor6,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ],
          ),
          if (isExpiringSoon || isExpired) ...<Widget>[
            12.spaceH,
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EE),
                borderRadius: BorderRadius.circular(14.r),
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
                  AppButton(
                    padding: EdgeInsets.zero,
                    height: 40.h,
                    fontSize: 13,
                    backgroundColor: Colors.white,
                    borderColor: const Color(0xFFE6DFD8),
                    textColor: darkBlue,
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.renewViaClinicBtn,
                      'Renew via Clinic',
                    ),
                    onTap: () async {
                      await context.push(RoutePaths.carePassEntry);
                      if (context.mounted) {
                        await context.read<CareTimelineCubit>().init(
                          syncSchedule: false,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavActionTile extends StatelessWidget {
  const _NavActionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22.r),
      onTap: onTap,
      child: Container(
        width: double.infinity,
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
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(icon, color: iconColor, size: 20.sp),
            ),
            12.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  title.appText(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  2.spaceH,
                  subtitle.appText(
                    fontSize: 12.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: greyColor6, size: 20.sp),
          ],
        ),
      ),
    );
  }
}
