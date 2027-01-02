import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/other/v2_notification_scheduler.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_check_tile.dart';
import 'package:loving_brain/ui/widget/app_time_picker_dialog.dart';

/// Single-popup Add / Edit Sleep sheet matching Mockup 5 Screen 3:
/// - Toggle between `Nap` and `Night sleep`
/// - `Fell asleep at` (defaults to today; editable date/time)
/// - `Still sleeping` checkbox (hides `Woke up at` when active)
/// - `Woke up at` (validated to be after `Fell asleep at`)
Future<bool> showPhaseBAddSleepSheet(
  BuildContext context, {
  SleepLogModel? existingLog,
  bool defaultIsNap = true,
  @visibleForTesting DateTime Function()? nowProvider,
}) async {
  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => _AddSleepPopupSheet(
      existingLog: existingLog,
      defaultIsNap: defaultIsNap,
      nowProvider: nowProvider,
    ),
  );
  if (saved == true && context.mounted) {
    try {
      context.read<TodayCubit>().init();
    } catch (_) {}
  }
  return saved == true;
}

class _AddSleepPopupSheet extends StatefulWidget {
  const _AddSleepPopupSheet({
    this.existingLog,
    required this.defaultIsNap,
    this.nowProvider,
  });

  final SleepLogModel? existingLog;
  final bool defaultIsNap;
  final DateTime Function()? nowProvider;

  @override
  State<_AddSleepPopupSheet> createState() => _AddSleepPopupSheetState();
}

class _AddSleepPopupSheetState extends State<_AddSleepPopupSheet> {
  late bool _isNap;
  late DateTime _fellAsleepAt;
  late bool _isStillSleeping;
  late DateTime _wokeUpAt;
  bool _isNightWaking = false;
  int _sleepQualityIndex = -1;
  bool _isSaving = false;
  String _errorText = '';

  DateTime get _now => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    final SleepLogModel? existing = widget.existingLog;
    if (existing != null) {
      _isNap = existing.isNap;
      _fellAsleepAt = existing.bedTime;
      _isStillSleeping = existing.isStillSleeping;
      _wokeUpAt = existing.isStillSleeping ? _now : existing.wakeTime;
      _isNightWaking = existing.isNightWaking;
      _sleepQualityIndex = existing.sleepQualityIndex;
    } else {
      final DateTime now = _now;
      _isNap = widget.defaultIsNap;
      _isStillSleeping = false;
      _wokeUpAt = now;
      _fellAsleepAt = now.subtract(
        Duration(minutes: widget.defaultIsNap ? 30 : 480),
      );
    }
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final DateTime initial = isStart ? _fellAsleepAt : _wokeUpAt;
    final DateTime now = _now;
    final DateTime firstDate = now.subtract(const Duration(days: 30));
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(initial, firstDate, now),
      firstDate: firstDate,
      lastDate: now,
      currentDate: now,
      builder: (BuildContext pickerContext, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: secondaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: darkBlue,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (pickedDate == null || !mounted) {
      return;
    }
    final DateTime nowAfterDate = _now;
    final TimeOfDay rawInitialTime = TimeOfDay.fromDateTime(initial);
    final TimeOfDay initialTime =
        isSelectedDateTimeInFuture(
          selectedDate: pickedDate,
          selectedTime: rawInitialTime,
          now: nowAfterDate,
        )
        ? TimeOfDay.fromDateTime(nowAfterDate)
        : rawInitialTime;
    final TimeOfDay? pickedTime = await showAppTimePicker(
      context: context,
      initialTime: initialTime,
      selectedDate: pickedDate,
      nowProvider: widget.nowProvider,
      futureErrorMessage: isStart
          ? AppLocale.tr(
              context,
              LocaleKeys.fellAsleepFutureError,
              'Fell asleep time cannot be in the future.',
            )
          : AppLocale.tr(
              context,
              LocaleKeys.wakeTimeFutureError,
              'Wake time cannot be in the future.',
            ),
      accentColor: secondaryColor,
    );
    if (pickedTime == null || !mounted) {
      return;
    }
    final DateTime updated = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    final DateTime latestAllowed = _now;
    setState(() {
      _errorText = '';
      if (isStart) {
        _fellAsleepAt = updated;
        if (!_wokeUpAt.isAfter(_fellAsleepAt)) {
          final DateTime candidateWake = _fellAsleepAt.add(
            Duration(minutes: _isNap ? 30 : 480),
          );
          _wokeUpAt = candidateWake.isAfter(latestAllowed)
              ? latestAllowed
              : candidateWake;
        }
      } else {
        _wokeUpAt = updated;
      }
    });
  }

  String _formatDateTimeLabel(DateTime dt) {
    final DateTime now = _now;
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime dateOnly = DateTime(dt.year, dt.month, dt.day);
    final String timeStr = AppLocale.formatDate(dt, 'h:mm a', context: context);
    if (dateOnly == today) {
      return AppLocale.tr(
        context,
        LocaleKeys.todayCommaTime,
        'Today, $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    if (dateOnly == today.subtract(const Duration(days: 1))) {
      return AppLocale.tr(
        context,
        LocaleKeys.yesterdayCommaTime,
        'Yesterday, $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    return '${AppLocale.formatDate(dt, 'd MMM', context: context)}, $timeStr';
  }

  Future<void> _saveSleep() async {
    if (_isSaving) {
      return;
    }
    final DateTime now = _now;
    if (_fellAsleepAt.isAfter(now.add(const Duration(minutes: 1)))) {
      setState(() {
        _errorText = AppLocale.tr(
          context,
          LocaleKeys.fellAsleepFutureError,
          'Fell asleep time cannot be in the future.',
        );
      });
      return;
    }
    if (!_isStillSleeping &&
        _wokeUpAt.isAfter(now.add(const Duration(minutes: 1)))) {
      setState(() {
        _errorText = AppLocale.tr(
          context,
          LocaleKeys.wakeTimeFutureError,
          'Wake time cannot be in the future.',
        );
      });
      return;
    }
    if (!_isStillSleeping && !_wokeUpAt.isAfter(_fellAsleepAt)) {
      setState(() {
        _errorText = AppLocale.tr(
          context,
          LocaleKeys.wakeAfterFellAsleepError,
          'Wake time must be after fell asleep time.',
        );
      });
      return;
    }
    final int rawDuration = _isStillSleeping
        ? 0
        : _wokeUpAt.difference(_fellAsleepAt).inMinutes;
    if (!_isStillSleeping && rawDuration > 1440) {
      setState(() {
        _errorText = AppLocale.tr(
          context,
          LocaleKeys.sleepMax24HoursError,
          'Sleep duration cannot exceed 24 hours.',
        );
      });
      return;
    }

    final String? childId = TodayLogRepo.instance.resolveActiveChildId();
    if (childId == null || childId.trim().isEmpty) {
      setState(() {
        _errorText = AppLocale.tr(
          context,
          LocaleKeys.pleaseSelectChildFirst,
          'Please select a child profile first.',
        );
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = '';
    });

    final DateTime effectiveWake = _isStillSleeping ? _fellAsleepAt : _wokeUpAt;
    final int durationMinutes = _isStillSleeping ? 0 : rawDuration;
    final String fellStr = DateFormat('hh:mm a').format(_fellAsleepAt);
    final String wakeStr = _isStillSleeping
        ? ''
        : DateFormat('hh:mm a').format(effectiveWake);
    final SleepLogModel model = SleepLogModel(
      id: widget.existingLog?.id,
      ref: widget.existingLog?.ref,
      date: DateTime(
        _fellAsleepAt.year,
        _fellAsleepAt.month,
        _fellAsleepAt.day,
      ),
      bedTime: _fellAsleepAt,
      wakeTime: effectiveWake,
      fellAsleepTime: fellStr,
      wokeUpTime: wakeStr,
      isStillSleeping: _isStillSleeping,
      isExplicitNap: _isNap,
      notes: widget.existingLog?.notes,
      isNightWaking: _isNightWaking,
      sleepQualityIndex: _sleepQualityIndex,
      durationMinutes: durationMinutes,
      userId: preferences.getUserModel()?.uid,
      caregiverName: TodayLogRepo.instance.resolveCaregiverLabel(),
      childId: childId,
      createdAt: widget.existingLog?.createdAt ?? _now,
    );

    final ApiResultStatus<dynamic> result;
    if (widget.existingLog?.id != null && widget.existingLog!.id!.isNotEmpty) {
      result = await TodayLogRepo.instance.updateSleepLog(
        childId: childId,
        logId: widget.existingLog!.id!,
        log: model,
      );
    } else {
      result = await TodayLogRepo.instance.addSleepLog(
        childId: childId,
        log: model,
      );
    }

    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);

    String? errorMessage;
    bool queuedOffline = false;
    result.whenOrNull(
      data: (dynamic value) {
        queuedOffline = value == 'offline_queued';
      },
      error: (Exception error) {
        errorMessage = error.toString().replaceAll('Exception: ', '');
      },
    );

    final String? resolvedError = errorMessage;
    if (resolvedError != null) {
      setState(() {
        _errorText = resolvedError;
      });
      return;
    }

    await V2NotificationScheduler.cancelSleepWindow(childId);
    await V2NotificationScheduler.cancelGentleCheckIn(childId);
    if (!mounted) {
      return;
    }

    showSnackBar(
      message: queuedOffline
          ? AppLocale.tr(
              context,
              LocaleKeys.savedOfflineWillSync,
              'Saved offline. Will sync when reconnected.',
            )
          : AppLocale.tr(
              context,
              LocaleKeys.sleepUpdateSaved,
              'Sleep update saved',
            ),
      type: SnackBarType.SUCCESS,
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _deleteExistingSleep() async {
    final String? logId = widget.existingLog?.id;
    final String childId =
        widget.existingLog?.childId ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    if (logId == null || logId.isEmpty || childId.isEmpty || _isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = '';
    });
    final ApiResultStatus<bool> result = await TodayLogRepo.instance
        .deleteSleepLog(childId: childId, logId: logId);
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    if (result is Error<bool>) {
      setState(() {
        _errorText = result.error.toString().replaceAll('Exception: ', '');
      });
      return;
    }
    showSnackBar(
      message: AppLocale.tr(
        context,
        LocaleKeys.entryDeletedToast,
        'Entry deleted',
      ),
      type: SnackBarType.SUCCESS,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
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
              14.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          widget.existingLog != null
                              ? LocaleKeys.editSleepTitle
                              : LocaleKeys.addSleepBtn,
                          widget.existingLog != null
                              ? 'Edit sleep'
                              : 'Add sleep',
                        ).appText(
                          fontSize: 24,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                  ),
                  if (widget.existingLog?.id != null &&
                      widget.existingLog!.id!.isNotEmpty)
                    IconButton(
                      tooltip: AppLocale.tr(
                        context,
                        LocaleKeys.delete,
                        'Delete',
                      ),
                      onPressed: _isSaving ? null : _deleteExistingSleep,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: primaryColor,
                        size: 22.sp,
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
              12.spaceH,
              Container(
                padding: EdgeInsets.all(4.r),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F4FC),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _TypeTabButton(
                        label: AppLocale.tr(
                          context,
                          LocaleKeys.napLabel,
                          'Nap',
                        ),
                        selected: _isNap,
                        onTap: () => setState(() => _isNap = true),
                      ),
                    ),
                    Expanded(
                      child: _TypeTabButton(
                        label: AppLocale.tr(
                          context,
                          LocaleKeys.nightSleepLabel,
                          'Night sleep',
                        ),
                        selected: !_isNap,
                        onTap: () => setState(() => _isNap = false),
                      ),
                    ),
                  ],
                ),
              ),
              18.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.fellAsleepAtLabel,
                'Fell asleep at',
              ).appText(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              8.spaceH,
              _DateTimeFieldTile(
                text: _formatDateTimeLabel(_fellAsleepAt),
                onTap: () => _pickDateTime(isStart: true),
              ),
              14.spaceH,
              AppCheckTile(
                value: _isStillSleeping,
                label: AppLocale.tr(
                  context,
                  LocaleKeys.stillSleepingLabel,
                  'Still sleeping',
                ),
                trailingIcon: Icons.bedtime_outlined,
                trailingSelectedIcon: Icons.bedtime_rounded,
                onChanged: (bool value) {
                  setState(() {
                    _isStillSleeping = value;
                    _errorText = '';
                  });
                },
              ),
              if (!_isStillSleeping) ...<Widget>[
                14.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.wokeUpAtLabel,
                  'Woke up at',
                ).appText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                8.spaceH,
                _DateTimeFieldTile(
                  text: _formatDateTimeLabel(_wokeUpAt),
                  onTap: () => _pickDateTime(isStart: false),
                ),
              ],
              14.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14.r),
                      onTap: () =>
                          setState(() => _isNightWaking = !_isNightWaking),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: _isNightWaking
                              ? const Color(0xFFE6E2FA)
                              : const Color(0xFFFAF8F6),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: _isNightWaking
                                ? secondaryColor
                                : const Color(0xFFE6DFD8),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.nights_stay_outlined,
                              size: 16.sp,
                              color: _isNightWaking
                                  ? secondaryColor
                                  : greyColor6,
                            ),
                            6.spaceW,
                            Flexible(
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.nightWakingLabel,
                                    'Night waking',
                                  ).appText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _isNightWaking
                                        ? secondaryColor
                                        : greyColor6,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              12.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.sleepQualityUpper,
                'SLEEP QUALITY',
              ).appText(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: secondaryColor,
                letterSpacing: 1.0,
                textAlign: TextAlign.start,
              ),
              8.spaceH,
              Row(
                children: List<Widget>.generate(5, (int index) {
                  final bool selected =
                      _sleepQualityIndex >= 0 && index <= _sleepQualityIndex;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _sleepQualityIndex = _sleepQualityIndex == index
                          ? -1
                          : index;
                    }),
                    child: Container(
                      height: 22.w,
                      width: 22.w,
                      margin: EdgeInsets.only(right: 10.w),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? secondaryColor
                            : const Color(0xFFE8E4DF),
                      ),
                    ),
                  );
                }),
              ),
              if (_errorText.isNotEmpty) ...<Widget>[
                10.spaceH,
                _errorText.appText(
                  fontSize: 12.5,
                  color: const Color(0xFFD84315),
                  fontWeight: FontWeight.w600,
                  textAlign: TextAlign.start,
                ),
              ],
              20.spaceH,
              AppButton(
                padding: EdgeInsets.zero,
                height: 50.h,
                title: _isSaving
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.savingLoading,
                        'Saving...',
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.saveSleepBtn,
                        'Save sleep',
                      ),
                onTap: _saveSleep,
              ),
              10.spaceH,
              Center(
                child: AppLocale.tr(
                  context,
                  LocaleKeys.sleepForecastHelperNote,
                  'We’ll use this to update the sleep forecast.',
                ).appText(fontSize: 12, color: greyColor6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeTabButton extends StatelessWidget {
  const _TypeTabButton({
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE6E2FA) : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Center(
          child: label.appText(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? secondaryColor : greyColor6,
          ),
        ),
      ),
    );
  }
}

class _DateTimeFieldTile extends StatelessWidget {
  const _DateTimeFieldTile({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF8F6),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: const Color(0xFFE6DFD8)),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.calendar_today_outlined,
              size: 18.sp,
              color: secondaryColor,
            ),
            10.spaceW,
            Expanded(
              child: text.appText(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20.sp,
              color: greyColor6,
            ),
          ],
        ),
      ),
    );
  }
}
