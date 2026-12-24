import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_extentions.dart';

class OfflineBanner extends StatelessWidget {
  final bool isVisible;
  final EdgeInsetsGeometry? margin;

  const OfflineBanner({super.key, this.isVisible = true, this.margin});

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin:
          margin ?? EdgeInsets.only(top: 8.h, left: 0, right: 0, bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE), // Light red/pink
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocale.tr(
              context,
              LocaleKeys.youreOfflineNow,
              "You're offline now",
            ),
            style: TextStyle(
              fontSize: 24.sp,
              color: const Color(0xFFD32F2F), // Red text
              fontFamily: 'Fraunces',
            ),
          ),
          12.spaceH,
          Text(
            AppLocale.tr(
              context,
              LocaleKeys.showingLastSavedPlanOffline,
              "Showing your last saved plan - we'll sync when you're back.",
            ),
            style: TextStyle(
              fontSize: 16.sp,
              color: const Color(0xFFD32F2F),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
