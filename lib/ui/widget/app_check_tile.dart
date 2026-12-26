import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';

/// Shared LovingBrain V2 themed checkbox tile replacing raw Material checkboxes
/// inside sheets and forms.
class AppCheckTile extends StatelessWidget {
  const AppCheckTile({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.trailingIcon,
    this.trailingSelectedIcon,
    this.fontSize = 14,
    this.labelColor = darkBlue,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;
  final IconData? trailingIcon;
  final IconData? trailingSelectedIcon;
  final double fontSize;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final IconData? resolvedTrailing = value
        ? (trailingSelectedIcon ?? trailingIcon)
        : trailingIcon;
    return Semantics(
      checked: value,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16.r),
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
            decoration: BoxDecoration(
              color: value ? const Color(0xFFF3F1FD) : const Color(0xFFFAF8F6),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: value
                    ? secondaryColor.withValues(alpha: 0.45)
                    : const Color(0xFFE6DFD8),
              ),
            ),
            child: Row(
              children: <Widget>[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 20.w,
                  height: 20.w,
                  decoration: BoxDecoration(
                    color: value ? secondaryColor : Colors.white,
                    borderRadius: BorderRadius.circular(6.r),
                    border: Border.all(
                      color: value
                          ? secondaryColor
                          : secondaryColor.withValues(alpha: 0.45),
                      width: 1.5.w,
                    ),
                  ),
                  child: value
                      ? Icon(
                          Icons.check_rounded,
                          size: 14.sp,
                          color: Colors.white,
                        )
                      : null,
                ),
                10.spaceW,
                Expanded(
                  child: label.appText(
                    fontSize: fontSize,
                    fontWeight: value ? FontWeight.w700 : FontWeight.w600,
                    color: value ? darkBlue : labelColor,
                    textAlign: TextAlign.start,
                  ),
                ),
                if (resolvedTrailing != null) ...<Widget>[
                  8.spaceW,
                  Icon(
                    resolvedTrailing,
                    size: 18.sp,
                    color: value
                        ? secondaryColor
                        : greyColor6.withValues(alpha: 0.7),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
