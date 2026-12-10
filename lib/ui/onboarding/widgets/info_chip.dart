import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';

class InfoChip extends StatelessWidget {
  const InfoChip({
    super.key,
    required this.chipTitle,
    this.iconData = Icons.info,
    this.color = primaryColor,
    this.bgColor = orangeLightColor,
    this.padding,
    this.borderColor,
    this.fontWeight = FontWeight.w500,
    this.letterSpacing = 0.2,
    this.textAlign = TextAlign.start,
    this.fontSize = 11,
    this.iconSize,
  });
  final String chipTitle;
  final IconData iconData;
  final Color color;
  final Color bgColor;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final FontWeight fontWeight;
  final double? letterSpacing;
  final TextAlign textAlign;
  final double fontSize;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? EdgeInsets.fromLTRB(7.w, 5.h, 10.w, 5.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, color: color, size: iconSize ?? 14.sp),
          5.spaceW,
          Flexible(
            child: chipTitle.appText(
              fontSize: fontSize,
              color: color,
              fontWeight: fontWeight,
              letterSpacing: letterSpacing,
              height: 1.25,
              textAlign: textAlign,
              textWidthBasis: TextWidthBasis.longestLine,
            ),
          ),
        ],
      ),
    );
  }
}
