import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';

import 'package:loving_brain/manager/deep_link/deep_link_manager.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/fcm_token_service.dart';
import 'package:loving_brain/other/notification_util.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import '../../other/preferances.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  int _deepLinkWaitAttempts = 0;

  @override
  void initState() {
    unawaited(OfflineSyncRepo.instance.loadPersistedQueue());
    unawaited(PilotConfigRepo.instance.syncFromRemote());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(
        const Duration(milliseconds: 800),
        _continueFromSplash,
      );
    });
    super.initState();
  }

  Future<void> _continueFromSplash() async {
    try {
      await PilotConfigRepo.instance.syncFromRemote().timeout(
        const Duration(milliseconds: 700),
      );
    } catch (_) {
      // Keep cached/default pilot configuration on slow or offline launch.
    }
    if (!mounted) {
      return;
    }
    // An invitation route was pushed on top of splash. Replacing the stack
    // here disposes that screen while its loading barrier is still up, and
    // the barrier keeps eating taps on Today.
    final GoRouter router = GoRouter.of(context);
    if (router.canPop()) {
      return;
    }
    if (router.state.uri.path != RoutePaths.splash) {
      return;
    }
    if (DeepLinkManager.instance.isHandlingInvitation &&
        _deepLinkWaitAttempts < 15) {
      _deepLinkWaitAttempts += 1;
      Future<void>.delayed(
        const Duration(milliseconds: 300),
        _continueFromSplash,
      );
      return;
    }
    final UserModel? userModel = preferences.getUserModel();
    final bool hadLocalFlag =
        preferences.getBool(SharedPreference.isLogin) ?? false;
    final bool isLogin = AppSessionManager.isLiveSessionAuthenticated(
      userModel,
    );

    if (isLogin) {
      AppLocale.syncFromUserIfUnset(context, userModel?.preferredLanguage);
      if (userModel?.isOnboardingCompleted != true) {
        context.go(RoutePaths.onboarding);
        return;
      }
      final ({String route, Object? extra})? pendingLaunch =
          NotificationUtil.consumePendingNotificationLaunch();
      router.go(RoutePaths.base);
      if (pendingLaunch != null && pendingLaunch.route != RoutePaths.base) {
        Future<void>.microtask(() {
          router.push(pendingLaunch.route, extra: pendingLaunch.extra);
        });
      }
      return;
    }
    _openWelcomeAfterTokenRelease(clearStaleSession: hadLocalFlag);
  }

  Future<void> _openWelcomeAfterTokenRelease({
    bool clearStaleSession = false,
  }) async {
    if (clearStaleSession) {
      await AppSessionManager.instance.clearAllSessionStates(
        context: mounted ? context : null,
      );
    }
    await FcmTokenService.releaseFcmTokenIfSessionClosed();
    if (!mounted) {
      return;
    }
    context.go(RoutePaths.welcome);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFFEF8F4),
          image: DecorationImage(
            fit: BoxFit.cover,
            image: AssetImage(Assets.v2.images.imgBg.path),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              child: Assets.v2.icons.icAppIconSvg.svg(
                height: 110.h,
                width: 110.w,
              ),
            ),
            14.spaceH,
            Assets.v2.icons.icLovingBrainText.svg(),
          ],
        ),
      ),
    );
  }
}
