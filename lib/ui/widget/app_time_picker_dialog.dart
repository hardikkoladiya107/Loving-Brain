import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';

/// App error styling tokens matching [WarningBox] and [_AddSleepPopupSheet].
const Color _appErrorColor = Color(0xFFD84315);
const Color _appErrorBgColor = Color(0xFFFBE9E7);

/// Returns true when [selectedDate] combined with [selectedTime] falls after
/// [now] at minute precision.
bool isSelectedDateTimeInFuture({
  required DateTime selectedDate,
  required TimeOfDay selectedTime,
  DateTime? now,
}) {
  final DateTime effectiveNow = now ?? DateTime.now();
  final DateTime candidate = DateTime(
    selectedDate.year,
    selectedDate.month,
    selectedDate.day,
    selectedTime.hour,
    selectedTime.minute,
  );
  final DateTime currentMinute = DateTime(
    effectiveNow.year,
    effectiveNow.month,
    effectiveNow.day,
    effectiveNow.hour,
    effectiveNow.minute,
  );
  return candidate.isAfter(currentMinute);
}

/// Opens an app-themed time picker dialog that can restrict future times on
/// [selectedDate], disabling the confirm button and displaying an error banner
/// styled with the app error theme.
Future<TimeOfDay?> showAppTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  DateTime? selectedDate,
  DateTime Function()? nowProvider,
  String? futureErrorMessage,
  bool? use24HourFormat,
  Color accentColor = secondaryColor,
}) {
  return showDialog<TimeOfDay>(
    context: context,
    builder: (BuildContext dialogContext) => AppTimePickerDialog(
      initialTime: initialTime,
      selectedDate: selectedDate,
      nowProvider: nowProvider,
      futureErrorMessage: futureErrorMessage,
      use24HourFormat: use24HourFormat,
      accentColor: accentColor,
    ),
  );
}

/// Custom time picker dialog supporting both clock dial and keyboard input
/// modes with live future-time restriction and app error theme messaging.
class AppTimePickerDialog extends StatefulWidget {
  const AppTimePickerDialog({
    super.key,
    required this.initialTime,
    this.selectedDate,
    this.nowProvider,
    this.futureErrorMessage,
    this.use24HourFormat,
    this.accentColor = secondaryColor,
  });

  final TimeOfDay initialTime;
  final DateTime? selectedDate;
  final DateTime Function()? nowProvider;
  final String? futureErrorMessage;
  final bool? use24HourFormat;
  final Color accentColor;

  @override
  State<AppTimePickerDialog> createState() => _AppTimePickerDialogState();
}

class _AppTimePickerDialogState extends State<AppTimePickerDialog> {
  late int _hour24;
  late int _minute;
  bool _selectingHour = true;
  bool _isInputMode = false;
  String? _inputSyntaxError;
  late final TextEditingController _hourController;
  late final TextEditingController _minuteController;

  @override
  void initState() {
    super.initState();
    _hour24 = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
    _hourController = TextEditingController();
    _minuteController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hourController.text.isEmpty && _minuteController.text.isEmpty) {
      _syncInputControllers();
    }
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  bool get _is24Hour =>
      widget.use24HourFormat ?? MediaQuery.alwaysUse24HourFormatOf(context);

  DayPeriod get _period => _hour24 >= 12 ? DayPeriod.pm : DayPeriod.am;

  TimeOfDay get _currentTime => TimeOfDay(hour: _hour24, minute: _minute);

  int _displayHour(int hour24, bool is24Hour) {
    if (is24Hour) {
      return hour24;
    }
    final int h = hour24 % 12;
    return h == 0 ? 12 : h;
  }

  int _toHour24(int hour12, DayPeriod period) {
    if (period == DayPeriod.am) {
      return hour12 == 12 ? 0 : hour12;
    }
    return hour12 == 12 ? 12 : hour12 + 12;
  }

  void _syncInputControllers() {
    final int displayedHour = _displayHour(_hour24, _is24Hour);
    _hourController.text = displayedHour.toString().padLeft(2, '0');
    _minuteController.text = _minute.toString().padLeft(2, '0');
  }

  bool _isFutureSelected([TimeOfDay? override]) {
    final DateTime? date = widget.selectedDate;
    if (date == null) {
      return false;
    }
    return isSelectedDateTimeInFuture(
      selectedDate: date,
      selectedTime: override ?? _currentTime,
      now: (widget.nowProvider ?? DateTime.now)(),
    );
  }

  void _setPeriod(DayPeriod period) {
    if (_period == period) {
      return;
    }
    setState(() {
      if (period == DayPeriod.pm && _hour24 < 12) {
        _hour24 += 12;
      } else if (period == DayPeriod.am && _hour24 >= 12) {
        _hour24 -= 12;
      }
    });
  }

  void _toggleEntryMode() {
    setState(() {
      _isInputMode = !_isInputMode;
      _inputSyntaxError = null;
      if (_isInputMode) {
        _syncInputControllers();
      } else {
        _selectingHour = true;
      }
    });
  }

  void _validateAndApplyInput(MaterialLocalizations localizations) {
    final bool is24Hour = _is24Hour;
    final int? parsedHour = int.tryParse(_hourController.text.trim());
    final int? parsedMinute = int.tryParse(_minuteController.text.trim());
    final bool hourValid = is24Hour
        ? (parsedHour != null && parsedHour >= 0 && parsedHour <= 23)
        : (parsedHour != null && parsedHour >= 1 && parsedHour <= 12);
    final bool minuteValid =
        parsedMinute != null && parsedMinute >= 0 && parsedMinute <= 59;

    if (!hourValid || !minuteValid) {
      setState(() {
        _inputSyntaxError = localizations.invalidTimeLabel;
      });
      return;
    }

    final int nextHour24 = is24Hour
        ? parsedHour
        : _toHour24(parsedHour, _period);
    setState(() {
      _inputSyntaxError = null;
      _hour24 = nextHour24;
      _minute = parsedMinute;
    });
  }

  void _updateFromDialPosition(
    Offset localPosition,
    double dialSize, {
    required bool finishGesture,
  }) {
    final Offset center = Offset(dialSize / 2, dialSize / 2);
    final double dx = localPosition.dx - center.dx;
    final double dy = localPosition.dy - center.dy;
    final double distance = math.sqrt(dx * dx + dy * dy);
    if (distance < 8.w) {
      return;
    }
    final double rawAngle = math.atan2(dy, dx) + math.pi / 2;
    final double twoPi = 2 * math.pi;
    final double normalizedAngle = ((rawAngle % twoPi) + twoPi) % twoPi;

    setState(() {
      if (_selectingHour) {
        final int slot = ((normalizedAngle / (math.pi / 6)).round()) % 12;
        if (_is24Hour) {
          final double outerRadius = (dialSize / 2) - 24.w;
          final double innerRadius = outerRadius - 34.w;
          final double splitRadius = (outerRadius + innerRadius) / 2;
          if (distance >= splitRadius) {
            _hour24 = slot == 0 ? 12 : slot;
          } else {
            _hour24 = slot == 0 ? 0 : slot + 12;
          }
        } else {
          final int hour12 = slot == 0 ? 12 : slot;
          _hour24 = _toHour24(hour12, _period);
        }
        if (finishGesture) {
          _selectingHour = false;
        }
      } else {
        _minute = ((normalizedAngle / (math.pi / 30)).round()) % 60;
      }
    });
  }

  void _handleConfirm() {
    if (_inputSyntaxError != null) {
      return;
    }
    final TimeOfDay selected = _currentTime;
    if (_isFutureSelected(selected)) {
      setState(() {});
      return;
    }
    Navigator.of(context).pop(selected);
  }

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    final bool is24Hour = _is24Hour;
    final bool isFuture = _isFutureSelected();
    final String resolvedFutureError =
        widget.futureErrorMessage ??
        AppLocale.tr(
          context,
          LocaleKeys.chooseTimeNotFutureError,
          "Please choose a time that isn't in the future.",
        );
    final String? activeError =
        _inputSyntaxError ?? (isFuture ? resolvedFutureError : null);
    final bool canConfirm = activeError == null;
    final String headerText = _isInputMode
        ? localizations.timePickerInputHelpText
        : localizations.timePickerDialHelpText;
    final double dialSize = 232.w;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28.r)),
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 340.w),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 14.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              headerText.appText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: greyColor6,
                textAlign: TextAlign.start,
              ),
              16.spaceH,
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _isInputMode
                      ? _buildInputRow(localizations, is24Hour, activeError)
                      : _buildDialHeaderRow(
                          localizations,
                          is24Hour,
                          activeError,
                        ),
                ),
              ),
              if (!_isInputMode) ...<Widget>[
                20.spaceH,
                Center(
                  child: GestureDetector(
                    key: const ValueKey<String>('app_time_picker_dial'),
                    behavior: HitTestBehavior.opaque,
                    onPanDown: (DragDownDetails details) =>
                        _updateFromDialPosition(
                          details.localPosition,
                          dialSize,
                          finishGesture: false,
                        ),
                    onPanUpdate: (DragUpdateDetails details) =>
                        _updateFromDialPosition(
                          details.localPosition,
                          dialSize,
                          finishGesture: false,
                        ),
                    onPanEnd: (DragEndDetails _) {
                      if (_selectingHour) {
                        setState(() => _selectingHour = false);
                      }
                    },
                    onTapUp: (TapUpDetails details) => _updateFromDialPosition(
                      details.localPosition,
                      dialSize,
                      finishGesture: true,
                    ),
                    child: SizedBox(
                      width: dialSize,
                      height: dialSize,
                      child: CustomPaint(
                        painter: _ClockDialPainter(
                          hour24: _hour24,
                          minute: _minute,
                          selectingHour: _selectingHour,
                          is24Hour: is24Hour,
                          accentColor: widget.accentColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (activeError != null) ...<Widget>[
                16.spaceH,
                Container(
                  key: const ValueKey<String>('app_time_picker_error_box'),
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: _appErrorBgColor,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: _appErrorColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        color: _appErrorColor,
                        size: 18.sp,
                      ),
                      8.spaceW,
                      Expanded(
                        child: activeError.appText(
                          fontSize: 12.5,
                          color: _appErrorColor,
                          fontWeight: FontWeight.w600,
                          textAlign: TextAlign.start,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              14.spaceH,
              Row(
                children: <Widget>[
                  IconButton(
                    key: const ValueKey<String>('app_time_picker_mode_toggle'),
                    tooltip: _isInputMode
                        ? localizations.timePickerDialHelpText
                        : localizations.timePickerInputHelpText,
                    onPressed: _toggleEntryMode,
                    icon: Icon(
                      _isInputMode
                          ? Icons.access_time_rounded
                          : Icons.keyboard_outlined,
                      color: greyColor6,
                      size: 22.sp,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    key: const ValueKey<String>(
                      'app_time_picker_cancel_button',
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: localizations.cancelButtonLabel.appText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: greyColor6,
                    ),
                  ),
                  4.spaceW,
                  TextButton(
                    key: const ValueKey<String>('app_time_picker_ok_button'),
                    onPressed: canConfirm ? _handleConfirm : null,
                    style: TextButton.styleFrom(
                      foregroundColor: widget.accentColor,
                      disabledForegroundColor: greyColor4,
                    ),
                    child: localizations.okButtonLabel.appText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: canConfirm ? widget.accentColor : greyColor4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDialHeaderRow(
    MaterialLocalizations localizations,
    bool is24Hour,
    String? activeError,
  ) {
    final bool hasError = activeError != null;
    final String hourText = _displayHour(
      _hour24,
      is24Hour,
    ).toString().padLeft(2, '0');
    final String minuteText = _minute.toString().padLeft(2, '0');

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _buildSegmentBox(
          value: hourText,
          selected: _selectingHour,
          hasError: hasError,
          onTap: () => setState(() => _selectingHour = true),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w),
          child: ':'.appText(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: darkBlue,
          ),
        ),
        _buildSegmentBox(
          value: minuteText,
          selected: !_selectingHour,
          hasError: hasError,
          onTap: () => setState(() => _selectingHour = false),
        ),
        if (!is24Hour) ...<Widget>[
          12.spaceW,
          _buildPeriodSelector(localizations),
        ],
      ],
    );
  }

  Widget _buildSegmentBox({
    required String value,
    required bool selected,
    required bool hasError,
    required VoidCallback onTap,
  }) {
    final Color fillColor = hasError
        ? _appErrorBgColor
        : (selected
              ? widget.accentColor.withValues(alpha: 0.14)
              : const Color(0xFFF6F4FC));
    final Color borderColor = hasError
        ? _appErrorColor
        : (selected ? widget.accentColor : Colors.transparent);
    final Color textColor = hasError
        ? _appErrorColor
        : (selected ? widget.accentColor : darkBlue);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78.w,
        height: 64.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: value.appText(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildInputRow(
    MaterialLocalizations localizations,
    bool is24Hour,
    String? activeError,
  ) {
    final bool hasError = activeError != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildInputField(
          fieldKey: const ValueKey<String>('app_time_picker_hour_field'),
          controller: _hourController,
          label: localizations.timePickerHourLabel,
          hasError: hasError,
          onChanged: (String _) => _validateAndApplyInput(localizations),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(6.w, 12.h, 6.w, 0),
          child: ':'.appText(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: darkBlue,
          ),
        ),
        _buildInputField(
          fieldKey: const ValueKey<String>('app_time_picker_minute_field'),
          controller: _minuteController,
          label: localizations.timePickerMinuteLabel,
          hasError: hasError,
          onChanged: (String _) => _validateAndApplyInput(localizations),
        ),
        if (!is24Hour) ...<Widget>[
          12.spaceW,
          _buildPeriodSelector(localizations),
        ],
      ],
    );
  }

  Widget _buildInputField({
    required Key fieldKey,
    required TextEditingController controller,
    required String label,
    required bool hasError,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 78.w,
          height: 64.h,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hasError ? _appErrorBgColor : const Color(0xFFF6F4FC),
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: hasError ? _appErrorColor : widget.accentColor,
              width: 1.5,
            ),
          ),
          child: TextField(
            key: fieldKey,
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            style: getTextStyle(
              fontSize: 30.sp,
              fontWeight: FontWeight.w700,
              color: hasError ? _appErrorColor : darkBlue,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
            onChanged: onChanged,
          ),
        ),
        6.spaceH,
        label.appText(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: greyColor6,
          textAlign: TextAlign.start,
        ),
      ],
    );
  }

  Widget _buildPeriodSelector(MaterialLocalizations localizations) {
    final bool isAm = _period == DayPeriod.am;
    return Container(
      width: 52.w,
      height: 64.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE6DFD8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          Expanded(
            child: InkWell(
              onTap: () => _setPeriod(DayPeriod.am),
              child: Container(
                color: isAm ? widget.accentColor : const Color(0xFFFAF8F6),
                alignment: Alignment.center,
                child: localizations.anteMeridiemAbbreviation.appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isAm ? Colors.white : greyColor6,
                ),
              ),
            ),
          ),
          Container(height: 1.h, color: const Color(0xFFE6DFD8)),
          Expanded(
            child: InkWell(
              onTap: () => _setPeriod(DayPeriod.pm),
              child: Container(
                color: !isAm ? widget.accentColor : const Color(0xFFFAF8F6),
                alignment: Alignment.center,
                child: localizations.postMeridiemAbbreviation.appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: !isAm ? Colors.white : greyColor6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockDialPainter extends CustomPainter {
  _ClockDialPainter({
    required this.hour24,
    required this.minute,
    required this.selectingHour,
    required this.is24Hour,
    required this.accentColor,
  });

  final int hour24;
  final int minute;
  final bool selectingHour;
  final bool is24Hour;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double bgRadius = size.width / 2;

    final Paint bgPaint = Paint()..color = const Color(0xFFF6F4FC);
    canvas.drawCircle(center, bgRadius, bgPaint);

    final double outerRadius = bgRadius - 24.w;
    final double innerRadius = outerRadius - 34.w;

    final bool selectedIsInner =
        selectingHour && is24Hour && (hour24 == 0 || hour24 >= 13);
    final double selectorRadius = selectedIsInner ? innerRadius : outerRadius;

    final double selectedAngle;
    if (selectingHour) {
      final int slot = hour24 % 12;
      selectedAngle = (slot * math.pi / 6) - (math.pi / 2);
    } else {
      selectedAngle = (minute * math.pi / 30) - (math.pi / 2);
    }

    final Offset knobCenter = Offset(
      center.dx + selectorRadius * math.cos(selectedAngle),
      center.dy + selectorRadius * math.sin(selectedAngle),
    );

    final Paint linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.w
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, knobCenter, linePaint);

    final Paint accentPaint = Paint()..color = accentColor;
    canvas.drawCircle(center, 4.w, accentPaint);
    canvas.drawCircle(knobCenter, 18.w, accentPaint);

    if (!selectingHour && minute % 5 != 0) {
      final Paint innerDotPaint = Paint()..color = Colors.white;
      canvas.drawCircle(knobCenter, 3.w, innerDotPaint);
    }

    if (selectingHour) {
      for (int i = 0; i < 12; i++) {
        final int outerHour = i == 0 ? 12 : i;
        final double angle = (i * math.pi / 6) - (math.pi / 2);
        final Offset pos = Offset(
          center.dx + outerRadius * math.cos(angle),
          center.dy + outerRadius * math.sin(angle),
        );
        final bool isSelected = is24Hour
            ? (hour24 >= 1 && hour24 <= 12 && hour24 == outerHour)
            : ((hour24 % 12 == 0 ? 12 : hour24 % 12) == outerHour);
        _paintLabel(
          canvas: canvas,
          text: outerHour.toString(),
          position: pos,
          color: isSelected ? Colors.white : darkBlue,
          fontSize: 14.sp,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        );
      }

      if (is24Hour) {
        for (int i = 0; i < 12; i++) {
          final int innerHour = i == 0 ? 0 : i + 12;
          final double angle = (i * math.pi / 6) - (math.pi / 2);
          final Offset pos = Offset(
            center.dx + innerRadius * math.cos(angle),
            center.dy + innerRadius * math.sin(angle),
          );
          final bool isSelected = hour24 == innerHour;
          _paintLabel(
            canvas: canvas,
            text: innerHour.toString().padLeft(2, '0'),
            position: pos,
            color: isSelected ? Colors.white : greyColor6,
            fontSize: 12.sp,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          );
        }
      }
    } else {
      for (int i = 0; i < 12; i++) {
        final int markMinute = i * 5;
        final double angle = (i * math.pi / 6) - (math.pi / 2);
        final Offset pos = Offset(
          center.dx + outerRadius * math.cos(angle),
          center.dy + outerRadius * math.sin(angle),
        );
        final bool isSelected = minute == markMinute;
        _paintLabel(
          canvas: canvas,
          text: markMinute.toString().padLeft(2, '0'),
          position: pos,
          color: isSelected ? Colors.white : darkBlue,
          fontSize: 14.sp,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        );
      }
    }
  }

  void _paintLabel({
    required Canvas canvas,
    required String text,
    required Offset position,
    required Color color,
    required double fontSize,
    required FontWeight fontWeight,
  }) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: getTextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _ClockDialPainter oldDelegate) {
    return oldDelegate.hour24 != hour24 ||
        oldDelegate.minute != minute ||
        oldDelegate.selectingHour != selectingHour ||
        oldDelegate.is24Hour != is24Hour ||
        oldDelegate.accentColor != accentColor;
  }
}
