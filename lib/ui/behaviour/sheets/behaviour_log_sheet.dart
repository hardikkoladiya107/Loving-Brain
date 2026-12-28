import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/behaviour/bloc/behaviour_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Quick Log Difficult Moment modal matching Mockup 10 Screen 1.
Future<bool> showBehaviourLogSheet(
  BuildContext context, {
  TantrumLogModel? existingLog,
}) async {
  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) =>
        _BehaviourLogSheet(existingLog: existingLog),
  );
  if (saved == true && context.mounted) {
    try {
      context.read<TodayCubit>().init();
    } catch (_) {}
  }
  return saved == true;
}

class _BehaviourLogSheet extends StatefulWidget {
  const _BehaviourLogSheet({this.existingLog});

  final TantrumLogModel? existingLog;

  @override
  State<_BehaviourLogSheet> createState() => _BehaviourLogSheetState();
}

class _BehaviourLogSheetState extends State<_BehaviourLogSheet> {
  static const List<String> _beforeOptions = <String>[
    'Tired',
    'Hungry',
    'Change in routine',
    'Wanted something',
    'Not sure',
  ];

  static const List<String> _helpedOptions = <String>[
    'Holding close',
    'Quiet space',
    'Distraction',
    'Giving time',
    'Nothing yet',
  ];

  late DateTime _timestamp;
  late List<String> _selectedBefore;
  String _selectedHelped = '';
  bool _showNoteField = false;
  late final TextEditingController _noteCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final TantrumLogModel? existing = widget.existingLog;
    if (existing != null) {
      _timestamp = existing.timestamp;
      _selectedBefore = List<String>.from(existing.triggers);
      _selectedHelped = existing.whatHelped;
      _noteCtrl = TextEditingController(text: existing.whatHappened);
      _showNoteField = existing.whatHappened.trim().isNotEmpty;
    } else {
      _timestamp = DateTime.now();
      _selectedBefore = <String>[];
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
    setState(() => _isSaving = true);

    final String note = _noteCtrl.text.trim();
    final String localizedBefore = _selectedBefore
        .map(TantrumLogModel.localizeTrigger)
        .join(', ');
    final String displaySummary = note.isNotEmpty
        ? note
        : (_selectedBefore.isNotEmpty
              ? AppLocale.trStatic(
                  LocaleKeys.difficultMomentWithBefore,
                  'Difficult moment · $localizedBefore',
                  namedArgs: <String, String>{'before': localizedBefore},
                )
              : AppLocale.trStatic(
                  LocaleKeys.difficultMomentLabel,
                  'Difficult moment',
                ));

    final TantrumLogModel model = TantrumLogModel(
      id: widget.existingLog?.id,
      ref: widget.existingLog?.ref,
      whatHappened: displaySummary,
      time: DateFormat('hh:mm a').format(_timestamp),
      timestamp: _timestamp,
      intensity: widget.existingLog?.intensity ?? 0.5,
      triggers: List<String>.from(_selectedBefore),
      whatHelped: _selectedHelped,
      caregiverName: widget.existingLog?.caregiverName ?? '',
      userId: widget.existingLog?.userId,
      childId: widget.existingLog?.childId,
      createdAt: widget.existingLog?.createdAt ?? DateTime.now(),
    );

    final bool ok = await context.read<BehaviourCubit>().saveBehaviourLog(
      model,
    );
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    if (ok) {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.behaviourMomentSaved,
          'Behaviour moment saved',
        ),
        type: SnackBarType.SUCCESS,
      );
      Navigator.of(context).pop(true);
    } else {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.unableSaveBehaviourError,
          'Unable to save behaviour update.',
        ),
        type: SnackBarType.ERROR,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          widget.existingLog != null
                              ? LocaleKeys.editMomentTitle
                              : LocaleKeys.logDifficultMomentTitle,
                          widget.existingLog != null
                              ? 'Edit moment'
                              : 'Log a difficult moment',
                        ).appText(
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
              12.spaceH,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.whatNoticeBeforeLabel,
                          'What did you notice before?',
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
              10.spaceH,
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _beforeOptions.map((String item) {
                  final bool selected = _selectedBefore.contains(item);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedBefore.remove(item);
                        } else {
                          _selectedBefore.add(item);
                        }
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 9.h,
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
                      child: TantrumLogModel.localizeTrigger(item).appText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? secondaryColor : darkBlue,
                      ),
                    ),
                  );
                }).toList(),
              ),
              16.spaceH,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.whatHelpedLabel,
                          'What helped?',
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
              10.spaceH,
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _helpedOptions.map((String item) {
                  final bool selected = _selectedHelped == item;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedHelped = selected ? '' : item);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 9.h,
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
                      child: TantrumLogModel.localizeWhatHelped(item).appText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? secondaryColor : darkBlue,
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
                  decoration: InputDecoration(
                    hintText: AppLocale.tr(
                      context,
                      LocaleKeys.quickNoteWhatHappenedHint,
                      'Add a quick note about what happened...',
                    ),
                    filled: true,
                    fillColor: const Color(0xFFFAF8F6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                    ),
                  ),
                ),
              20.spaceH,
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
                        LocaleKeys.saveMomentBtn,
                        'Save moment',
                      ),
                onTap: _save,
              ),
              8.spaceH,
              Center(
                child: AppLocale.tr(
                  context,
                  LocaleKeys.noRightOrWrongNote,
                  'No right or wrong answers.',
                ).appText(fontSize: 12, color: greyColor6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
