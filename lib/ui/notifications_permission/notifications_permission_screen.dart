import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/ui/widget/action_consent_screen.dart';

import 'bloc/notifications_permission_cubit.dart';
import 'bloc/notifications_permission_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 72: Notification Permission Explainer.
/// Conforms to AGENTS.md §5.1.
class NotificationsPermissionScreen extends StatefulWidget {
  const NotificationsPermissionScreen({super.key});

  @override
  State<NotificationsPermissionScreen> createState() =>
      _NotificationsPermissionScreenState();
}

class _NotificationsPermissionScreenState
    extends State<NotificationsPermissionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationsPermissionCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      NotificationsPermissionCubit,
      NotificationsPermissionState
    >(
      listener: (BuildContext context, NotificationsPermissionState state) {},
      builder: (BuildContext context, NotificationsPermissionState state) {
        return ActionConsentScreen(
          headerImage: Image.asset(
            Assets.v2.images.imgBrainyHome.path,
            width: 140.w,
            height: 140.w,
            fit: BoxFit.contain,
          ),
          title: AppLocale.tr(
            context,
            LocaleKeys.notifPermTitle,
            "Can we send you a nudge?",
          ),
          subtitle: AppLocale.tr(
            context,
            LocaleKeys.notifPermSubtitle,
            "Only when it's genuinely useful we'd rather send less.",
          ),
          checklist: <String>[
            AppLocale.tr(
              context,
              LocaleKeys.notifPermBullet1,
              "A reminder as the wind-down window approaches",
            ),
            AppLocale.tr(
              context,
              LocaleKeys.notifPermBullet2,
              "A note when your weekly review is ready",
            ),
            AppLocale.tr(
              context,
              LocaleKeys.notifPermBullet3,
              "Never a message about a missed day or a broken streak",
            ),
          ],
          footerNote: AppLocale.tr(
            context,
            LocaleKeys.changeAnytimeInSettings,
            "You can change this any time in Settings.",
          ),
          primaryButtonText: AppLocale.tr(
            context,
            LocaleKeys.allowNotifications,
            "Allow notifications",
          ),
          onPrimaryAction: () async {
            final bool granted = await context
                .read<NotificationsPermissionCubit>()
                .grantPermission();
            if (context.mounted) {
              AppBackButton.popOrHome(context, result: granted);
            }
          },
          secondaryButtonText: AppLocale.tr(
            context,
            LocaleKeys.notNow,
            "Not now",
          ),
          onSecondaryAction: () =>
              AppBackButton.popOrHome(context, result: false),
        );
      },
    );
  }
}
