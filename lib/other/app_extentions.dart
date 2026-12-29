import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

/// Clamps [date] safely between [first] and [last] so `showDatePicker` never
/// throws an out-of-range assertion error on stale or future dates.
DateTime clampPickerDate(DateTime date, DateTime first, DateTime last) {
  if (first.isAfter(last)) {
    return last;
  }
  if (date.isBefore(first)) {
    return first;
  }
  if (date.isAfter(last)) {
    return last;
  }
  return date;
}

extension extOnString on String {
  Widget appText({
    double? fontSize,
    Color? color,
    FontWeight? fontWeight,
    double? letterSpacing,
    TextAlign? textAlign,
    FontStyle? fontStyle,
    int? maxLines,
    TextOverflow? overflow,
    TextDecoration? textDecoration,
    double? height,
    TextStyle? textStyle,
    bool? fraunces,
    TextWidthBasis? textWidthBasis,
  }) {
    return Text(
      this,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign ?? TextAlign.center,
      textWidthBasis: textWidthBasis,
      style:
          textStyle ??
          getTextStyle(
            fontSize: (fontSize ?? 16).sp,
            color: color,
            fontStyle: fontStyle,
            textDecoration: textDecoration,
            fontWeight:
                fontWeight ??
                ((fraunces ?? false) ? FontWeight.w600 : FontWeight.w500),
            letterSpacing: letterSpacing ?? ((fraunces ?? false) ? -0.2 : 0.0),
            height: height,
            fraunces: fraunces,
          ),
    );
  }

  Widget appText2({
    double? fontSize,
    Color? color,
    FontWeight? fontWeight,
    double? letterSpacing,
    TextAlign? textAlign,
    FontStyle? fontStyle,
    int? maxLines,
    TextOverflow? overflow,
    TextDecoration? textDecoration,
    double? height,
    TextStyle? textStyle,
  }) {
    return Text(
      this,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign ?? TextAlign.center,
      style:
          textStyle ??
          getTextStyle(
            fraunces: true,
            fontSize: (fontSize ?? 16).sp,
            color: color,
            fontStyle: fontStyle,
            textDecoration: textDecoration,
            fontWeight: fontWeight ?? FontWeight.w600,
            letterSpacing: letterSpacing ?? -0.2,
            height: height,
          ),
    );
  }

  String replaceAll2(String from, String replace) {
    if (replace.isNotEmpty) {
      return replaceAll(from, replace);
    }
    return replaceAll(from, "");
  }

  bool get isValidEmail {
    if (contains('..')) return false;
    final RegExp regex = RegExp(
      r'^[\w\+-]+(\.[\w\+-]+)*@([\w-]+\.)+[a-zA-Z]{2,}$',
    );
    return regex.hasMatch(this);
  }
}

extension DateTimeAgo on DateTime {
  String timeAgo() {
    final Duration diff = DateTime.now().difference(this);

    if (diff.inSeconds < 60) {
      return AppLocale.trStatic(
        LocaleKeys.justNowLabel,
        'Just now',
      ).toLowerCase();
    } else if (diff.inMinutes < 60) {
      final int m = diff.inMinutes;
      return AppLocale.trStatic(
        m == 1 ? LocaleKeys.timeAgoMinuteOne : LocaleKeys.timeAgoMinutes,
        "$m minute${m == 1 ? '' : 's'} ago",
        namedArgs: <String, String>{if (m != 1) 'count': '$m'},
      );
    } else if (diff.inHours < 24) {
      final int h = diff.inHours;
      return AppLocale.trStatic(
        h == 1 ? LocaleKeys.timeAgoHourOne : LocaleKeys.timeAgoHours,
        "$h hour${h == 1 ? '' : 's'} ago",
        namedArgs: <String, String>{if (h != 1) 'count': '$h'},
      );
    } else if (diff.inDays < 30) {
      final int d = diff.inDays;
      return AppLocale.trStatic(
        d == 1 ? LocaleKeys.timeAgoDayOne : LocaleKeys.timeAgoDays,
        "$d day${d == 1 ? '' : 's'} ago",
        namedArgs: <String, String>{if (d != 1) 'count': '$d'},
      );
    } else if (diff.inDays < 365) {
      final int m = (diff.inDays / 30).floor();
      return AppLocale.trStatic(
        m == 1 ? LocaleKeys.timeAgoMonthOne : LocaleKeys.timeAgoMonths,
        "$m month${m == 1 ? '' : 's'} ago",
        namedArgs: <String, String>{if (m != 1) 'count': '$m'},
      );
    } else {
      final int y = (diff.inDays / 365).floor();
      return AppLocale.trStatic(
        y == 1 ? LocaleKeys.timeAgoYearOne : LocaleKeys.timeAgoYears,
        "$y year${y == 1 ? '' : 's'} ago",
        namedArgs: <String, String>{if (y != 1) 'count': '$y'},
      );
    }
  }
}

extension FirebaseUrlUtils on String {
  /// Extracts file name (with extension) from a Firebase Storage URL
  String get firebaseFileName {
    try {
      // Decode URL to handle %2F etc.
      final String decoded = Uri.decodeFull(this);
      // Split by '/' and get the last part (file name with extension)
      final List<String> parts = decoded.split('/');
      if (parts.isNotEmpty) {
        // Remove query parameters if present
        return parts.last.split('?').first;
      }
      return '';
    } catch (_) {
      return '';
    }
  }
}

TextStyle getTextStyle({
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? letterSpacing,
  FontStyle? fontStyle,
  TextDecoration? textDecoration,
  double? height,
  bool? fraunces,
}) {
  if (fraunces ?? false) {
    return GoogleFonts.fraunces(
      fontSize: fontSize ?? 16,
      fontStyle: fontStyle,
      decoration: textDecoration,
      color: color,
      fontWeight: fontWeight ?? FontWeight.w600,
      letterSpacing: letterSpacing ?? -0.2,
      height: height,
    );
  } else {
    return GoogleFonts.quicksand(
      fontSize: fontSize ?? 16,
      fontStyle: fontStyle,
      decoration: textDecoration,
      color: color,
      fontWeight: fontWeight ?? FontWeight.w500,
      letterSpacing: letterSpacing ?? 0.0,
      height: height,
    );
  }
}

TextStyle getTextStyle2({
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? letterSpacing,
  FontStyle? fontStyle,
  TextDecoration? textDecoration,
  double? height,
}) {
  return GoogleFonts.fraunces(
    fontSize: fontSize ?? 16,
    fontStyle: fontStyle,
    decoration: textDecoration,
    color: color,
    fontWeight: fontWeight ?? FontWeight.w600,
    letterSpacing: letterSpacing ?? -0.2,
    height: height,
  );
}

TextStyle getTextStyle3({
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? letterSpacing,
  FontStyle? fontStyle,
  TextDecoration? textDecoration,
  double? height,
}) {
  return GoogleFonts.fraunces(
    fontSize: fontSize ?? 16,
    fontStyle: fontStyle,
    decoration: textDecoration,
    color: color,
    fontWeight: fontWeight ?? FontWeight.w600,
    letterSpacing: letterSpacing ?? -0.2,
    height: height,
  );
}

extension extOnContext on BuildContext {
  double get width {
    return MediaQuery.of(this).size.width;
  }

  double get height {
    return MediaQuery.of(this).size.height;
  }
}

extension extOnDouble on double {
  Widget get spaceH {
    return SizedBox(height: this);
  }

  Widget get spaceW {
    return SizedBox(width: this);
  }

  double toDoubleAsFixed(int i) {
    return double.parse(toStringAsFixed(i));
  }
}

extension extOnInt on int {
  Widget get spaceH {
    return SizedBox(height: h);
  }

  Widget get spaceW {
    return SizedBox(width: w);
  }
}

extension extOnWidget on Widget {
  Widget appPadding({
    double? all,
    double? left,
    double? right,
    double? top,
    double? bottom,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        left: (all ?? left ?? 0.0).w,
        right: (all ?? right ?? 0.0).w,
        top: (all ?? top ?? 0.0).h,
        bottom: (all ?? bottom ?? 0.0).h,
      ),
      child: this,
    );
  }
}
