import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

import 'bloc/care_timeline_cubit.dart';
import 'bloc/care_timeline_state.dart';

/// Past Visits Screen matching Mockup 4 Screen 3.
/// Stores parent-entered visit notes and doctor-suggested follow-ups without
/// masquerading as official clinic medical records.
class PastVisitsScreen extends StatefulWidget {
  const PastVisitsScreen({super.key});

  @override
  State<PastVisitsScreen> createState() => _PastVisitsScreenState();
}

class _PastVisitsScreenState extends State<PastVisitsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CareTimelineCubit>().init();
    });
  }

  Future<void> _openVisitEditor(
    BuildContext context,
    CareTimelineCubit cubit, {
    ClinicVisitModel? existingVisit,
  }) async {
    final DateTime now = DateTime.now();
    DateTime visitDate =
        existingVisit?.completedAt ?? existingVisit?.bookedAt ?? now;
    DateTime? suggestedNextDate = existingVisit?.suggestedNextVisitAt;

    final ({String title, String advice})?
    savedResult = await showModalBottomSheet<({String title, String advice})>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return TextControllerScope(
          initialTexts: <String>[
            existingVisit?.title ??
                AppLocale.tr(
                  context,
                  LocaleKeys.followUpVisitLabel,
                  'Follow-up visit',
                ),
            existingVisit?.doctorAdvice ?? '',
          ],
          builder: (BuildContext scopeCtx, List<TextEditingController> controllers) {
            final TextEditingController titleCtrl = controllers[0];
            final TextEditingController adviceCtrl = controllers[1];
            return StatefulBuilder(
              builder:
                  (
                    BuildContext sbContext,
                    void Function(void Function()) setModalState,
                  ) {
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(sbContext).viewInsets.bottom,
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child:
                                          (existingVisit != null
                                                  ? AppLocale.tr(
                                                      context,
                                                      LocaleKeys
                                                          .editVisitNotesTitle,
                                                      'Edit visit notes',
                                                    )
                                                  : AppLocale.tr(
                                                      context,
                                                      LocaleKeys
                                                          .addPastVisitBtn,
                                                      'Add a past visit',
                                                    ))
                                              .appText(
                                                fontSize: 22,
                                                fraunces: true,
                                                color: darkBlue,
                                                textAlign: TextAlign.start,
                                              ),
                                    ),
                                    IconButton(
                                      onPressed: () =>
                                          Navigator.of(sheetContext).pop(),
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                                  ],
                                ),
                                12.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.visitTypeOrReasonLabel,
                                  'Visit type or reason',
                                ).appText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                ),
                                6.spaceH,
                                TextField(
                                  controller: titleCtrl,
                                  decoration: InputDecoration(
                                    border: const OutlineInputBorder(),
                                    hintText: AppLocale.tr(
                                      context,
                                      LocaleKeys.visitReasonExampleHint,
                                      'e.g. Follow-up visit, Routine check-up',
                                    ),
                                  ),
                                ),
                                12.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.visitDateLabel,
                                  'Visit date',
                                ).appText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                ),
                                6.spaceH,
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final DateTime firstDate = now.subtract(
                                      const Duration(days: 1095),
                                    );
                                    final DateTime? picked =
                                        await showDatePicker(
                                          context: sbContext,
                                          initialDate: clampPickerDate(
                                            visitDate,
                                            firstDate,
                                            now,
                                          ),
                                          firstDate: firstDate,
                                          lastDate: now,
                                        );
                                    if (picked != null) {
                                      setModalState(() => visitDate = picked);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.calendar_today_outlined,
                                  ),
                                  label: Text(
                                    AppLocale.formatDate(
                                      visitDate,
                                      'd MMM yyyy',
                                      context: context,
                                    ),
                                  ),
                                ),
                                12.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.nextVisitSuggestedByDoctorOpt,
                                  'Next visit suggested by doctor (optional)',
                                ).appText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                ),
                                6.spaceH,
                                Row(
                                  children: <Widget>[
                                    Flexible(
                                      child: OutlinedButton.icon(
                                        onPressed: () async {
                                          final DateTime lastDate = now.add(
                                            const Duration(days: 365),
                                          );
                                          final DateTime? picked =
                                              await showDatePicker(
                                                context: sbContext,
                                                initialDate: clampPickerDate(
                                                  suggestedNextDate ??
                                                      now.add(
                                                        const Duration(
                                                          days: 14,
                                                        ),
                                                      ),
                                                  now,
                                                  lastDate,
                                                ),
                                                firstDate: now,
                                                lastDate: lastDate,
                                              );
                                          if (picked != null) {
                                            setModalState(
                                              () => suggestedNextDate = picked,
                                            );
                                          }
                                        },
                                        icon: const Icon(Icons.event_rounded),
                                        label: Text(
                                          suggestedNextDate != null
                                              ? AppLocale.formatDate(
                                                  suggestedNextDate!,
                                                  'd MMM yyyy',
                                                  context: context,
                                                )
                                              : AppLocale.tr(
                                                  context,
                                                  LocaleKeys
                                                      .addSuggestedDateBtn,
                                                  'Add suggested date',
                                                ),
                                        ),
                                      ),
                                    ),
                                    if (suggestedNextDate != null)
                                      TextButton(
                                        onPressed: () => setModalState(
                                          () => suggestedNextDate = null,
                                        ),
                                        child: AppLocale.tr(
                                          context,
                                          LocaleKeys.clearAction,
                                          'Clear',
                                        ).appText(color: greyColor6),
                                      ),
                                  ],
                                ),
                                12.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.doctorsAdviceYourNote,
                                  'Doctor’s advice (your note)',
                                ).appText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                ),
                                6.spaceH,
                                TextField(
                                  controller: adviceCtrl,
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    border: const OutlineInputBorder(),
                                    hintText: AppLocale.tr(
                                      context,
                                      LocaleKeys.visitAdviceExampleHint,
                                      'e.g. Bring sleep notes to the next visit.',
                                    ),
                                  ),
                                ),
                                18.spaceH,
                                AppButton(
                                  padding: EdgeInsets.zero,
                                  title: AppLocale.tr(
                                    context,
                                    LocaleKeys.saveVisitNoteBtn,
                                    'Save visit note',
                                  ),
                                  onTap: () => Navigator.of(sheetContext).pop((
                                    title: titleCtrl.text.trim(),
                                    advice: adviceCtrl.text.trim(),
                                  )),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
            );
          },
        );
      },
    );

    if (savedResult != null && context.mounted) {
      await cubit.saveParentClinicVisit(
        visitId: existingVisit?.visitId ?? '',
        title: savedResult.title,
        status: 'completed',
        completedAt: visitDate,
        suggestedNextVisitAt: suggestedNextDate,
        clearSuggestedNextVisitAt: suggestedNextDate == null,
        doctorAdvice: savedResult.advice,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CareTimelineCubit, CareTimelineState>(
      listener: (BuildContext context, CareTimelineState state) {
        state.actionStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            if (msg is String && msg.isNotEmpty) {
              showSnackBar(message: msg, type: SnackBarType.SUCCESS);
            }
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
        final List<ClinicVisitModel> allVisits =
            state.snapshot?.visits ?? const <ClinicVisitModel>[];
        final List<ClinicVisitModel> pastVisits = allVisits.where((
          ClinicVisitModel v,
        ) {
          final String s = v.status.trim().toLowerCase();
          return s == 'completed' || s == 'visited' || v.completedAt != null;
        }).toList();

        final Map<String, List<ClinicVisitModel>> grouped =
            <String, List<ClinicVisitModel>>{};
        for (final ClinicVisitModel v in pastVisits) {
          final DateTime date =
              v.completedAt ?? v.dueAt ?? v.bookedAt ?? DateTime.now();
          final String monthKey = AppLocale.formatDate(
            date,
            'MMMM yyyy',
            context: context,
          );
          grouped.putIfAbsent(monthKey, () => <ClinicVisitModel>[]).add(v);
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
                            LocaleKeys.pastVisitsTitle,
                            'Past visits',
                          ),
                          subtitle: AppLocale.tr(
                            context,
                            LocaleKeys.visitsAddedForChild,
                            'Visits you’ve added for ${state.childName}',
                            namedArgs: <String, String>{
                              'childName': state.childName,
                            },
                          ),
                          childName: state.childName,
                          onChildChanged: cubit.init,
                        ),
                        18.spaceH,
                        if (grouped.isEmpty)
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
                                  LocaleKeys.noPastClinicVisitsAddedYet,
                                  'No past clinic visit notes added yet. Tap "Add a past visit" below to save doctor advice and follow-up suggestions.',
                                ).appText(
                                  fontSize: 13.5,
                                  color: greyColor6,
                                  height: 1.4,
                                  textAlign: TextAlign.start,
                                ),
                          )
                        else
                          ...grouped.entries.map((
                            MapEntry<String, List<ClinicVisitModel>> entry,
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
                                10.spaceH,
                                ...entry.value.map(
                                  (ClinicVisitModel visit) => _PastVisitCard(
                                    visit: visit,
                                    onEdit: () => _openVisitEditor(
                                      context,
                                      cubit,
                                      existingVisit: visit,
                                    ),
                                  ),
                                ),
                                8.spaceH,
                              ],
                            );
                          }),
                        10.spaceH,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 15.sp,
                              color: greyColor6,
                            ),
                            8.spaceW,
                            Expanded(
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.pastVisitsDisclaimer,
                                    'These are your own notes, not official clinic records.',
                                  ).appText(
                                    fontSize: 12.5,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 50.h,
                    backgroundColor: Colors.white,
                    borderColor: const Color(0xFFE6DFD8),
                    textColor: darkBlue,
                    widget: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.calendar_today_outlined,
                            color: const Color(0xFFD96443),
                            size: 18.sp,
                          ),
                          8.spaceW,
                          Flexible(
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.addPastVisitBtn,
                                  'Add a past visit',
                                ).appText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                  textAlign: TextAlign.center,
                                ),
                          ),
                        ],
                      ),
                    ),
                    onTap: () => _openVisitEditor(context, cubit),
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

class _PastVisitCard extends StatelessWidget {
  const _PastVisitCard({required this.visit, required this.onEdit});

  final ClinicVisitModel visit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final DateTime date =
        visit.completedAt ?? visit.dueAt ?? visit.bookedAt ?? DateTime.now();
    final String dateText = AppLocale.formatDate(
      date,
      'd MMM yyyy',
      context: context,
    );
    final String suggestedText = visit.suggestedNextVisitAt != null
        ? AppLocale.formatDate(
            visit.suggestedNextVisitAt!,
            'd MMM yyyy',
            context: context,
          )
        : AppLocale.tr(
            context,
            LocaleKeys.noNextVisitSuggestedLabel,
            'No next visit suggested',
          );

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 12.h),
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
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F1FC),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.calendar_today_outlined,
                  color: secondaryColor,
                  size: 17.sp,
                ),
              ),
              10.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    dateText.appText(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    2.spaceH,
                    visit.title.appText(
                      fontSize: 13,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7EF),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14.sp,
                      color: greenColor,
                    ),
                    4.spaceW,
                    AppLocale.tr(
                      context,
                      LocaleKeys.visitedStatusLabel,
                      'Visited',
                    ).appText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: greenColor,
                    ),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.nextVisitSuggestedByDoctorLabel,
                      'Next visit suggested by doctor',
                    ).appText(
                      fontSize: 12.5,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                    3.spaceH,
                    suggestedText.appText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: visit.suggestedNextVisitAt != null
                          ? const Color(0xFFD96443)
                          : darkBlue,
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
                  color: const Color(0xFFD96443),
                ),
              ),
            ],
          ),
          if (visit.doctorAdvice.trim().isNotEmpty ||
              visit.notes.trim().isNotEmpty) ...<Widget>[
            10.spaceH,
            const Divider(height: 1, color: Color(0xFFF2ECE6)),
            10.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.doctorsAdviceYourNote,
              'Doctor’s advice (your note)',
            ).appText(
              fontSize: 12.5,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
            4.spaceH,
            (visit.doctorAdvice.trim().isNotEmpty
                    ? visit.doctorAdvice.trim()
                    : visit.notes.trim())
                .appText(
                  fontSize: 13.5,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
          ],
        ],
      ),
    );
  }
}
