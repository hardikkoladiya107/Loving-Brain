import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';

/// Result returned when parent confirms clinic visit attendance and individual dose outcomes.
class DoseConfirmationResult {
  const DoseConfirmationResult({
    required this.visitAttendedAt,
    required this.doseStatusMap,
    required this.doseGivenDates,
    this.clinicConfirmedFollowupAt,
    this.clearFollowupDate = false,
  });

  final DateTime visitAttendedAt;
  final Map<String, VaccineDoseStatus> doseStatusMap;
  final Map<String, DateTime> doseGivenDates;
  final DateTime? clinicConfirmedFollowupAt;
  final bool clearFollowupDate;
}

/// Presents the "What was given today?" per-dose confirmation modal sheet.
/// Never auto-marks any dose as Given from visit attendance alone.
Future<DoseConfirmationResult?> showDoseConfirmationSheet(
  BuildContext context, {
  required ChildCareEventModel event,
  ClinicPartnerModel? clinic,
}) {
  return showModalBottomSheet<DoseConfirmationResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) =>
        DoseConfirmationSheet(event: event, clinic: clinic),
  );
}

class DoseConfirmationSheet extends StatefulWidget {
  const DoseConfirmationSheet({super.key, required this.event, this.clinic});

  final ChildCareEventModel event;
  final ClinicPartnerModel? clinic;

  @override
  State<DoseConfirmationSheet> createState() => _DoseConfirmationSheetState();
}

class _DoseConfirmationSheetState extends State<DoseConfirmationSheet> {
  late DateTime _visitAttendedAt;
  late Map<String, VaccineDoseStatus> _doseStatuses;
  late Map<String, DateTime> _doseGivenDates;
  DateTime? _clinicFollowupAt;
  bool _clearedFollowup = false;

  @override
  void initState() {
    super.initState();
    _visitAttendedAt = widget.event.visitAttendedAt ?? DateTime.now();
    _clinicFollowupAt = widget.event.clinicConfirmedFollowupAt;
    _doseStatuses = <String, VaccineDoseStatus>{};
    _doseGivenDates = <String, DateTime>{};

    for (final RoutineVaccineItemModel item in widget.event.items) {
      final VaccineDoseStatus existingStatus = widget.event.doseStatusFor(
        item.doseId,
      );
      _doseStatuses[item.doseId] = existingStatus;
      final DateTime? givenAt = widget.event.doseGivenAt[item.doseId];
      if (givenAt != null) {
        _doseGivenDates[item.doseId] = givenAt;
      }
    }
  }

  bool get _hasAnyUnresolvedDose {
    if (widget.event.items.isEmpty) {
      return false;
    }
    return widget.event.items.any(
      (RoutineVaccineItemModel item) =>
          _doseStatuses[item.doseId] != VaccineDoseStatus.given,
    );
  }

  Future<void> _pickVisitDate() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(now.year - 4);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(_visitAttendedAt, firstDate, now),
      firstDate: firstDate,
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _visitAttendedAt = picked;
      });
    }
  }

  Future<void> _pickDoseGivenDate(String doseId) async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(now.year - 4);
    final DateTime current = _doseGivenDates[doseId] ?? _visitAttendedAt;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(current, firstDate, now),
      firstDate: firstDate,
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _doseGivenDates[doseId] = picked;
      });
    }
  }

  Future<void> _pickFollowupDate() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(
        _clinicFollowupAt ?? today.add(const Duration(days: 14)),
        today,
        lastDate,
      ),
      firstDate: today,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _clinicFollowupAt = picked;
        _clearedFollowup = false;
      });
    }
  }

  void _setDoseStatus(String doseId, VaccineDoseStatus nextStatus) {
    setState(() {
      _doseStatuses[doseId] = nextStatus;
      if (nextStatus == VaccineDoseStatus.given) {
        _doseGivenDates[doseId] = _doseGivenDates[doseId] ?? _visitAttendedAt;
      } else {
        _doseGivenDates.remove(doseId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<RoutineVaccineItemModel> items = widget.event.items;
    final String clinicName = widget.clinic?.name.trim() ?? '';

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF8F4),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 44.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: greyColor4,
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
            ),
            14.spaceH,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      InfoChip(
                        chipTitle: AppLocale.tr(
                          context,
                          LocaleKeys.visitAttendedUpper,
                          'VISIT ATTENDED',
                        ),
                        iconData: Icons.check_circle_rounded,
                        bgColor: const Color(0xFFEAF7EF),
                        color: greenColor,
                      ),
                      8.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.whatWasGivenTodayTitle,
                        'What was given today?',
                      ).appText(
                        fontSize: 22,
                        fraunces: true,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                      4.spaceH,
                      '${widget.event.displayLabel}${clinicName.isNotEmpty ? ' · $clinicName' : ''}'
                          .appText(
                            fontSize: 13,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                    ],
                  ),
                ),
                12.spaceW,
                Semantics(
                  button: true,
                  label: AppLocale.tr(
                    context,
                    LocaleKeys.closeDoseChecklistLabel,
                    'Close dose checklist',
                  ),
                  child: BaseButton(
                    key: const ValueKey<String>('dose_sheet_close_button'),
                    onTap: () =>
                        Navigator.of(context).pop<DoseConfirmationResult>(),
                    child: Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE5DDD5)),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: darkBlue,
                        size: 20.sp,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            12.spaceH,
            InkWell(
              borderRadius: BorderRadius.circular(14.r),
              onTap: _pickVisitDate,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: const Color(0xFFEAE2DA)),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 16.sp,
                      color: secondaryColor,
                    ),
                    8.spaceW,
                    Expanded(
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.clinicVisitDateValue,
                            'Clinic visit date: ${DateFormat('d MMM yyyy').format(_visitAttendedAt)}',
                            namedArgs: <String, String>{
                              'date': DateFormat(
                                'd MMM yyyy',
                                Localizations.localeOf(context).languageCode,
                              ).format(_visitAttendedAt),
                            },
                          ).appText(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                    ),
                    AppLocale.tr(
                      context,
                      LocaleKeys.changeAction,
                      'Change',
                    ).appText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: secondaryColor,
                    ),
                  ],
                ),
              ),
            ),
            12.spaceH,
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (items.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: const Color(0xFFEAE2DA)),
                        ),
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.attendanceRecordedConfirmFollowUpDesc,
                              'Attendance has been recorded for this care stage. Confirm if a follow-up visit is needed below.',
                            ).appText(
                              fontSize: 13,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                              height: 1.4,
                            ),
                      )
                    else
                      ...items.map((RoutineVaccineItemModel item) {
                        final VaccineDoseStatus current =
                            _doseStatuses[item.doseId] ??
                            VaccineDoseStatus.unknown;
                        final DateTime? givenDate =
                            _doseGivenDates[item.doseId];
                        return Container(
                          width: double.infinity,
                          margin: EdgeInsets.only(bottom: 10.h),
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(
                              color: current == VaccineDoseStatus.given
                                  ? const Color(0xFFBFE4CE)
                                  : current == VaccineDoseStatus.deferred
                                  ? const Color(0xFFF3D8B6)
                                  : const Color(0xFFEDE5DD),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: item.displayName.appText(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                                  ),
                                  if (item.timingRule.isNotEmpty) ...<Widget>[
                                    8.spaceW,
                                    item.timingRule.appText(
                                      fontSize: 11,
                                      color: greyColor6,
                                      textAlign: TextAlign.end,
                                    ),
                                  ],
                                ],
                              ),
                              10.spaceH,
                              Wrap(
                                spacing: 6.w,
                                runSpacing: 6.h,
                                children: <Widget>[
                                  _statusOptionChip(
                                    label: AppLocale.tr(
                                      context,
                                      LocaleKeys.doseGivenOption,
                                      'Given',
                                    ),
                                    selected:
                                        current == VaccineDoseStatus.given,
                                    activeColor: greenColor,
                                    onTap: () => _setDoseStatus(
                                      item.doseId,
                                      VaccineDoseStatus.given,
                                    ),
                                  ),
                                  _statusOptionChip(
                                    label: AppLocale.tr(
                                      context,
                                      LocaleKeys.doseDeferredOption,
                                      'Deferred',
                                    ),
                                    selected:
                                        current == VaccineDoseStatus.deferred,
                                    activeColor: const Color(0xFFB45309),
                                    onTap: () => _setDoseStatus(
                                      item.doseId,
                                      VaccineDoseStatus.deferred,
                                    ),
                                  ),
                                  _statusOptionChip(
                                    label: AppLocale.tr(
                                      context,
                                      LocaleKeys.doseNotGivenOption,
                                      'Not Given',
                                    ),
                                    selected:
                                        current == VaccineDoseStatus.notGiven,
                                    activeColor: secondaryColor,
                                    onTap: () => _setDoseStatus(
                                      item.doseId,
                                      VaccineDoseStatus.notGiven,
                                    ),
                                  ),
                                  _statusOptionChip(
                                    label: AppLocale.tr(
                                      context,
                                      LocaleKeys.triggerUnknown,
                                      'Unknown',
                                    ),
                                    selected:
                                        current == VaccineDoseStatus.unknown,
                                    activeColor: greyColor,
                                    onTap: () => _setDoseStatus(
                                      item.doseId,
                                      VaccineDoseStatus.unknown,
                                    ),
                                  ),
                                ],
                              ),
                              if (current == VaccineDoseStatus.given &&
                                  givenDate != null) ...<Widget>[
                                8.spaceH,
                                InkWell(
                                  onTap: () => _pickDoseGivenDate(item.doseId),
                                  child:
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.givenOnDateTapToEdit,
                                        'Given on ${DateFormat('d MMM yyyy').format(givenDate)} (tap to edit)',
                                        namedArgs: <String, String>{
                                          'date': DateFormat(
                                            'd MMM yyyy',
                                            Localizations.localeOf(
                                              context,
                                            ).languageCode,
                                          ).format(givenDate),
                                        },
                                      ).appText(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: greenColor,
                                        textAlign: TextAlign.start,
                                      ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    if (_hasAnyUnresolvedDose) ...<Widget>[
                      6.spaceH,
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8EE),
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: const Color(0xFFF3D8B6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            AppLocale.tr(
                              context,
                              LocaleKeys.openDeferredStayInNextUpTitle,
                              'Open / deferred doses stay visible in Next Up',
                            ).appText(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                            4.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.onlyEnterConfirmedFollowUpRule,
                              'Only enter a follow-up date if your clinic gave you a specific date. LovingBrain never guesses a catch-up date.',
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
                                  child: OutlinedButton(
                                    onPressed: _pickFollowupDate,
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Color(0xFFE5DDD5),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          20.r,
                                        ),
                                      ),
                                    ),
                                    child:
                                        (_clinicFollowupAt != null
                                                ? AppLocale.tr(
                                                    context,
                                                    LocaleKeys
                                                        .followUpDateValue,
                                                    'Follow-up: ${DateFormat('d MMM yyyy').format(_clinicFollowupAt!)}',
                                                    namedArgs: <String, String>{
                                                      'date': DateFormat(
                                                        'd MMM yyyy',
                                                        Localizations.localeOf(
                                                          context,
                                                        ).languageCode,
                                                      ).format(_clinicFollowupAt!),
                                                    },
                                                  )
                                                : AppLocale.tr(
                                                    context,
                                                    LocaleKeys
                                                        .addClinicConfirmedFollowUpDateBtn,
                                                    'Add clinic-confirmed follow-up date',
                                                  ))
                                            .appText(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: darkBlue,
                                            ),
                                  ),
                                ),
                                if (_clinicFollowupAt != null) ...<Widget>[
                                  8.spaceW,
                                  IconButton(
                                    tooltip: AppLocale.tr(
                                      context,
                                      LocaleKeys.clearFollowUpDateBtn,
                                      'Clear follow-up date',
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _clinicFollowupAt = null;
                                        _clearedFollowup = true;
                                      });
                                    },
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18.sp,
                                      color: greyColor6,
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
              ),
            ),
            12.spaceH,
            AppButton(
              key: const ValueKey<String>('save_visit_doses_button'),
              padding: EdgeInsets.zero,
              title: AppLocale.tr(
                context,
                LocaleKeys.saveVisitAndDosesBtn,
                'Save Visit & Doses',
              ),
              onTap: () {
                Navigator.of(context).pop<DoseConfirmationResult>(
                  DoseConfirmationResult(
                    visitAttendedAt: _visitAttendedAt,
                    doseStatusMap: _doseStatuses,
                    doseGivenDates: _doseGivenDates,
                    clinicConfirmedFollowupAt: _clinicFollowupAt,
                    clearFollowupDate:
                        _clearedFollowup && _clinicFollowupAt == null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusOptionChip({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected ? activeColor.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: selected ? activeColor : const Color(0xFFE3DBD3),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: label.appText(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? activeColor : darkBlue,
        ),
      ),
    );
  }
}
