import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/today_screen/sheets/add_mood_update_sheet.dart';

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
                onTap: () => context.push(RoutePaths.sleepForecast),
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
                onTap: () => context.push(RoutePaths.feeding),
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
                onTap: () => context.push(RoutePaths.behaviour),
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
                onTap: () => context.push(RoutePaths.health),
              ),
            ),
          ],
        ),
      ],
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
