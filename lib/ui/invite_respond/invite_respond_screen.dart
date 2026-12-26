import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/locale_refresh.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/pending_invitation_manager.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/enter_partner_code_dialog.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';

import 'bloc/invite_respond_cubit.dart';
import 'bloc/invite_respond_state.dart';

class InviteRespondScreen extends StatefulWidget {
  const InviteRespondScreen({super.key, this.invitationId});

  final String? invitationId;

  @override
  State<InviteRespondScreen> createState() => _InviteRespondScreenState();
}

class _InviteRespondScreenState extends State<InviteRespondScreen> {
  Widget _detailsCard(BuildContext context, InviteRespondState state) {
    final String childName = state.childNames.trim();
    final String email = state.invitedEmailMasked.trim();
    final String role = state.role.trim();
    final List<Widget> rows = <Widget>[
      if (childName.isNotEmpty)
        _detailRow(
          label: AppLocale.tr(context, LocaleKeys.caringForUpper, 'CARING FOR'),
          value: childName,
        ),
      if (email.isNotEmpty)
        _detailRow(
          label: AppLocale.tr(context, LocaleKeys.invitedAsUpper, 'INVITED AS'),
          value: email,
        ),
      if (role.isNotEmpty)
        _detailRow(
          label: AppLocale.tr(context, LocaleKeys.yourRoleUpper, 'YOUR ROLE'),
          value: role,
          badge: true,
        ),
    ];
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE9E2DC)),
      ),
      child: Column(
        children: <Widget>[
          for (int index = 0; index < rows.length; index++) ...<Widget>[
            rows[index],
            if (index != rows.length - 1)
              Divider(
                height: 1.h,
                thickness: 1.h,
                color: const Color(0xFFF0E8E2),
              ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow({
    required String label,
    required String value,
    bool badge = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Row(
        children: <Widget>[
          Expanded(
            child: label.appText(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: greyColor6,
              letterSpacing: 0.6,
              textAlign: TextAlign.start,
            ),
          ),
          12.spaceW,
          if (badge)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: indigoLight,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: value.appText(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: secondaryColor,
                letterSpacing: 0,
                textAlign: TextAlign.start,
              ),
            )
          else
            Flexible(
              child: value.appText(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: greyColor9,
                letterSpacing: 0,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  void _leaveRespondScreen(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final UserModel? user = preferences.getUserModel();
    final bool isLoggedIn =
        (preferences.getBool(SharedPreference.isLogin) ?? false) &&
        (user?.uid?.trim().isNotEmpty ?? false);
    if (!isLoggedIn) {
      context.go(RoutePaths.welcome);
      return;
    }
    final bool isOnboarded = user?.isOnboardingCompleted ?? false;
    context.go(isOnboarded ? RoutePaths.base : RoutePaths.onboarding);
  }

  Widget _buildErrorRecoveryCard(
    BuildContext context,
    InviteRespondState state,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(22.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 52.w,
            height: 52.w,
            decoration: BoxDecoration(
              color: orangeLightColor.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.link_off_rounded,
              color: primaryColor,
              size: 26.sp,
            ),
          ),
          14.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.inviteCodeNotValidHeading,
            'Unable to load invite',
          ).appText(
            fontSize: 19,
            fraunces: true,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.center,
          ),
          8.spaceH,
          state.previewError.appText(
            fontSize: 13.5,
            color: greyColor6,
            textAlign: TextAlign.center,
            height: 1.4,
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String id =
          (widget.invitationId ?? PendingInvitationManager.getId()).trim();
      context.read<InviteRespondCubit>().init(invitationId: id);
    });
  }

  @override
  void dispose() {
    unawaited(EasyLoading.dismiss(animation: false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InviteRespondCubit, InviteRespondState>(
      listener: (BuildContext context, InviteRespondState state) {
        state.previewStatus.whenOrNull(
          data: (_) {
            unawaited(EasyLoading.dismiss(animation: false));
          },
          error: (_) {
            unawaited(EasyLoading.dismiss(animation: false));
          },
        );
        state.actionStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic data) async {
            EasyLoading.dismiss();
            await PendingInvitationManager.clear();
            if (!context.mounted) return;
            final String payload = data?.toString() ?? '';
            if (payload == 'rejected') {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.invitationDeclinedToast,
                  'Invitation declined',
                ),
                type: SnackBarType.SUCCESS,
              );
              _leaveRespondScreen(context);
              return;
            }
            try {
              context.read<OnboardingCubit>().refreshLinkedChildState();
            } catch (_) {}
            LocaleRefresh.refreshAll(context);
            final UserModel? user = preferences.getUserModel();
            final bool onboarded = user?.isOnboardingCompleted ?? false;
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.coParentInvitationAcceptedSuccess,
                "You've successfully accepted the co-parent invitation!",
              ),
              type: SnackBarType.SUCCESS,
            );
            if (!onboarded) {
              context.go(RoutePaths.onboarding);
            } else {
              context.go(RoutePaths.base);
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
      builder: (BuildContext context, InviteRespondState state) {
        final InviteRespondCubit cubit = context.read<InviteRespondCubit>();
        final bool hasPreviewError =
            !state.isLoadingPreview && state.previewError.trim().isNotEmpty;
        final bool canRespond =
            !state.isLoadingPreview &&
            !hasPreviewError &&
            state.status == 'REQUESTED';
        final String childName = state.childNames.trim().isNotEmpty
            ? state.childNames.trim()
            : AppLocale.tr(
                context,
                LocaleKeys.theirChildFallback,
                'their child',
              );
        final String intro = state.fromParentName.trim().isNotEmpty
            ? AppLocale.tr(
                context,
                LocaleKeys.fromParentInvitedYouCareFor,
                '${state.fromParentName.trim()} invited you to care for $childName.',
                namedArgs: <String, String>{
                  'parentName': state.fromParentName.trim(),
                  'childName': childName,
                },
              )
            : AppLocale.tr(
                context,
                LocaleKeys.reviewInvitationAcceptDeclineSub,
                'Review this invitation and choose accept or decline.',
              );
        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: <Widget>[
              Positioned(
                left: -150.w,
                top: -150.h,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      12.spaceH,
                      AppBackButton(onTap: () => _leaveRespondScreen(context)),
                      24.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.coParentInvitationTitle,
                        'Co-parent invitation',
                      ).appText(
                        fraunces: true,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: greyColor9,
                        textAlign: TextAlign.start,
                        letterSpacing: 0,
                      ),
                      if (state.isLoadingPreview)
                        const Expanded(child: AppLoadingIndicator())
                      else if (hasPreviewError) ...<Widget>[
                        20.spaceH,
                        _buildErrorRecoveryCard(context, state),
                        const Spacer(),
                        AppButton(
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.tryAnotherCodeBtn,
                            'Try another code',
                          ),
                          padding: EdgeInsets.zero,
                          backgroundColor: secondaryColor,
                          borderColor: secondaryColor,
                          onTap: () => showEnterPartnerCodeDialog(
                            context,
                            replaceCurrentRoute: true,
                          ),
                        ),
                        12.spaceH,
                        AppButton(
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.goBackAction,
                            'Go back',
                          ),
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.white,
                          borderColor: const Color(0xFFE9E2DC),
                          textColor: greyColor9,
                          onTap: () => _leaveRespondScreen(context),
                        ),
                      ] else ...<Widget>[
                        10.spaceH,
                        intro.appText(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: greyColor,
                          textAlign: TextAlign.start,
                          letterSpacing: 0,
                          height: 1.4,
                        ),
                        20.spaceH,
                        _detailsCard(context, state),
                        const Spacer(),
                      ],
                      if (canRespond) ...<Widget>[
                        AppButton(
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.acceptInvitationBtn,
                            'Accept invitation',
                          ),
                          padding: EdgeInsets.zero,
                          onTap: () => cubit.accept(),
                        ),
                        12.spaceH,
                        AppButton(
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.decline,
                            'Decline',
                          ),
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.white,
                          borderColor: const Color(0xFFE9E2DC),
                          textColor: greyColor9,
                          onTap: () => cubit.reject(),
                        ),
                      ],
                      24.spaceH,
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
