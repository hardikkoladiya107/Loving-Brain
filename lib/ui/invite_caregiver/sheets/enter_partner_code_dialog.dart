import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/pending_invitation_manager.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

/// Shared dialog allowing a parent to enter a partner's 6-character share code
/// (e.g. `947DFF`), invitation ID, or invite link and inspect the preview.
Future<void> showEnterPartnerCodeDialog(
  BuildContext context, {
  bool replaceCurrentRoute = false,
}) async {
  await showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (BuildContext dialogContext) {
      return TextControllerScope(
        initialTexts: const <String>[''],
        builder: (BuildContext scopeContext, List<TextEditingController> ctrls) {
          final TextEditingController codeController = ctrls.first;
          String inlineError = '';
          return StatefulBuilder(
            builder: (BuildContext sbCtx, void Function(void Function()) setModalState) {
              return Dialog(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28.r),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 22.h),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 56.w,
                          height: 56.w,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F2FF),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.link_rounded,
                            color: secondaryColor,
                            size: 28.sp,
                          ),
                        ),
                        16.spaceH,
                        AppLocale.tr(
                          dialogContext,
                          LocaleKeys.enterPartnersCodeTitle,
                          "Enter partner's code",
                        ).appText(
                          fontSize: 22,
                          color: greyColor9,
                          fraunces: true,
                          textAlign: TextAlign.center,
                        ),
                        8.spaceH,
                        AppLocale.tr(
                          dialogContext,
                          LocaleKeys.enterPartnersCodePrompt,
                          'Ask your partner to open Invite partner and share their 6-character code or invite link.',
                        ).appText(
                          fontSize: 13.5,
                          color: greyColor,
                          textAlign: TextAlign.center,
                          height: 1.4,
                        ),
                        18.spaceH,
                        AppTextField(
                          controller: codeController,
                          error: inlineError.isNotEmpty ? inlineError : null,
                          onChanged: (_) {
                            if (inlineError.isNotEmpty) {
                              setModalState(() => inlineError = '');
                            }
                          },
                          hint: AppLocale.tr(
                            dialogContext,
                            LocaleKeys.partnerCodeHint,
                            'e.g. 947DFF or invite link',
                          ),
                          border: Border.all(color: const Color(0xFFE9E2DC)),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        18.spaceH,
                        AppButton(
                          height: 48.h,
                          padding: EdgeInsets.zero,
                          title: AppLocale.tr(
                            dialogContext,
                            LocaleKeys.continueWithCodeButton,
                            'Continue with code',
                          ),
                          backgroundColor: secondaryColor,
                          borderColor: secondaryColor,
                          textColor: Colors.white,
                          onTap: () async {
                            final String normalized =
                                CoParentInvitationHelpers.normalizeInviteCodeOrId(
                                  codeController.text,
                                );
                            if (normalized.length < 6) {
                              setModalState(() {
                                inlineError = AppLocale.tr(
                                  dialogContext,
                                  LocaleKeys.pleaseEnterPartnerCodeError,
                                  "Please enter your partner's 6-character code or invite link.",
                                );
                              });
                              return;
                            }
                            final UserModel? user = preferences.getUserModel();
                            final bool isLoggedIn =
                                (preferences.getBool(
                                      SharedPreference.isLogin,
                                    ) ??
                                    false) &&
                                (user?.uid?.trim().isNotEmpty ?? false);
                            if (!isLoggedIn) {
                              await PendingInvitationManager.save(
                                invitationId: normalized,
                                invitationEmail: user?.email ?? '',
                              );
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop();
                              }
                              if (context.mounted) {
                                context.go(RoutePaths.register);
                              }
                              return;
                            }
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            if (!context.mounted) {
                              return;
                            }
                            if (replaceCurrentRoute) {
                              context.pushReplacement(
                                RoutePaths.inviteRespond,
                                extra: <String, dynamic>{
                                  'invitationId': normalized,
                                },
                              );
                            } else {
                              context.push(
                                RoutePaths.inviteRespond,
                                extra: <String, dynamic>{
                                  'invitationId': normalized,
                                },
                              );
                            }
                          },
                        ),
                        10.spaceH,
                        AppButton(
                          height: 46.h,
                          padding: EdgeInsets.zero,
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.cancel,
                            'Cancel',
                          ),
                          backgroundColor: const Color(0xFFF8F5F2),
                          borderColor: const Color(0xFFE9E2DC),
                          textColor: greyColor9,
                          onTap: () => Navigator.of(dialogContext).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    },
  );
}
