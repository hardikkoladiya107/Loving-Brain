import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/other/app_color.dart';

/// Shared circular back button matching the LovingBrain V2 header aesthetic.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.iconColor = darkBlue,
    this.icon = Icons.arrow_back_rounded,
  });

  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color iconColor;
  final IconData icon;

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 40.w,
          height: 40.w,
          decoration: BoxDecoration(
            color: backgroundColor ?? Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: borderColor ?? const Color(0xFFF0E9E2),
              width: 1.w,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8.r,
                offset: Offset(0, 2.h),
              ),
            ],
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _handleTap(context),
            child: Center(
              child: Icon(icon, color: iconColor, size: 20.sp),
            ),
          ),
        ),
      ),
    );
  }
}
