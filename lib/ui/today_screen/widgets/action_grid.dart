import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/today_screen/sheets/add_health_update_sheet.dart';
import 'package:loving_brain/ui/today_screen/sheets/add_mood_update_sheet.dart';
import 'package:loving_brain/ui/today_screen/sheets/add_sleep_update_sheet.dart';
import 'package:loving_brain/ui/today_screen/sheets/add_tantrums_update_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Quick updates horizontal row on TodayScreen:
/// `[Sleep, Feeding, Mood, Behaviour, Health]`.
class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppLocale.tr(
          context,
          LocaleKeys.quickUpdatesTitle,
          'Quick updates',
        ).appText(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: darkBlue,
          textAlign: TextAlign.start,
        ),
        12.spaceH,
        Row(
          children: <Widget>[
            Expanded(
              child: _QuickUpdatePill(
                iconPath: Assets.v2.images.imgSleep.path,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.quickUpdateSleep,
                  'Sleep',
                ),
                onTap: () => showAddSleepUpdateSheet(context),
              ),
            ),
            6.spaceW,
            Expanded(
              child: _QuickUpdatePill(
                iconData: Icons.restaurant_rounded,
                iconTint: const Color(0xFFE68A00),
                title: AppLocale.tr(
                  context,
                  LocaleKeys.quickUpdateFeeding,
                  'Feeding',
                ),
                onTap: () => _showFeedingComingSoonSheet(context),
              ),
            ),
            6.spaceW,
            Expanded(
              child: _QuickUpdatePill(
                iconPath: Assets.v2.images.imgMood.path,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.quickUpdateMood,
                  'Mood',
                ),
                onTap: () => showAddMoodUpdateSheet(context),
              ),
            ),
            6.spaceW,
            Expanded(
              child: _QuickUpdatePill(
                iconPath: Assets.v2.images.imgTantrums.path,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.quickUpdateBehaviour,
                  'Behaviour',
                ),
                onTap: () => showAddTantrumsUpdateSheet(context),
              ),
            ),
            6.spaceW,
            Expanded(
              child: _QuickUpdatePill(
                iconPath: Assets.v2.images.imgHealth.path,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.quickUpdateHealth,
                  'Health',
                ),
                onTap: () => showAddHealthUpdateSheet(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showFeedingComingSoonSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4DC),
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  child: Icon(
                    Icons.restaurant_rounded,
                    color: const Color(0xFFD98200),
                    size: 28.sp,
                  ),
                ),
                14.spaceH,
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.feedingComingSoonTitle,
                  'Feeding updates coming soon',
                ).appText(fontSize: 20, fraunces: true, color: darkBlue),
                8.spaceH,
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.feedingComingSoonBody,
                  'Quick feeding logging is coming in a future update. Stay tuned!',
                ).appText(fontSize: 13.5, color: greyColor6, height: 1.4),
                20.spaceH,
                AppButton(
                  title: AppLocale.tr(sheetContext, LocaleKeys.gotIt, 'Got it'),
                  onTap: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickUpdatePill extends StatefulWidget {
  const _QuickUpdatePill({
    this.iconPath,
    this.iconData,
    this.iconTint,
    required this.title,
    required this.onTap,
  });

  final String? iconPath;
  final IconData? iconData;
  final Color? iconTint;
  final String title;
  final VoidCallback onTap;

  @override
  State<_QuickUpdatePill> createState() => _QuickUpdatePillState();
}

class _QuickUpdatePillState extends State<_QuickUpdatePill> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: _isPressed ? indigoLight : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: _isPressed ? secondaryColor : const Color(0xFFF0E9E2),
            width: _isPressed ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (widget.iconPath != null)
              Container(
                height: 28.w,
                width: 28.w,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    fit: BoxFit.contain,
                    image: AssetImage(widget.iconPath!),
                  ),
                ),
              )
            else
              Container(
                height: 28.w,
                width: 28.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4DC),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  widget.iconData ?? Icons.restaurant_rounded,
                  size: 18.sp,
                  color: widget.iconTint ?? primaryColor,
                ),
              ),
            7.spaceH,
            FittedBox(
              fit: BoxFit.scaleDown,
              child: widget.title.appText(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _isPressed ? secondaryColor : blackTextColor,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
