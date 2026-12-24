import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';

class StatusPill extends StatelessWidget {
  final String text;
  final String? localeKey;
  final Color textColor;
  final Color backgroundColor;
  final Widget? leading;
  final TextAlign textAlign;

  const StatusPill({
    super.key,
    required this.text,
    this.localeKey,
    required this.textColor,
    required this.backgroundColor,
    this.leading,
    this.textAlign = TextAlign.start,
  });

  factory StatusPill.linked() {
    return StatusPill(
      text: 'Linked',
      localeKey: LocaleKeys.linkedStatusLabel,
      textColor: greenColor,
      backgroundColor: lightGreenColor,
      leading: Container(
        width: 8.w,
        height: 8.w,
        decoration: const BoxDecoration(
          color: greenColor,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  factory StatusPill.awaitingResponse() {
    return StatusPill(
      text: 'Awaiting response',
      localeKey: LocaleKeys.awaitingResponseStatus,
      textColor: yellowColor1,
      backgroundColor: lightYellowColor,
      leading: Container(
        width: 8.w,
        height: 8.w,
        decoration: const BoxDecoration(
          color: yellowColor1,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  factory StatusPill.pending() {
    return StatusPill(
      text: 'Pending',
      localeKey: LocaleKeys.pending,
      textColor: yellowColor1,
      backgroundColor: lightYellowColor,
      leading: Icon(Icons.stars, color: yellowColor1, size: 14.sp),
    );
  }

  factory StatusPill.accepted() {
    return StatusPill(
      text: 'Accepted',
      localeKey: LocaleKeys.statusAccepted,
      textColor: const Color(0xFF2E7D32),
      backgroundColor: const Color(0xFFE8F5E9),
      leading: Icon(
        Icons.check_circle,
        color: const Color(0xFF2E7D32),
        size: 14.sp,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, 6.spaceW],
          Flexible(
            child:
                (localeKey != null
                        ? AppLocale.tr(context, localeKey!, text)
                        : text)
                    .appText(
                      fontSize: 12,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                      textAlign: textAlign,
                      textWidthBasis: TextWidthBasis.longestLine,
                    ),
          ),
        ],
      ),
    );
  }
}
