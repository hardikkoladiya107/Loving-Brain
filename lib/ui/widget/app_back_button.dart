import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/router/route_paths.dart';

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

  /// Pops the current route when possible, or falls back to the appropriate
  /// root destination (`RoutePaths.base` when logged in, else
  /// `RoutePaths.welcome`) so deep-linked or root-mounted screens never crash
  /// or dead-end when tapped.
  static void popOrHome(BuildContext context, {dynamic result}) {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop(result);
        return;
      }
      final NavigatorState? navigator = Navigator.maybeOf(context);
      if (navigator != null && navigator.canPop()) {
        navigator.pop(result);
        return;
      }
      final bool isLoggedIn = AppSessionManager.isLiveSessionAuthenticated(
        preferences.getUserModel(),
      );
      final String target = isLoggedIn ? RoutePaths.base : RoutePaths.welcome;
      final RouteMatchList matches = router.configuration.findMatch(
        Uri.parse(target),
      );
      if (!matches.isError && matches.isNotEmpty) {
        final String currentPath =
            router.routerDelegate.currentConfiguration.uri.path;
        if (currentPath != target) {
          router.go(target);
        }
        return;
      }
    }
    Navigator.maybePop(context, result);
  }

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    popOrHome(context);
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
