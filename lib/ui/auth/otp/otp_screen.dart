import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/pending_invitation_nav.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/auth/register/bloc/register_cubit.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_otp_field.dart';
import 'package:loving_brain/ui/widget/base_button.dart';

import 'bloc/otp_cubit.dart';
import 'bloc/otp_state.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    this.destination,
    this.verificationId,
    this.resendToken,
    this.isPhoneAuth = false,
    this.linkedEmail,
    this.linkedPhone,
  });

  final String? destination;
  final String? verificationId;
  final int? resendToken;
  final bool isPhoneAuth;
  final String? linkedEmail;
  final String? linkedPhone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) return;
      context.read<OtpCubit>().init(
        destination: widget.destination,
        verificationId: widget.verificationId,
        resendToken: widget.resendToken,
        isPhoneAuth: widget.isPhoneAuth,
        linkedEmail: widget.linkedEmail,
        linkedPhone: widget.linkedPhone,
      );
    });
  }

  @override
  void dispose() {
    if (EasyLoading.isShow) {
      unawaited(EasyLoading.dismiss(animation: false));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OtpCubit, OtpState>(
      listener: (BuildContext context, OtpState state) {
        state.verifyStatus.whenOrNull(
          data: (dynamic data) async {
            EasyLoading.dismiss();
            if (data is! Map) {
              return;
            }
            try {
              final UserModel userModel = UserModel.fromJson(
                Map<String, dynamic>.from(data),
              );
              await preferences.saveUserModel(userModel);
              CarePartnerRepo.instance.clearCache();
              MembershipRepo.instance.clearSessionCache();
              MentorshipRepo.instance.clearSessionCaches();
              if (!context.mounted) return;
              await AppLocale.syncFromUserIfUnset(
                context,
                userModel.preferredLanguage,
              );
              if (!context.mounted) return;
              final GoRouter router = GoRouter.of(context);
              AppSessionManager.instance.resetAllCubits(context);
              context.read<RegisterCubit>().clearFields();

              await preferences.putBool(SharedPreference.isLogin, true);
              if (!context.mounted) return;
              final bool handledInvite = await navigateForPendingInvitation(
                context: context,
                userModel: userModel,
                router: router,
              );
              if (handledInvite) return;

              if (!context.mounted) return;
              if (!userModel.isOnboardingCompleted) {
                router.go(RoutePaths.onboarding);
              } else {
                router.go(RoutePaths.base);
              }
            } catch (e) {
              if (!context.mounted) return;
              showSnackBar(
                message: e.toString().replaceAll('Exception: ', ''),
                type: SnackBarType.ERROR,
              );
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

        state.resendStatus.whenOrNull(
          loading: () {
            EasyLoading.show();
          },
          data: (dynamic _) {
            EasyLoading.dismiss();
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.verificationCodeResent,
                'Verification code resent successfully',
              ),
              type: SnackBarType.SUCCESS,
            );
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
      builder: (BuildContext context, OtpState state) {
        const int codeLength = 6;
        final String subtitle = state.destination.isNotEmpty
            ? AppLocale.tr(
                context,
                LocaleKeys.otpSentWithLengthTo,
                "We’ve sent a $codeLength digit verification code to ${state.destination}.",
                namedArgs: <String, String>{
                  'length': '$codeLength',
                  'destination': state.destination,
                },
              )
            : AppLocale.tr(
                context,
                LocaleKeys.otpSentWithLengthGeneric,
                "We’ve sent a $codeLength digit verification code.",
                namedArgs: <String, String>{'length': '$codeLength'},
              );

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
            child: SafeArea(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                20.w,
                                12.h,
                                20.w,
                                18.h,
                              ),
                              child: AppBackButton(
                                onTap: () {
                                  if (context.canPop()) {
                                    context.pop();
                                  }
                                },
                              ),
                            ),
                            AppLocale.tr(
                                  context,
                                  LocaleKeys.enterOtp,
                                  "Enter OTP",
                                )
                                .appText2(
                                  fontSize: 28,
                                  textAlign: TextAlign.start,
                                )
                                .appPadding(left: 20.r, right: 20.r),
                            subtitle
                                .appText(
                                  textAlign: TextAlign.start,
                                  fontSize: 14,
                                  color: greyColor,
                                )
                                .appPadding(left: 20.r, right: 20.r),
                            28.spaceH,
                            AppOtpField(
                              length: codeLength,
                              boxWidth: 44.w,
                              boxHeight: 52.h,
                              spacing: 8.w,
                              value: state.otpCode,
                              hasError: state.otpError.isNotEmpty,
                              activeBorderColor: secondaryColor,
                              onChanged: (String value) {
                                context.read<OtpCubit>().onOtpChanged(value);
                              },
                              onCompleted: (String value) {
                                context.read<OtpCubit>().onOtpChanged(value);
                                context.read<OtpCubit>().verifyOtp();
                              },
                            ).appPadding(left: 20.r, right: 20.r),
                            if (state.otpError.isNotEmpty) ...<Widget>[
                              10.spaceH,
                              state.otpError
                                  .appText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.red,
                                    textAlign: TextAlign.start,
                                  )
                                  .appPadding(left: 20.r, right: 20.r),
                            ],
                            16.spaceH,
                            if (state.isLocked)
                              AppLocale.tr(
                                    context,
                                    LocaleKeys.lockedForSeconds,
                                    "Locked for ${state.lockoutSeconds}s",
                                    namedArgs: <String, String>{
                                      'seconds': '${state.lockoutSeconds}',
                                    },
                                  )
                                  .appText(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w600,
                                  )
                                  .appPadding(left: 20.r, right: 20.r)
                            else if (state.canResend)
                              BaseButton(
                                onTap: () =>
                                    context.read<OtpCubit>().resendOtp(),
                                child:
                                    AppLocale.tr(
                                          context,
                                          LocaleKeys.resendOtp,
                                          "Resend OTP",
                                        )
                                        .appText(
                                          fontWeight: FontWeight.w700,
                                          color: secondaryColor,
                                        )
                                        .appPadding(left: 20.r, right: 20.r),
                              )
                            else
                              AppLocale.tr(
                                context,
                                LocaleKeys.retryInSeconds,
                                "Retry in ${state.resendCountdown}s",
                                namedArgs: <String, String>{
                                  'seconds': '${state.resendCountdown}',
                                },
                              ).appText().appPadding(left: 20.r, right: 20.r),
                            (state.isPhoneAuth
                                    ? AppLocale.tr(
                                        context,
                                        LocaleKeys.checkMobileEntered,
                                        "Kindly check if mobile number entered is correct",
                                      )
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys.checkEmailEntered,
                                        "Kindly check if email entered is correct",
                                      ))
                                .appText(
                                  textAlign: TextAlign.start,
                                  color: greyColor6,
                                  fontSize: 14,
                                )
                                .appPadding(left: 20.r, right: 20.r),
                            if ((state.isPhoneAuth &&
                                    state.linkedEmail.isNotEmpty) ||
                                (!state.isPhoneAuth &&
                                    state.linkedPhone.isNotEmpty)) ...<Widget>[
                              12.spaceH,
                              BaseButton(
                                onTap: () => context
                                    .read<OtpCubit>()
                                    .switchToAlternativeOtp(),
                                child:
                                    (state.isPhoneAuth
                                            ? AppLocale.tr(
                                                context,
                                                LocaleKeys
                                                    .verifyViaEmailInstead,
                                                "Didn't get SMS? Verify via email (${state.linkedEmail}) instead",
                                                namedArgs: <String, String>{
                                                  'target': state.linkedEmail,
                                                },
                                              )
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys.verifyViaSmsInstead,
                                                "Didn't get email? Verify via SMS (${state.linkedPhone}) instead",
                                                namedArgs: <String, String>{
                                                  'target': state.linkedPhone,
                                                },
                                              ))
                                        .appText(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: secondaryColor,
                                          textAlign: TextAlign.start,
                                        )
                                        .appPadding(left: 20.r, right: 20.r),
                              ),
                            ],
                            const Spacer(),
                            24.spaceH,
                            AppButton(
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                context.read<OtpCubit>().verifyOtp();
                              },
                              title: state.isLocked
                                  ? AppLocale.tr(
                                      context,
                                      LocaleKeys.lockedShortSeconds,
                                      "Locked (${state.lockoutSeconds}s)",
                                      namedArgs: <String, String>{
                                        'seconds': '${state.lockoutSeconds}',
                                      },
                                    )
                                  : AppLocale.tr(
                                      context,
                                      LocaleKeys.continueBtn,
                                      "Continue",
                                    ),
                              isLoading: state.isSubmitting,
                            ),
                            32.spaceH,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
