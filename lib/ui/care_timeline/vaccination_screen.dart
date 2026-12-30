import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';
import 'package:share_plus/share_plus.dart';

import 'bloc/care_timeline_cubit.dart';
import 'bloc/care_timeline_state.dart';

/// Standalone Vaccination feature (Schedule | My records) matching Mockups 18 & 19.
/// Separates Vaccination from Clinic Care Pass booking cleanly for BOTH Direct and
/// Clinic Care Pass families.
class VaccinationScreen extends StatefulWidget {
  const VaccinationScreen({super.key});

  @override
  State<VaccinationScreen> createState() => _VaccinationScreenState();
}

enum _RecordModalChoice { doseReceived, appointmentScheduled, notSure }

class _VaccinationScreenState extends State<VaccinationScreen> {
  int _selectedTab = 0; // 0 = Schedule, 1 = My records
  String _recordsFilter = 'all'; // 'all' | 'given' | 'scheduled'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CareTimelineCubit>().init();
    });
  }

  ChildCareEventModel? _nextOpenStage(List<ChildCareEventModel> events) {
    for (final ChildCareEventModel e in events) {
      if (!e.isFullyDone) {
        return e;
      }
    }
    return events.isNotEmpty ? events.first : null;
  }

  Future<void> _openStageDosesSheet(
    BuildContext context,
    CareTimelineCubit cubit,
    ChildCareEventModel stage,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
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
                            AppLocale.localizeCareStageLabel(
                              stage.resolvedStageId,
                              stage.displayLabel,
                            ).appText(
                              fontSize: 22,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  4.spaceH,
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2BC),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.reviewUpcomingDosesTitle,
                          'Review upcoming doses',
                        ).appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF8C6300),
                        ),
                  ),
                  8.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.checkDosesAgainstVaccCardDesc,
                    'Check these doses against your child’s vaccination card.',
                  ).appText(
                    fontSize: 13,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                  14.spaceH,
                  if (stage.items.isEmpty)
                    AppLocale.tr(
                      context,
                      LocaleKeys.noIndividualDosesListedDesc,
                      'No individual doses listed for this stage. Confirm details with your pediatrician.',
                    ).appText(
                      fontSize: 13.5,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    )
                  else
                    ...stage.items.map((RoutineVaccineItemModel item) {
                      final VaccineDoseStatus st = stage.doseStatusFor(
                        item.doseId,
                      );
                      final DateTime? givenAt = stage.doseGivenAt[item.doseId];
                      final DateTime? scheduledAt =
                          stage.doseFollowupDates[item.doseId] ??
                          stage.confirmedAppointmentAt;
                      final String statusLabel;
                      if (st == VaccineDoseStatus.given) {
                        statusLabel = givenAt != null
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.receivedDateLabel,
                                'Received · {date}',
                                namedArgs: <String, String>{
                                  'date': AppLocale.formatDate(
                                    givenAt,
                                    'd MMM yyyy',
                                    context: context,
                                  ),
                                },
                              )
                            : AppLocale.tr(
                                context,
                                LocaleKeys.doseReceivedOption,
                                'Dose received',
                              );
                      } else if (scheduledAt != null &&
                          stage.visitStatus == StageVisitStatus.booked) {
                        statusLabel = AppLocale.tr(
                          context,
                          LocaleKeys.scheduledDateLabel,
                          'Scheduled · {date}',
                          namedArgs: <String, String>{
                            'date': AppLocale.formatDate(
                              scheduledAt,
                              'd MMM yyyy',
                              context: context,
                            ),
                          },
                        );
                      } else {
                        statusLabel = AppLocale.tr(
                          context,
                          LocaleKeys.notRecordedYetLabel,
                          'Not recorded yet',
                        );
                      }

                      return InkWell(
                        borderRadius: BorderRadius.circular(18.r),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          _openRecordDoseModal(
                            context,
                            cubit,
                            stage: stage,
                            item: item,
                          );
                        },
                        child: Container(
                          margin: EdgeInsets.only(bottom: 10.h),
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: const Color(0xFFEAE3DC)),
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 34.w,
                                height: 34.w,
                                decoration: BoxDecoration(
                                  color: st == VaccineDoseStatus.given
                                      ? const Color(0xFFEAF7EF)
                                      : const Color(0xFFF3F1FC),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  st == VaccineDoseStatus.given
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.vaccines_rounded,
                                  size: 18.sp,
                                  color: st == VaccineDoseStatus.given
                                      ? greenColor
                                      : secondaryColor,
                                ),
                              ),
                              12.spaceW,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    AppLocale.localizeVaccineName(
                                      item.doseId,
                                      item.displayName,
                                    ).appText(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                                    2.spaceH,
                                    statusLabel.appText(
                                      fontSize: 12.5,
                                      color: st == VaccineDoseStatus.given
                                          ? greenColor
                                          : greyColor6,
                                      textAlign: TextAlign.start,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: greyColor6,
                                size: 20.sp,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  10.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F1FC),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.otherDosesMayApplyConfirmDesc,
                          'Other doses may apply. Confirm the schedule with your pediatrician.',
                        ).appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                  ),
                  if (stage.items.isNotEmpty) ...<Widget>[
                    14.spaceH,
                    AppButton(
                      padding: EdgeInsets.zero,
                      height: 48.h,
                      backgroundColor: const Color(0xFFE06547),
                      borderColor: const Color(0xFFE06547),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.recordVaccinationBtn,
                        'Record vaccination',
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _openRecordDoseModal(
                          context,
                          cubit,
                          stage: stage,
                          item: stage.items.first,
                        );
                      },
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

  Future<void> _openRecordDoseModal(
    BuildContext context,
    CareTimelineCubit cubit, {
    required ChildCareEventModel stage,
    required RoutineVaccineItemModel item,
  }) async {
    _RecordModalChoice choice = _RecordModalChoice.doseReceived;
    final VaccineDoseStatus existingStatus = stage.doseStatusFor(item.doseId);
    if (existingStatus == VaccineDoseStatus.unknown &&
        stage.visitStatus == StageVisitStatus.booked) {
      choice = _RecordModalChoice.appointmentScheduled;
    }

    DateTime? selectedDate = choice == _RecordModalChoice.appointmentScheduled
        ? (stage.doseFollowupDates[item.doseId] ??
              stage.confirmedAppointmentAt ??
              DateTime.now().add(const Duration(days: 7)))
        : (stage.doseGivenAt[item.doseId] ?? DateTime.now());

    final String? confirmedClinicName = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return TextControllerScope(
          initialTexts: <String>[
            CareTimelineCubit.stripClinicPrefix(stage.notes),
          ],
          builder: (BuildContext scopeCtx, List<TextEditingController> controllers) {
            final TextEditingController clinicCtrl = controllers.first;
            return StatefulBuilder(
              builder: (BuildContext sbContext, void Function(void Function()) setModalState) {
                final bool needsDate = choice != _RecordModalChoice.notSure;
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
                                      AppLocale.tr(
                                        sbContext,
                                        LocaleKeys.recordVaccinationBtn,
                                        'Record vaccination',
                                      ).appText(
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
                            10.spaceH,
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(14.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFAF8F6),
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: const Color(0xFFEBE4DD),
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.vaccines_rounded,
                                    size: 20.sp,
                                    color: secondaryColor,
                                  ),
                                  10.spaceW,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        AppLocale.localizeVaccineName(
                                          item.doseId,
                                          item.displayName,
                                        ).appText(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: darkBlue,
                                          textAlign: TextAlign.start,
                                        ),
                                        AppLocale.localizeCareStageLabel(
                                          stage.resolvedStageId,
                                          stage.displayLabel,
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
                            ),
                            16.spaceH,
                            AppLocale.tr(
                              sbContext,
                              LocaleKeys.vaccinationStatusLabel,
                              'Vaccination status',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                            ),
                            8.spaceH,
                            _StatusRadioTile(
                              label: AppLocale.tr(
                                sbContext,
                                LocaleKeys.doseReceivedOption,
                                'Dose received',
                              ),
                              selected:
                                  choice == _RecordModalChoice.doseReceived,
                              onTap: () => setModalState(() {
                                choice = _RecordModalChoice.doseReceived;
                                selectedDate ??= DateTime.now();
                              }),
                            ),
                            8.spaceH,
                            _StatusRadioTile(
                              label: AppLocale.tr(
                                sbContext,
                                LocaleKeys.appointmentScheduledOption,
                                'Appointment scheduled',
                              ),
                              selected:
                                  choice ==
                                  _RecordModalChoice.appointmentScheduled,
                              onTap: () => setModalState(() {
                                choice =
                                    _RecordModalChoice.appointmentScheduled;
                                selectedDate = DateTime.now().add(
                                  const Duration(days: 7),
                                );
                              }),
                            ),
                            8.spaceH,
                            _StatusRadioTile(
                              label: AppLocale.tr(
                                sbContext,
                                LocaleKeys.notSureOption,
                                'Not sure',
                              ),
                              selected: choice == _RecordModalChoice.notSure,
                              onTap: () => setModalState(() {
                                choice = _RecordModalChoice.notSure;
                                selectedDate = null;
                              }),
                            ),
                            if (needsDate) ...<Widget>[
                              14.spaceH,
                              (choice == _RecordModalChoice.doseReceived
                                      ? AppLocale.tr(
                                          sbContext,
                                          LocaleKeys.dateReceivedLabel,
                                          'Date received',
                                        )
                                      : AppLocale.tr(
                                          sbContext,
                                          LocaleKeys.appointmentDateLabel,
                                          'Appointment date',
                                        ))
                                  .appText(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: darkBlue,
                                  ),
                              8.spaceH,
                              InkWell(
                                borderRadius: BorderRadius.circular(14.r),
                                onTap: () async {
                                  final DateTime now = DateTime.now();
                                  final DateTime today = DateTime(
                                    now.year,
                                    now.month,
                                    now.day,
                                  );
                                  final DateTime firstDate =
                                      choice == _RecordModalChoice.doseReceived
                                      ? today.subtract(
                                          const Duration(days: 1825),
                                        )
                                      : today;
                                  final DateTime lastDate =
                                      choice == _RecordModalChoice.doseReceived
                                      ? today
                                      : today.add(const Duration(days: 365));
                                  final DateTime? picked = await showDatePicker(
                                    context: sbContext,
                                    initialDate: clampPickerDate(
                                      selectedDate ?? today,
                                      firstDate,
                                      lastDate,
                                    ),
                                    firstDate: firstDate,
                                    lastDate: lastDate,
                                  );
                                  if (picked != null) {
                                    setModalState(() => selectedDate = picked);
                                  }
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 13.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFAF8F6),
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                      color: const Color(0xFFE6DFD8),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      (selectedDate != null
                                              ? AppLocale.formatDate(
                                                  selectedDate!,
                                                  'd MMM yyyy',
                                                  context: sbContext,
                                                )
                                              : AppLocale.tr(
                                                  sbContext,
                                                  LocaleKeys.selectDateLabel,
                                                  'Select date',
                                                ))
                                          .appText(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: darkBlue,
                                          ),
                                      Icon(
                                        Icons.calendar_today_outlined,
                                        size: 18.sp,
                                        color: secondaryColor,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ] else ...<Widget>[
                              14.spaceH,
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(12.w),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF4DC),
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                                child:
                                    AppLocale.tr(
                                      sbContext,
                                      LocaleKeys
                                          .uncertainDosesConfirmPediatricianDesc,
                                      'If doses or dates are uncertain, confirm the schedule with your pediatrician rather than catching up automatically.',
                                    ).appText(
                                      fontSize: 12.5,
                                      color: const Color(0xFF6B5325),
                                      textAlign: TextAlign.start,
                                      height: 1.35,
                                    ),
                              ),
                            ],
                            14.spaceH,
                            AppLocale.tr(
                              sbContext,
                              LocaleKeys.clinicNameOptionalLabel,
                              'Clinic name (optional)',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                            ),
                            6.spaceH,
                            TextField(
                              controller: clinicCtrl,
                              decoration: InputDecoration(
                                hintText: AppLocale.tr(
                                  sbContext,
                                  LocaleKeys.enterClinicNameHint,
                                  'Enter clinic name',
                                ),
                                filled: true,
                                fillColor: const Color(0xFFFAF8F6),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE6DFD8),
                                  ),
                                ),
                              ),
                            ),
                            12.spaceH,
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(12.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F1FC),
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              child:
                                  AppLocale.tr(
                                    sbContext,
                                    LocaleKeys.vaccinationConfirmNote,
                                    'Only mark a dose as received when confirmed by your vaccination card or clinician.',
                                  ).appText(
                                    fontSize: 12,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                            18.spaceH,
                            AppButton(
                              padding: EdgeInsets.zero,
                              height: 48.h,
                              backgroundColor: const Color(0xFFE06547),
                              borderColor: const Color(0xFFE06547),
                              title: AppLocale.tr(
                                sbContext,
                                LocaleKeys.saveRecordBtn,
                                'Save record',
                              ),
                              onTap: () {
                                if (choice == _RecordModalChoice.doseReceived &&
                                    selectedDate != null &&
                                    selectedDate!.isAfter(DateTime.now())) {
                                  showSnackBar(
                                    message: AppLocale.tr(
                                      sbContext,
                                      LocaleKeys.receivedDoseDateFutureError,
                                      'Received dose date cannot be in the future.',
                                    ),
                                    type: SnackBarType.ERROR,
                                  );
                                  return;
                                }
                                Navigator.of(
                                  sheetContext,
                                ).pop(clinicCtrl.text.trim());
                              },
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

    if (confirmedClinicName != null && mounted) {
      await cubit.recordSingleDose(
        stageId: stage.resolvedStageId,
        doseId: item.doseId,
        status: choice == _RecordModalChoice.doseReceived
            ? VaccineDoseStatus.given
            : VaccineDoseStatus.unknown,
        givenAt: choice == _RecordModalChoice.doseReceived
            ? selectedDate
            : null,
        appointmentDate: choice == _RecordModalChoice.appointmentScheduled
            ? selectedDate
            : null,
        clinicName: confirmedClinicName,
      );
    }
  }

  Future<void> _shareDigitalCard(
    String childName,
    List<ChildCareEventModel> events,
  ) async {
    final List<String> lines = <String>[
      AppLocale.tr(
        context,
        LocaleKeys.digitalVaccinationCardHeader,
        "$childName’s Digital Vaccination Card (Parent-entered records):",
        namedArgs: <String, String>{'childName': childName},
      ),
    ];
    for (final ChildCareEventModel stage in events) {
      for (final RoutineVaccineItemModel item in stage.items) {
        final VaccineDoseStatus st = stage.doseStatusFor(item.doseId);
        if (st == VaccineDoseStatus.given) {
          final DateTime? dt = stage.doseGivenAt[item.doseId];
          final String dtLabel = dt != null
              ? AppLocale.tr(
                  context,
                  LocaleKeys.receivedDateBullet,
                  ' · Received {date}',
                  namedArgs: <String, String>{
                    'date': AppLocale.formatDate(
                      dt,
                      'd MMM yyyy',
                      context: context,
                    ),
                  },
                )
              : AppLocale.tr(
                  context,
                  LocaleKeys.doseReceivedBulletSuffix,
                  ' · Dose received',
                );
          final String localizedVaccine = AppLocale.localizeVaccineName(
            item.doseId,
            item.displayName,
          );
          final String localizedStage = AppLocale.localizeCareStageLabel(
            stage.resolvedStageId,
            stage.displayLabel,
          );
          lines.add('• $localizedVaccine ($localizedStage)$dtLabel');
        }
      }
    }
    if (lines.length == 1) {
      lines.add(
        AppLocale.tr(
          context,
          LocaleKeys.noDosesMarkedReceivedYet,
          'No doses marked received yet.',
        ),
      );
    }
    lines.add(
      AppLocale.tr(
        context,
        LocaleKeys.generatedByParentConfirmPediatricianNote,
        'Generated on request by parent. Confirm records with your pediatrician.',
      ),
    );
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: lines.join('\n'),
          subject: AppLocale.tr(
            context,
            LocaleKeys.childVaccinationCardSubject,
            '$childName Vaccination Card',
            namedArgs: <String, String>{'childName': childName},
          ),
        ),
      );
    } catch (_) {}
  }

  void _showDigitalCardDialog(
    BuildContext context,
    String childName,
    List<ChildCareEventModel> events,
  ) {
    final List<({RoutineVaccineItemModel item, String stage, DateTime? date})>
    givenDoses =
        <({RoutineVaccineItemModel item, String stage, DateTime? date})>[];
    for (final ChildCareEventModel stage in events) {
      for (final RoutineVaccineItemModel item in stage.items) {
        if (stage.doseStatusFor(item.doseId) == VaccineDoseStatus.given) {
          givenDoses.add((
            item: item,
            stage: AppLocale.localizeCareStageLabel(
              stage.resolvedStageId,
              stage.displayLabel,
            ),
            date: stage.doseGivenAt[item.doseId],
          ));
        }
      }
    }

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22.r),
          ),
          title: AppLocale.tr(
            context,
            LocaleKeys.childDigitalCardTitle,
            '$childName’s digital card',
            namedArgs: <String, String>{'childName': childName},
          ).appText(fontSize: 20, fraunces: true, color: darkBlue),
          content: SizedBox(
            width: double.maxFinite,
            child: givenDoses.isEmpty
                ? AppLocale.tr(
                    context,
                    LocaleKeys.noConfirmedDosesEnteredYetDesc,
                    'No confirmed doses entered yet. Record confirmed doses from Schedule or My records.',
                  ).appText(
                    fontSize: 13.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: givenDoses.length,
                    itemBuilder: (BuildContext ctx, int idx) {
                      final ({
                        RoutineVaccineItemModel item,
                        String stage,
                        DateTime? date,
                      })
                      d = givenDoses[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.check_circle_outline_rounded,
                          color: greenColor,
                          size: 20.sp,
                        ),
                        title: Text(
                          AppLocale.localizeVaccineName(
                            d.item.doseId,
                            d.item.displayName,
                          ),
                        ),
                        subtitle: Text(
                          d.date != null
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.parentEnteredDateLabel,
                                  'Parent-entered · {date}',
                                  namedArgs: <String, String>{
                                    'date': AppLocale.formatDate(
                                      d.date!,
                                      'd MMM yyyy',
                                      context: context,
                                    ),
                                  },
                                )
                              : AppLocale.tr(
                                  context,
                                  LocaleKeys.parentEnteredBadge,
                                  'Parent-entered',
                                ),
                        ),
                      );
                    },
                  ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppLocale.tr(
                context,
                LocaleKeys.closeAction,
                'Close',
              ).appText(color: greyColor6),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _shareDigitalCard(childName, events);
              },
              child: AppLocale.tr(
                context,
                LocaleKeys.share,
                'Share',
              ).appText(color: secondaryColor, fontWeight: FontWeight.w700),
            ),
          ],
        );
      },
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
                    LocaleKeys.vaccinationRecordUpdatedSimpleToast,
                    'Vaccination record updated',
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
        final List<ChildCareEventModel> events =
            snap?.careEvents ?? const <ChildCareEventModel>[];
        final ChildModel? activeChild = preferences.getChildModel();
        final String trimmedChild = activeChild?.childName?.trim() ?? '';
        final String childName = state.childName.isNotEmpty
            ? state.childName
            : (trimmedChild.isNotEmpty
                  ? trimmedChild
                  : AppLocale.tr(
                      context,
                      LocaleKeys.preOpdChildFallback,
                      'Child',
                    ));
        final String ageSubtitle = AgeUtils.childAgeSubtitle(activeChild);
        final ClinicPartnerModel? clinic = snap?.clinicPartner;
        final bool hasActiveCarePass =
            snap != null &&
            snap.isLinkedToClinic &&
            clinic != null &&
            snap.carePass.hasFullProgramAccess();

        final ChildCareEventModel? nextStage = _nextOpenStage(events);

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      InkWell(
                        borderRadius: BorderRadius.circular(24.r),
                        onTap: () => AppBackButton.popOrHome(context),
                        child: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: darkBlue,
                            size: 20.sp,
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(24.r),
                        onTap: () => context.push(RoutePaths.notifications),
                        child: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Icon(
                            Icons.notifications_none_rounded,
                            color: const Color(0xFFD96443),
                            size: 20.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  14.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.vaccinationTitle,
                    'Vaccination',
                  ).appText(
                    fontSize: 30,
                    fraunces: true,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.vaccinationHeroSubtitle,
                    'Little steps towards lifelong protection.',
                  ).appText(
                    fontSize: 13.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                  12.spaceH,
                  GestureDetector(
                    onTap: () async {
                      await showChildSwitcherSheet(context);
                      if (context.mounted) {
                        cubit.init();
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          CircleAvatar(
                            radius: 12.r,
                            backgroundColor: const Color(0xFFF6C65B),
                            child: Icon(
                              Icons.person,
                              size: 14.sp,
                              color: Colors.white,
                            ),
                          ),
                          8.spaceW,
                          Flexible(
                            child: childName.appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (ageSubtitle.isNotEmpty) ...<Widget>[
                            6.spaceW,
                            '|'.appText(fontSize: 13, color: greyColor4),
                            6.spaceW,
                            Flexible(
                              child: ageSubtitle.appText(
                                fontSize: 13,
                                color: greyColor6,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          4.spaceW,
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16.sp,
                            color: greyColor6,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!cubit.canViewVaccination) ...<Widget>[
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
                            LocaleKeys.vaccinationRestrictedPrivacy,
                            'Vaccination records are restricted by parent privacy settings.',
                          ).appText(
                            fontSize: 14,
                            color: greyColor6,
                            height: 1.4,
                            textAlign: TextAlign.start,
                          ),
                    ),
                  ] else ...<Widget>[
                    if (_selectedTab == 0 && nextStage != null) ...<Widget>[
                      16.spaceH,
                      _buildNextVisitHeroCard(
                        context: context,
                        cubit: cubit,
                        stage: nextStage,
                        hasActiveCarePass: hasActiveCarePass,
                        clinic: clinic,
                      ),
                    ],
                    16.spaceH,
                    Container(
                      padding: EdgeInsets.all(4.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: _SegmentButton(
                              label: AppLocale.tr(
                                context,
                                LocaleKeys.scheduleTab,
                                'Schedule',
                              ),
                              selected: _selectedTab == 0,
                              onTap: () => setState(() => _selectedTab = 0),
                            ),
                          ),
                          Expanded(
                            child: _SegmentButton(
                              label: AppLocale.tr(
                                context,
                                LocaleKeys.myRecordsTab,
                                'My records',
                              ),
                              selected: _selectedTab == 1,
                              onTap: () => setState(() => _selectedTab = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    18.spaceH,
                    if (snap == null)
                      const Center(child: AppLoadingIndicator())
                    else if (_selectedTab == 0)
                      _buildScheduleTab(
                        context,
                        cubit,
                        childName,
                        events,
                        nextStage,
                      )
                    else
                      _buildMyRecordsTab(context, cubit, childName, events),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNextVisitHeroCard({
    required BuildContext context,
    required CareTimelineCubit cubit,
    required ChildCareEventModel stage,
    required bool hasActiveCarePass,
    required ClinicPartnerModel? clinic,
  }) {
    final DateTime? targetDate =
        stage.effectiveConfirmedAppointment ?? stage.recommendedWindowStart;
    final String bigDateText = targetDate != null
        ? AppLocale.formatDate(targetDate, 'd MMMM', context: context)
        : AppLocale.localizeCareStageLabel(
            stage.resolvedStageId,
            stage.displayLabel,
          );
    final String yearStatusText = targetDate != null
        ? (stage.effectiveConfirmedAppointment != null
              ? AppLocale.tr(
                  context,
                  LocaleKeys.yearPlannedVisit,
                  '{year} · Planned visit',
                  namedArgs: <String, String>{
                    'year': AppLocale.formatDate(
                      targetDate,
                      'yyyy',
                      context: context,
                    ),
                  },
                )
              : AppLocale.tr(
                  context,
                  LocaleKeys.yearExpectedStageWindow,
                  '{year} · Expected stage window',
                  namedArgs: <String, String>{
                    'year': AppLocale.formatDate(
                      targetDate,
                      'yyyy',
                      context: context,
                    ),
                  },
                ))
        : AppLocale.tr(
            context,
            LocaleKeys.routineIndiaUipScheduleTitle,
            'Routine India UIP schedule',
          );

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
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.nextVaccinationVisitLabel,
                            'Next vaccination visit',
                          ).appText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF7D5A00),
                          ),
                    ),
                    10.spaceH,
                    bigDateText.appText(
                      fontSize: 26,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    2.spaceH,
                    yearStatusText.appText(
                      fontSize: 13,
                      color: const Color(0xFF6B5924),
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              if (targetDate != null)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Column(
                    children: <Widget>[
                      AppLocale.formatDate(
                        targetDate,
                        'MMM',
                        context: context,
                      ).toUpperCase().appText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF9E6200),
                      ),
                      AppLocale.formatDate(
                        targetDate,
                        'd',
                        context: context,
                      ).appText(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: darkBlue,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          12.spaceH,
          const Divider(height: 1, color: Color(0xFFEBD792)),
          10.spaceH,
          AppLocale.localizeCareStageLabel(
            stage.resolvedStageId,
            stage.displayLabel,
          ).appText(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          2.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.reviewUpcomingDosesPediatricianSub,
            'Review upcoming doses with your pediatrician.',
          ).appText(
            fontSize: 13,
            color: const Color(0xFF6B5924),
            textAlign: TextAlign.start,
          ),
          if (hasActiveCarePass && clinic != null) ...<Widget>[
            12.spaceH,
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.local_hospital_rounded,
                    color: greenColor,
                    size: 18.sp,
                  ),
                  10.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        clinic.name.appText(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        if (clinic.location.isNotEmpty)
                          AppLocale.tr(
                            context,
                            LocaleKeys.clinicLocationCarePassSub,
                            '${clinic.location} · Care Pass',
                            namedArgs: <String, String>{
                              'location': clinic.location,
                            },
                          ).appText(
                            fontSize: 12,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            12.spaceH,
            AppButton(
              padding: EdgeInsets.zero,
              height: 46.h,
              backgroundColor: const Color(0xFFE06547),
              borderColor: const Color(0xFFE06547),
              title: AppLocale.tr(
                context,
                LocaleKeys.bookClinicVisitBtn,
                'Book clinic visit',
              ),
              onTap: cubit.openClinicBooking,
            ),
            8.spaceH,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          _openStageDosesSheet(context, cubit, stage),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.viewUpcomingVaccinesLink,
                            'View upcoming vaccines  ›',
                          ).appText(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                    ),
                  ),
                ),
                8.spaceW,
                Builder(
                  builder: (BuildContext badgeContext) {
                    final Map<String, dynamic>? rawNotifPrefs = preferences
                        .getNotificationPreferences();
                    final NotificationPreferencesModel notifPrefs =
                        rawNotifPrefs != null
                        ? NotificationPreferencesModel.fromJson(rawNotifPrefs)
                        : NotificationPreferencesModel.defaultPreferences();
                    final bool reminderActive =
                        (preferences.getUserModel()?.isNotification ?? true) &&
                        notifPrefs.carePartnerReminders &&
                        stage.recommendedWindowStart != null;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12.r),
                      onTap: () => badgeContext.push(RoutePaths.notifications),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            reminderActive
                                ? Icons.notifications_none_rounded
                                : Icons.notifications_off_outlined,
                            size: 15.sp,
                            color: reminderActive
                                ? const Color(0xFF6B5924)
                                : greyColor6,
                          ),
                          4.spaceW,
                          (reminderActive
                                  ? AppLocale.tr(
                                      badgeContext,
                                      LocaleKeys.reminderOnBadge,
                                      'Reminder on',
                                    )
                                  : AppLocale.tr(
                                      badgeContext,
                                      LocaleKeys.remindersPausedLabel,
                                      'Reminders paused',
                                    ))
                              .appText(
                                fontSize: 12.5,
                                color: reminderActive
                                    ? const Color(0xFF6B5924)
                                    : greyColor6,
                              ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ] else ...<Widget>[
            14.spaceH,
            AppButton(
              padding: EdgeInsets.zero,
              height: 46.h,
              backgroundColor: const Color(0xFFE06547),
              borderColor: const Color(0xFFE06547),
              title: AppLocale.tr(
                context,
                LocaleKeys.viewUpcomingVaccinesBtn,
                'View upcoming vaccines',
              ),
              onTap: () => _openStageDosesSheet(context, cubit, stage),
            ),
            8.spaceH,
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 15.sp,
                    color: const Color(0xFF6B5924),
                  ),
                  4.spaceW,
                  AppLocale.tr(
                    context,
                    LocaleKeys.reminderEnabledLabel,
                    'Reminder enabled',
                  ).appText(fontSize: 12.5, color: const Color(0xFF6B5924)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScheduleTab(
    BuildContext context,
    CareTimelineCubit cubit,
    String childName,
    List<ChildCareEventModel> events,
    ChildCareEventModel? nextStage,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppLocale.tr(
          context,
          LocaleKeys.vaccinationScheduleTitle,
          'Vaccination schedule',
        ).appText(
          fontSize: 20,
          fraunces: true,
          color: darkBlue,
          textAlign: TextAlign.start,
        ),
        2.spaceH,
        AppLocale.tr(
          context,
          LocaleKeys.ageBasedVaccinationHistoryTitle,
          'Age-based vaccination history',
        ).appText(fontSize: 13, color: greyColor6, textAlign: TextAlign.start),
        12.spaceH,
        if (events.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: const Color(0xFFF0E9E2)),
            ),
            child:
                AppLocale.tr(
                  context,
                  LocaleKeys.addDobForIndiaUipScheduleDesc,
                  "Add your child's date of birth in their profile to view the age-based India UIP vaccination schedule.",
                ).appText(
                  fontSize: 13.5,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
          )
        else
          ...events.map((ChildCareEventModel stage) {
            final bool isComplete = stage.isFullyDone;
            final bool isHighlighted =
                !isComplete &&
                nextStage?.resolvedStageId == stage.resolvedStageId;
            return InkWell(
              borderRadius: BorderRadius.circular(18.r),
              onTap: () => _openStageDosesSheet(context, cubit, stage),
              child: Container(
                margin: EdgeInsets.only(bottom: 10.h),
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: isHighlighted ? const Color(0xFFFFF8DF) : Colors.white,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(
                    color: isHighlighted
                        ? const Color(0xFFE7BD4B)
                        : const Color(0xFFF0E9E2),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: BoxDecoration(
                        color: isComplete
                            ? const Color(0xFFEAF7EF)
                            : isHighlighted
                            ? const Color(0xFFFFEBB3)
                            : const Color(0xFFF5F3F1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isComplete
                            ? Icons.check_circle_outline_rounded
                            : Icons.calendar_today_outlined,
                        size: 17.sp,
                        color: isComplete
                            ? greenColor
                            : isHighlighted
                            ? const Color(0xFF9E6200)
                            : greyColor6,
                      ),
                    ),
                    12.spaceW,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          AppLocale.localizeCareStageLabel(
                            stage.resolvedStageId,
                            stage.displayLabel,
                          ).appText(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          2.spaceH,
                          (isComplete
                                  ? AppLocale.tr(
                                      context,
                                      LocaleKeys.recordsEnteredCountTitle,
                                      'Records entered',
                                    )
                                  : isHighlighted
                                  ? AppLocale.tr(
                                      context,
                                      LocaleKeys.reviewUpcomingDosesTitle,
                                      'Review upcoming doses',
                                    )
                                  : AppLocale.tr(
                                      context,
                                      LocaleKeys.dosesOpenToRecordSub,
                                      '${stage.items.length} ${stage.items.length == 1 ? 'dose' : 'doses'} · Open to record',
                                      namedArgs: <String, String>{
                                        'count': '${stage.items.length}',
                                        'unit': stage.items.length == 1
                                            ? AppLocale.tr(
                                                context,
                                                LocaleKeys.doseSingular,
                                                'dose',
                                              )
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys.dosesPlural,
                                                'doses',
                                              ),
                                      },
                                    ))
                              .appText(
                                fontSize: 12.5,
                                color: isComplete
                                    ? greenColor
                                    : const Color(0xFF9E6200),
                                textAlign: TextAlign.start,
                              ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: greyColor6,
                      size: 20.sp,
                    ),
                  ],
                ),
              ),
            );
          }),
        8.spaceH,
        InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: () => _showDigitalCardDialog(context, childName, events),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: const Color(0xFFEBE8FA),
              borderRadius: BorderRadius.circular(18.r),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.badge_outlined,
                    color: secondaryColor,
                    size: 19.sp,
                  ),
                ),
                12.spaceW,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppLocale.tr(
                        context,
                        LocaleKeys.digitalVaccinationCard,
                        'Digital vaccination card',
                      ).appText(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                      2.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.viewOrShareChildRecordsDesc,
                        "View or share your child's records",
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
        12.spaceH,
        AppLocale.tr(
          context,
          LocaleKeys.confirmVaccineTimingPediatricianSub,
          'Confirm vaccine timing and any missed doses with your pediatrician.',
        ).appText(fontSize: 12, color: greyColor6, textAlign: TextAlign.start),
        if (!MembershipRepo.instance.hasVaccinationTrackingAccess(
              cubit.state.snapshot,
            ) &&
            PilotFeatureFlags.instance.enablePaidSubscriptions) ...<Widget>[
          14.spaceH,
          GestureDetector(
            onTap: () => context.push(RoutePaths.membership),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F2FF),
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.workspace_premium_outlined,
                    color: secondaryColor,
                    size: 19.sp,
                  ),
                  10.spaceW,
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.vaccinationTrackingPlusNote,
                          'Vaccination tracking and reminders are included with LovingBrain Plus or an active Clinic Care Pass — upgrading never covers vaccine doses or clinic visits.',
                        ).appText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: secondaryColor,
                    size: 18.sp,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMyRecordsTab(
    BuildContext context,
    CareTimelineCubit cubit,
    String childName,
    List<ChildCareEventModel> events,
  ) {
    final List<
      ({
        ChildCareEventModel stage,
        RoutineVaccineItemModel item,
        VaccineDoseStatus status,
        DateTime? date,
        bool isScheduled,
      })
    >
    entries =
        <
          ({
            ChildCareEventModel stage,
            RoutineVaccineItemModel item,
            VaccineDoseStatus status,
            DateTime? date,
            bool isScheduled,
          })
        >[];

    for (final ChildCareEventModel stage in events) {
      for (final RoutineVaccineItemModel item in stage.items) {
        final VaccineDoseStatus st = stage.doseStatusFor(item.doseId);
        final DateTime? givenAt = stage.doseGivenAt[item.doseId];
        final DateTime? scheduledAt =
            stage.doseFollowupDates[item.doseId] ??
            (stage.visitStatus == StageVisitStatus.booked
                ? stage.confirmedAppointmentAt
                : null);
        final bool isScheduled =
            st != VaccineDoseStatus.given && scheduledAt != null;
        if (st == VaccineDoseStatus.given || isScheduled) {
          if (_recordsFilter == 'given' && st != VaccineDoseStatus.given) {
            continue;
          }
          if (_recordsFilter == 'scheduled' && !isScheduled) {
            continue;
          }
          entries.add((
            stage: stage,
            item: item,
            status: st,
            date: st == VaccineDoseStatus.given ? givenAt : scheduledAt,
            isScheduled: isScheduled,
          ));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: const Color(0xFFEBE8FA),
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppLocale.tr(
                context,
                LocaleKeys.digitalVaccinationCard,
                'Digital vaccination card',
              ).appText(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: secondaryColor,
                textAlign: TextAlign.start,
              ),
              6.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.childsRecordsTitle,
                '$childName’s records',
                namedArgs: <String, String>{'childName': childName},
              ).appText(
                fontSize: 22,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              4.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.keepVaccHistoryReadyForDoctorDesc,
                'Keep vaccination history ready for your next doctor visit.',
              ).appText(
                fontSize: 13,
                color: greyColor6,
                textAlign: TextAlign.start,
              ),
              14.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      height: 42.h,
                      backgroundColor: const Color(0xFF776DE2),
                      borderColor: const Color(0xFF776DE2),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.viewCardLink,
                        'View card  ›',
                      ),
                      onTap: () =>
                          _showDigitalCardDialog(context, childName, events),
                    ),
                  ),
                  10.spaceW,
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      height: 42.h,
                      backgroundColor: Colors.white,
                      borderColor: const Color(0xFFDAD3F7),
                      textColor: darkBlue,
                      title: AppLocale.tr(context, LocaleKeys.share, 'Share'),
                      onTap: () => _shareDigitalCard(childName, events),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        18.spaceH,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  AppLocale.tr(
                    context,
                    LocaleKeys.vaccinationHistoryTitle,
                    'Vaccination history',
                  ).appText(
                    fontSize: 20,
                    fraunces: true,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  AppLocale.tr(
                    context,
                    LocaleKeys.parentEnteredRecords,
                    'Parent-entered records',
                  ).appText(
                    fontSize: 12.5,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            if (events.isNotEmpty)
              TextButton(
                onPressed: () {
                  final List<ChildCareEventModel> withDoses = events
                      .where((ChildCareEventModel e) => e.items.isNotEmpty)
                      .toList();
                  if (withDoses.length <= 1) {
                    final ChildCareEventModel targetStage =
                        _nextOpenStage(events) ?? events.first;
                    if (targetStage.items.isNotEmpty) {
                      _openRecordDoseModal(
                        context,
                        cubit,
                        stage: targetStage,
                        item: targetStage.items.first,
                      );
                    } else {
                      _openStageDosesSheet(context, cubit, targetStage);
                    }
                    return;
                  }
                  showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24.r),
                      ),
                    ),
                    builder: (BuildContext pickerCtx) {
                      return SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          padding: EdgeInsets.all(20.w),
                          children: <Widget>[
                            AppLocale.tr(
                              context,
                              LocaleKeys.chooseVaccinationStageTitle,
                              'Choose vaccination stage',
                            ).appText(
                              fontSize: 19,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                            12.spaceH,
                            ...withDoses.map(
                              (ChildCareEventModel st) => ListTile(
                                title:
                                    AppLocale.localizeCareStageLabel(
                                      st.resolvedStageId,
                                      st.displayLabel,
                                    ).appText(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                                subtitle:
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.vaccinesCountSub,
                                      '${st.items.length} vaccines',
                                      namedArgs: <String, String>{
                                        'count': '${st.items.length}',
                                      },
                                    ).appText(
                                      fontSize: 12.5,
                                      color: greyColor6,
                                      textAlign: TextAlign.start,
                                    ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.of(pickerCtx).pop();
                                  _openStageDosesSheet(context, cubit, st);
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.addRecordPlusBtn,
                      '+ Add record',
                    ).appText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF776DE2),
                    ),
              ),
          ],
        ),
        10.spaceH,
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _recordsFilter,
              isExpanded: true,
              items: <DropdownMenuItem<String>>[
                DropdownMenuItem<String>(
                  value: 'all',
                  child: Text(
                    AppLocale.tr(
                      context,
                      LocaleKeys.allRecordsFilter,
                      'All records',
                    ),
                  ),
                ),
                DropdownMenuItem<String>(
                  value: 'given',
                  child: Text(
                    AppLocale.tr(
                      context,
                      LocaleKeys.doseReceivedOption,
                      'Dose received',
                    ),
                  ),
                ),
                DropdownMenuItem<String>(
                  value: 'scheduled',
                  child: Text(
                    AppLocale.tr(
                      context,
                      LocaleKeys.appointmentScheduledOption,
                      'Appointment scheduled',
                    ),
                  ),
                ),
              ],
              onChanged: (String? val) {
                if (val != null) {
                  setState(() => _recordsFilter = val);
                }
              },
            ),
          ),
        ),
        12.spaceH,
        if (entries.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: const Color(0xFFF0E9E2)),
            ),
            child:
                AppLocale.tr(
                  context,
                  LocaleKeys.noVaccinationRecordsSavedUnderFilter,
                  'No vaccination records saved under this filter yet.',
                ).appText(
                  fontSize: 13.5,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
          )
        else
          ...entries.map((entry) {
            final String subtitle = entry.status == VaccineDoseStatus.given
                ? (entry.date != null
                      ? AppLocale.tr(
                          context,
                          LocaleKeys.receivedDateLabel,
                          'Received · {date}',
                          namedArgs: <String, String>{
                            'date': AppLocale.formatDate(
                              entry.date!,
                              'd MMM yyyy',
                              context: context,
                            ),
                          },
                        )
                      : AppLocale.tr(
                          context,
                          LocaleKeys.doseReceivedOption,
                          'Dose received',
                        ))
                : (entry.date != null
                      ? AppLocale.tr(
                          context,
                          LocaleKeys.scheduledDateLabel,
                          'Scheduled · {date}',
                          namedArgs: <String, String>{
                            'date': AppLocale.formatDate(
                              entry.date!,
                              'd MMM yyyy',
                              context: context,
                            ),
                          },
                        )
                      : AppLocale.tr(
                          context,
                          LocaleKeys.appointmentScheduledOption,
                          'Appointment scheduled',
                        ));
            return Container(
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
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: entry.status == VaccineDoseStatus.given
                          ? const Color(0xFFEAF7EF)
                          : const Color(0xFFFFF4DC),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      entry.status == VaccineDoseStatus.given
                          ? Icons.check_circle_outline_rounded
                          : Icons.event_available_rounded,
                      size: 18.sp,
                      color: entry.status == VaccineDoseStatus.given
                          ? greenColor
                          : const Color(0xFF9E6200),
                    ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.localizeVaccineName(
                          entry.item.doseId,
                          entry.item.displayName,
                        ).appText(
                          fontSize: 15,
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
                  TextButton(
                    onPressed: () => _openRecordDoseModal(
                      context,
                      cubit,
                      stage: entry.stage,
                      item: entry.item,
                    ),
                    child: AppLocale.tr(context, LocaleKeys.edit, 'Edit')
                        .appText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF776DE2),
                        ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE6E2FA) : Colors.transparent,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Center(
          child: label.appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? const Color(0xFF5D53D0) : greyColor6,
          ),
        ),
      ),
    );
  }
}

class _StatusRadioTile extends StatelessWidget {
  const _StatusRadioTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF3F1FC) : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? secondaryColor : const Color(0xFFE6DFD8),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? secondaryColor : greyColor6,
              size: 20.sp,
            ),
            10.spaceW,
            Expanded(
              child: label.appText(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
