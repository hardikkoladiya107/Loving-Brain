import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/widget/action_consent_screen.dart';

import 'bloc/microphone_permission_cubit.dart';
import 'bloc/microphone_permission_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 73: Microphone Permission Explainer.
/// Conforms to AGENTS.md §5.1.
class MicrophonePermissionScreen extends StatefulWidget {
  const MicrophonePermissionScreen({super.key});

  @override
  State<MicrophonePermissionScreen> createState() =>
      _MicrophonePermissionScreenState();
}

class _MicrophonePermissionScreenState
    extends State<MicrophonePermissionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MicrophonePermissionCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MicrophonePermissionCubit, MicrophonePermissionState>(
      listener: (BuildContext context, MicrophonePermissionState state) {},
      builder: (BuildContext context, MicrophonePermissionState state) {
        return ActionConsentScreen(
          headerImage: Image.asset(
            Assets.v2.images.imgCuteCloud.path,
            width: 140.w,
            height: 140.w,
            fit: BoxFit.contain,
          ),
          title: AppLocale.tr(
            context,
            LocaleKeys.micPermTitle,
            "Can we use the\nmicrophone?",
          ),
          subtitle: AppLocale.tr(
            context,
            LocaleKeys.micPermSubtitle,
            "So you can talk to Brainy and record notes with\none hand free.",
          ),
          checklist: <String>[
            AppLocale.tr(
              context,
              LocaleKeys.micPermBullet1,
              "Record a quick note without typing",
            ),
            AppLocale.tr(
              context,
              LocaleKeys.micPermBullet2,
              "Ask Brainy a question out loud",
            ),
            AppLocale.tr(
              context,
              LocaleKeys.micPermBullet3,
              "Recordings are only made while you're holding the button",
            ),
          ],
          footerNote: AppLocale.tr(
            context,
            LocaleKeys.changeAnytimeInSettings,
            "You can change this any time in Settings.",
          ),
          primaryButtonText: AppLocale.tr(
            context,
            LocaleKeys.allowMicrophone,
            "Allow microphone",
          ),
          onPrimaryAction: () async {
            final bool granted = await context
                .read<MicrophonePermissionCubit>()
                .grantPermission();
            if (!granted && context.mounted) {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.micPermissionDeniedSettings,
                  'Microphone access is turned off. Enable Microphone in device Settings to talk to Brainy.',
                ),
                type: SnackBarType.ERROR,
              );
            }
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
