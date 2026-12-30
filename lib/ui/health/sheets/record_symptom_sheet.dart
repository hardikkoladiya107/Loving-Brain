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
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/ui/health/bloc/health_cubit.dart';
import 'package:loving_brain/ui/safety_concern/safety_concern_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

/// Quick Symptom Update / Edit modal matching Mockup 8 Screen 2.
Future<bool> showRecordSymptomSheet(
  BuildContext context, {
  required String initialSymptom,
  HealthLogModel? existingLog,
}) async {
  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => _RecordSymptomSheet(
      initialSymptom: initialSymptom,
      existingLog: existingLog,
    ),
  );
  if (saved == true && context.mounted) {
    try {
      context.read<TodayCubit>().init();
    } catch (_) {}
  }
  return saved == true;
}

class _RecordSymptomSheet extends StatefulWidget {
  const _RecordSymptomSheet({required this.initialSymptom, this.existingLog});

  final String initialSymptom;
  final HealthLogModel? existingLog;

  @override
  State<_RecordSymptomSheet> createState() => _RecordSymptomSheetState();
}

class _RecordSymptomSheetState extends State<_RecordSymptomSheet> {
  static const List<String> _extraSymptoms = <String>[
    'Fever',
    'Cough',
    'Cold',
    'Vomiting',
    'Loose stools',
    'Teething',
    'Rash',
    'Medication',
    'Low appetite',
    'Breathing difficulty',
  ];

  late List<String> _selectedIssues;
  late DateTime _timestamp;
  double? _temperatureCelsius;
  String _onsetLabel = '';
  bool _showNoteField = false;
  late final TextEditingController _noteCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final HealthLogModel? existing = widget.existingLog;
    if (existing != null) {
      _selectedIssues = List<String>.from(existing.issues);
      if (_selectedIssues.isEmpty) {
        _selectedIssues = <String>[widget.initialSymptom];
      }
      _timestamp = existing.timestamp;
      _temperatureCelsius = existing.temperatureCelsius;
      _onsetLabel = existing.onsetLabel;
      _noteCtrl = TextEditingController(text: existing.notes);
      _showNoteField = existing.notes.trim().isNotEmpty;
    } else {
      _selectedIssues = <String>[
        if (widget.initialSymptom.trim().isNotEmpty &&
            widget.initialSymptom != 'Other')
          widget.initialSymptom,
      ];
      _timestamp = DateTime.now();
      _temperatureCelsius = widget.initialSymptom == 'Fever' ? 38.2 : null;
      _onsetLabel = 'Today';
      _noteCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTimestamp() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = now.subtract(const Duration(days: 60));
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(_timestamp, firstDate, now),
      firstDate: firstDate,
      lastDate: now,
    );
    if (pickedDate == null || !mounted) {
      return;
    }
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_timestamp),
    );
    if (pickedTime == null || !mounted) {
      return;
    }
    final DateTime combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() {
      _timestamp = combined.isAfter(DateTime.now()) ? DateTime.now() : combined;
    });
  }

  Future<void> _promptTemperature() async {
    final double? val = await showDialog<double>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: <String>[
            (_temperatureCelsius ?? 38.0).toStringAsFixed(1),
          ],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return AlertDialog(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.temperatureCelsiusTitle,
                    'Temperature (°C)',
                  ).appText(fontSize: 18, fraunces: true, color: darkBlue),
                  content: TextField(
                    controller: ctrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: AppLocale.tr(
                        context,
                        LocaleKeys.hintEg382,
                        'e.g. 38.2',
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, -1.0),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.clearAction,
                        'Clear',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.cancel,
                        'Cancel',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () {
                        final double? parsed = double.tryParse(
                          ctrl.text.trim(),
                        );
                        if (parsed == null || parsed < 34.0 || parsed > 43.0) {
                          showSnackBar(
                            message: AppLocale.tr(
                              context,
                              LocaleKeys.enterTemp34To43Error,
                              'Enter a temperature between 34.0°C and 43.0°C.',
                            ),
                            type: SnackBarType.ERROR,
                          );
                          return;
                        }
                        Navigator.pop(dialogContext, parsed);
                      },
                      child: AppLocale.tr(context, LocaleKeys.done, 'Done')
                          .appText(
                            color: secondaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                );
              },
        );
      },
    );
    if (val != null && mounted) {
      setState(() => _temperatureCelsius = val < 0 ? null : val);
    }
  }

  String _headerTitle() {
    if (widget.existingLog != null) {
      return AppLocale.tr(
        context,
        LocaleKeys.editHealthUpdateTitle,
        'Edit health update',
      );
    }
    final String primary = _selectedIssues.isNotEmpty
        ? _selectedIssues.first
        : widget.initialSymptom;
    if (primary.trim().isEmpty || primary == 'Other') {
      return AppLocale.tr(
        context,
        LocaleKeys.recordHealthUpdateTitle,
        'Record health update',
      );
    }
    final String localizedSymptom = HealthLogModel.localizeIssue(primary);
    return AppLocale.tr(
      context,
      LocaleKeys.recordSymptomDynamicTitle,
      'Record ${localizedSymptom.toLowerCase()}',
      namedArgs: <String, String>{'symptom': localizedSymptom.toLowerCase()},
    );
  }

  String _formattedTimestamp() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(
      _timestamp.year,
      _timestamp.month,
      _timestamp.day,
    );
    final String timeStr = AppLocale.formatDate(
      _timestamp,
      'h:mm a',
      context: context,
    );
    if (day == today) {
      return AppLocale.tr(
        context,
        LocaleKeys.todayDotTime,
        'Today · $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return AppLocale.tr(
        context,
        LocaleKeys.yesterdayDotTime,
        'Yesterday · $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    return '${AppLocale.formatDate(_timestamp, 'd MMM', context: context)} · $timeStr';
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }
    if (_selectedIssues.isEmpty) {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.selectAtLeastOneHealthObservation,
          'Please select at least one health observation',
        ),
        type: SnackBarType.ERROR,
      );
      return;
    }
    final List<String> issuesToSave = List<String>.from(_selectedIssues);

    setState(() => _isSaving = true);
    final HealthLogModel log = HealthLogModel(
      id: widget.existingLog?.id,
      ref: widget.existingLog?.ref,
      issues: issuesToSave,
      notes: _noteCtrl.text.trim(),
      timestamp: _timestamp,
      temperatureCelsius: issuesToSave.contains('Fever')
          ? _temperatureCelsius
          : null,
      onsetLabel: _onsetLabel,
      caregiverName: widget.existingLog?.caregiverName ?? '',
      userId: widget.existingLog?.userId,
      childId: widget.existingLog?.childId,
      createdAt: widget.existingLog?.createdAt ?? DateTime.now(),
    );

    final HealthCubit healthCubit = context.read<HealthCubit>();
    final bool ok = await healthCubit.saveHealthLog(log);
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    if (ok) {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.healthUpdateSaved,
          'Health update saved',
        ),
        type: SnackBarType.SUCCESS,
      );
      Navigator.of(context).pop(true);
    } else {
      String errMsg = AppLocale.tr(
        context,
        LocaleKeys.unableSaveHealthError,
        'Unable to save health update.',
      );
      final ApiResultStatus status = healthCubit.state.saveStatus;
      if (status is Error<dynamic>) {
        errMsg = status.error.toString().replaceAll('Exception: ', '');
      }
      showSnackBar(message: errMsg, type: SnackBarType.ERROR);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isFever = _selectedIssues.contains('Fever');
    final bool isUrgent = HealthCubit.isUrgentRedFlag(
      issues: _selectedIssues,
      temperatureCelsius: _temperatureCelsius,
      notes: _noteCtrl.text,
    );
    const List<String> onsetOptions = <String>[
      'Just now',
      'Today',
      'Yesterday',
      'Earlier',
    ];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0D9D2),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              12.spaceH,
              Row(
                children: <Widget>[
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFE9),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      isFever
                          ? Icons.thermostat_rounded
                          : Icons.medical_information_outlined,
                      size: 18.sp,
                      color: const Color(0xFFD96443),
                    ),
                  ),
                  10.spaceW,
                  Expanded(
                    child: _headerTitle().appText(
                      fontSize: 22,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(
                      Icons.close_rounded,
                      color: greyColor6,
                      size: 22.sp,
                    ),
                  ),
                ],
              ),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.access_time_rounded,
                    size: 15.sp,
                    color: greyColor6,
                  ),
                  6.spaceW,
                  Expanded(
                    child: _formattedTimestamp().appText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  8.spaceW,
                  TextButton(
                    onPressed: _pickTimestamp,
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.changeAction,
                          'Change',
                        ).appText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: secondaryColor,
                        ),
                  ),
                ],
              ),
              8.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.symptomsLabel,
                'Symptoms',
              ).appText(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              8.spaceH,
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _extraSymptoms.map((String s) {
                  final bool selected = _selectedIssues.contains(s);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedIssues.remove(s);
                        } else {
                          _selectedIssues.add(s);
                        }
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFEEEBFC)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: selected
                              ? secondaryColor
                              : const Color(0xFFE6DFD8),
                        ),
                      ),
                      child: HealthLogModel.localizeIssue(s).appText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? secondaryColor : darkBlue,
                      ),
                    ),
                  );
                }).toList(),
              ),
              12.spaceH,
              if (isFever) ...<Widget>[
                10.spaceH,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.temperatureLabel,
                            'Temperature',
                          ).appText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                    ),
                    8.spaceW,
                    if (_temperatureCelsius != null)
                      GestureDetector(
                        onTap: () => setState(() => _temperatureCelsius = null),
                        child: Padding(
                          padding: EdgeInsets.only(right: 10.w),
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.clearAction,
                                'Clear',
                              ).appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: secondaryColor,
                              ),
                        ),
                      ),
                    AppLocale.tr(
                      context,
                      LocaleKeys.optionalLabel,
                      'Optional',
                    ).appText(fontSize: 12, color: greyColor6),
                  ],
                ),
                8.spaceH,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FC),
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      _TempStepButton(
                        icon: Icons.remove_rounded,
                        onTap: () => setState(() {
                          final double base = _temperatureCelsius ?? 38.2;
                          _temperatureCelsius = double.parse(
                            (base - 0.1).clamp(35.0, 42.5).toStringAsFixed(1),
                          );
                        }),
                      ),
                      GestureDetector(
                        onTap: _promptTemperature,
                        child: Column(
                          children: <Widget>[
                            (_temperatureCelsius != null
                                    ? '${_temperatureCelsius!.toStringAsFixed(1)}°C'
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys.notSetLabel,
                                        'Not set',
                                      ))
                                .appText(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                ),
                            AppLocale.tr(
                              context,
                              LocaleKeys.tapToEditReading,
                              'Tap to edit reading',
                            ).appText(fontSize: 11.5, color: greyColor6),
                          ],
                        ),
                      ),
                      _TempStepButton(
                        icon: Icons.add_rounded,
                        onTap: () => setState(() {
                          final double base = _temperatureCelsius ?? 38.1;
                          _temperatureCelsius = double.parse(
                            (base + 0.1).clamp(35.0, 42.5).toStringAsFixed(1),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                14.spaceH,
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.whenDidItStartLabel,
                          'When did it start?',
                        ).appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                  ),
                  8.spaceW,
                  AppLocale.tr(
                    context,
                    LocaleKeys.optionalLabel,
                    'Optional',
                  ).appText(fontSize: 12, color: greyColor6),
                ],
              ),
              8.spaceH,
              Row(
                children: onsetOptions.map((String label) {
                  final bool selected = _onsetLabel == label;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: label == onsetOptions.last ? 0 : 6.w,
                      ),
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _onsetLabel = selected ? '' : label),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: 9.h,
                            horizontal: 4.w,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFEEEBFC)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: selected
                                  ? secondaryColor
                                  : const Color(0xFFE6DFD8),
                            ),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: HealthLogModel.localizeOnset(label)
                                  .appText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: selected ? secondaryColor : darkBlue,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              14.spaceH,
              if (!_showNoteField)
                InkWell(
                  borderRadius: BorderRadius.circular(14.r),
                  onTap: () => setState(() => _showNoteField = true),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF8F6),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: const Color(0xFFEBE4DD)),
                    ),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.addNoteOptionalBtn,
                          '+ Add note (optional)',
                        ).appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                  ),
                )
              else
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: AppLocale.tr(
                      context,
                      LocaleKeys.addDetailsPediatricianHint,
                      'Add details for your pediatrician...',
                    ),
                    filled: true,
                    fillColor: const Color(0xFFFAF8F6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                    ),
                  ),
                ),
              if (isUrgent) ...<Widget>[
                12.spaceH,
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEB),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: const Color(0xFFE58989)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppLocale.tr(
                        context,
                        LocaleKeys.seekImmediateMedicalCare,
                        'Seek immediate medical care',
                      ).appText(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFB71C1C),
                        textAlign: TextAlign.start,
                      ),
                      4.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.symptomNeedsClinicianNow,
                        'This symptom needs clinician evaluation right away. Do not rely on the app for emergency assessment.',
                      ).appText(
                        fontSize: 12.5,
                        color: const Color(0xFF7F1D1D),
                        height: 1.35,
                        textAlign: TextAlign.start,
                      ),
                      8.spaceH,
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop(false);
                          context.push(
                            RoutePaths.safetyConcern,
                            extra: <String, dynamic>{
                              'mode': SafetyConcernMode.acute,
                            },
                          );
                        },
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.getUrgentMedicalHelpArrow,
                              'Get urgent medical help →',
                            ).appText(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFB71C1C),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
              18.spaceH,
              AppButton(
                padding: EdgeInsets.zero,
                height: 50.h,
                backgroundColor: const Color(0xFF4F467A),
                borderColor: const Color(0xFF4F467A),
                title: _isSaving
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.savingLoading,
                        'Saving...',
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.saveUpdateBtn,
                        'Save update',
                      ),
                onTap: _save,
              ),
              8.spaceH,
              Center(
                child: AppLocale.tr(
                  context,
                  LocaleKeys.healthRecordDisclaimer,
                  'This is a record, not a medical assessment.',
                ).appText(fontSize: 12, color: greyColor6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TempStepButton extends StatelessWidget {
  const _TempStepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: onTap,
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: secondaryColor.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: secondaryColor, size: 18.sp),
      ),
    );
  }
}
