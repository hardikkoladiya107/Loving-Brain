import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/info_box.dart';
import 'package:loving_brain/ui/widget/status_pill.dart';
import 'package:share_plus/share_plus.dart';

import 'bloc/invite_pending_cubit.dart';
import 'bloc/invite_pending_state.dart';

/// Screen 56: Invite Pending.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class InvitePendingScreen extends StatefulWidget {
  final String? invitationId;
  final String? recipientEmail;
  final String? role;
  final String? childName;

  const InvitePendingScreen({
    super.key,
    this.invitationId,
    this.recipientEmail,
    this.role,
    this.childName,
  });

  @override
  State<InvitePendingScreen> createState() => _InvitePendingScreenState();
}

class _InvitePendingScreenState extends State<InvitePendingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InvitePendingCubit>().init(
        invitationId: widget.invitationId,
        recipient: widget.recipientEmail,
        role: widget.role,
        childName: widget.childName,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InvitePendingCubit, InvitePendingState>(
      listener: (BuildContext context, InvitePendingState state) {
        state.actionStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic data) {
            EasyLoading.dismiss();
            if (data == 'invite_resent') {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.inviteResentToEmailToast,
                  "Invite resent to ${state.recipientEmail}",
                  namedArgs: <String, String>{'email': state.recipientEmail},
                ),
                type: SnackBarType.SUCCESS,
              );
            } else if (data == 'invite_cancelled') {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.invitationCancelledToast,
                  "Invitation cancelled",
                ),
                type: SnackBarType.SUCCESS,
              );
              AppBackButton.popOrHome(context);
            }
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, InvitePendingState state) {
        final InvitePendingCubit cubit = context.read<InvitePendingCubit>();

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.w,
                top: -150.h,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              // Bottom Right Glow
              Positioned(
                right: -150.w,
                bottom: 0,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: InkWell(
                        onTap: () => AppBackButton.popOrHome(context),
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            color: darkBlue,
                            size: 24.sp,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.invitePendingTitle,
                            "Invite pending",
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(20.r),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StatusPill.pending(),
                                16.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.inviteSentToRoleHeading,
                                  "Invite sent to ${state.role.isNotEmpty ? state.role : AppLocale.tr(context, LocaleKeys.roleCaregiver, 'Caregiver')}",
                                  namedArgs: <String, String>{
                                    'role': state.role.isNotEmpty
                                        ? state.role
                                        : AppLocale.tr(
                                            context,
                                            LocaleKeys.roleCaregiver,
                                            'Caregiver',
                                          ),
                                  },
                                ).appText(
                                  fontSize: 20,
                                  color: greyColor9,
                                  fraunces: true,
                                ),
                                8.spaceH,
                                (state.recipientEmail.trim().isNotEmpty
                                        ? AppLocale.tr(
                                            context,
                                            LocaleKeys
                                                .sentToEmailLetKnowAcceptDesc,
                                            "Sent to ${state.recipientEmail}. We'll let you know as soon as they accept.",
                                            namedArgs: <String, String>{
                                              'email': state.recipientEmail,
                                            },
                                          )
                                        : AppLocale.tr(
                                            context,
                                            LocaleKeys
                                                .wellLetKnowAsSoonAcceptDesc,
                                            "We'll let you know as soon as they accept.",
                                          ))
                                    .appText(
                                      fontSize: 14,
                                      color: greyColor6,
                                      textAlign: TextAlign.start,
                                    ),
                                if (state.invitationId.trim().isNotEmpty) ...[
                                  12.spaceH,
                                  InkWell(
                                    onTap: () {
                                      final String link =
                                          CoParentInvitationHelpers.buildInvitationLink(
                                            state.invitationId,
                                          );
                                      Clipboard.setData(
                                        ClipboardData(text: link),
                                      );
                                      showSnackBar(
                                        message: AppLocale.tr(
                                          context,
                                          LocaleKeys.inviteLinkCopiedToast,
                                          "Invite link copied to clipboard",
                                        ),
                                        type: SnackBarType.SUCCESS,
                                      );
                                    },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.copy,
                                          size: 16.sp,
                                          color: primaryColor,
                                        ),
                                        6.spaceW,
                                        Flexible(
                                          child:
                                              AppLocale.tr(
                                                context,
                                                LocaleKeys.copyInviteLinkBtn,
                                                "Copy invite link",
                                              ).appText(
                                                fontSize: 13,
                                                color: primaryColor,
                                                fontWeight: FontWeight.w600,
                                                textAlign: TextAlign.start,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          12.spaceH,
                          InfoBox.white(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.whatTheyWillSeeWhenJoinHeading,
                              "What they'll see when they join",
                            ),
                            body: state.sharedCategories.isNotEmpty
                                ? state.sharedCategories.join(' · ')
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys
                                        .sleepUpdatesTodaysPlanNothingElseDesc,
                                    "Sleep updates and today's plan. Nothing else, unless you change it.",
                                  ),
                          ),
                          12.spaceH,
                          InfoBox(
                            iconData: null,
                            textColor: primaryColor,
                            backgroundColor: softPeachOrange,
                            body: AppLocale.tr(
                              context,
                              LocaleKeys.invitesExpireInDaysNote,
                              "Invites expire after ${state.daysUntilExpiry} days. Nothing is shared until they accept.",
                              namedArgs: <String, String>{
                                'days': '${state.daysUntilExpiry}',
                              },
                            ),
                          ),
                          180.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context, state, cubit),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    InvitePendingState state,
    InvitePendingCubit cubit,
  ) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: 32.h,
          bottom: 32.h,
          left: 20.w,
          right: 20.w,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFEF8F4).withValues(alpha: 0.0),
              const Color(0xFFFEF8F4),
              const Color(0xFFFEF8F4),
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        child: Column(
          children: [
            if (state.invitationId.trim().isNotEmpty) ...[
              AppButton(
                title: AppLocale.tr(
                  context,
                  LocaleKeys.shareInviteLinkBtn,
                  "Share invite link",
                ),
                onTap: () {
                  final String link =
                      CoParentInvitationHelpers.buildInvitationLink(
                        state.invitationId,
                      );
                  SharePlus.instance.share(
                    ShareParams(
                      text: AppLocale.tr(
                        context,
                        LocaleKeys.shareInviteLinkMessageBody,
                        "Join me on Loving Brain to care for ${state.childName}: $link",
                        namedArgs: <String, String>{
                          'childName': state.childName,
                          'link': link,
                        },
                      ),
                      subject: AppLocale.tr(
                        context,
                        LocaleKeys.joinMeOnLovingBrainInviteSubject,
                        "Join me on Loving Brain",
                      ),
                    ),
                  );
                },
              ),
              12.spaceH,
            ],
            if (state.recipientEmail.trim().contains('@')) ...[
              AppButton(
                title: state.isResending
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.resendingBtn,
                        "Resending...",
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.resendEmailInviteBtn,
                        "Resend email invite",
                      ),
                backgroundColor: Colors.white,
                textColor: greyColor9,
                onTap: state.isResending
                    ? () {}
                    : () {
                        cubit.resendInvite();
                      },
              ),
              16.spaceH,
            ],
            BaseButton(
              onTap: () => _showCancelInviteDialog(context, cubit),
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.cancelInviteBtn,
                    "Cancel invite",
                  ).appText(
                    fontSize: 16,
                    color: greyColor,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCancelInviteDialog(BuildContext context, InvitePendingCubit cubit) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.cancel_outlined,
                    color: const Color(0xFFD84315),
                    size: 26.sp,
                  ),
                ),
                16.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.cancelInviteQuestion,
                  "Cancel invite?",
                ).appText(fontSize: 20, color: greyColor9, fraunces: true),
                8.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.cancelInviteConfirmDesc,
                  "Are you sure you want to cancel this pending invitation? The invite link will no longer work.",
                ).appText(
                  fontSize: 14,
                  color: greyColor,
                  textAlign: TextAlign.center,
                  height: 1.4,
                ),
                20.spaceH,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        height: 44.h,
                        padding: EdgeInsets.zero,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8.w),
                        fontSize: 13.sp,
                        title: AppLocale.tr(
                          dialogContext,
                          LocaleKeys.keepInviteBtn,
                          'Keep invite',
                        ),
                        backgroundColor: const Color(0xFFF8F5F2),
                        borderColor: const Color(0xFFE9E2DC),
                        textColor: greyColor9,
                        onTap: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    12.spaceW,
                    Expanded(
                      child: AppButton(
                        height: 44.h,
                        padding: EdgeInsets.zero,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8.w),
                        fontSize: 13.sp,
                        title: AppLocale.tr(
                          dialogContext,
                          LocaleKeys.cancelInviteBtn,
                          'Cancel invite',
                        ),
                        backgroundColor: const Color(0xFFD84315),
                        borderColor: const Color(0xFFD84315),
                        textColor: Colors.white,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          cubit.cancelInvite();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
