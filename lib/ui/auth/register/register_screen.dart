import 'dart:io';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/pending_invitation_manager.dart';
import 'package:loving_brain/other/pending_invitation_nav.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

import '../../../gen/assets.gen.dart';
import '../../../manager/apple_sign_in/apple_signin_manager.dart';
import '../../../other/app_color.dart';
import '../../widget/app_text_field.dart';
import 'bloc/register_cubit.dart';
import 'bloc/register_state.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController phoneTextEditingController =
      TextEditingController();
  final TextEditingController emailTextEditingController =
      TextEditingController();
  RegisterCubit? _registerCubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registerCubit = context.read<RegisterCubit>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RegisterCubit>().init();
      if (PendingInvitationManager.hasPending()) {
        final String pendingTarget = PendingInvitationManager.getEmail();
        if (pendingTarget.isNotEmpty &&
            CoParentInvitationHelpers.isEmailRecipient(pendingTarget)) {
          emailTextEditingController.text = pendingTarget;
          context.read<RegisterCubit>().changeProps(
            emailAddress: pendingTarget,
            emailAddressError: '',
          );
        }
      }
    });
  }

  @override
  void dispose() {
    phoneTextEditingController.dispose();
    emailTextEditingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      builder: (context, state) {
        final String submittingMethod = context
            .read<RegisterCubit>()
            .submittingMethod;
        final bool isAppleLoading =
            state.isAuthSubmitting && submittingMethod == 'apple';
        final bool isGoogleLoading =
            state.isAuthSubmitting && submittingMethod == 'google';
        final bool isContinueLoading =
            state.isAuthSubmitting &&
            (submittingMethod == 'email' || submittingMethod == 'phone');

        if (phoneTextEditingController.value.text != state.phoneNumber) {
          phoneTextEditingController.value = phoneTextEditingController.value
              .copyWith(
                text: state.phoneNumber,
                selection: TextSelection.collapsed(
                  offset: min(
                    phoneTextEditingController.value.selection.start,
                    state.phoneNumber.length,
                  ),
                ),
              );
        }

        if (emailTextEditingController.value.text != state.emailAddress) {
          emailTextEditingController.value = emailTextEditingController.value
              .copyWith(
                text: state.emailAddress,
                selection: TextSelection.collapsed(
                  offset: min(
                    emailTextEditingController.value.selection.start,
                    state.emailAddress.length,
                  ),
                ),
              );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: PopScope(
            canPop: true,
            onPopInvokedWithResult: (bool didPop, Object? result) {
              if (didPop) {
                _registerCubit?.init();
              }
            },
            child: Container(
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
                  builder: (context, constraints) {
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
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  20.w,
                                  12.h,
                                  20.w,
                                  18.h,
                                ),
                                child: AppBackButton(
                                  onTap: () {
                                    context.read<RegisterCubit>().init();
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go(RoutePaths.welcome);
                                    }
                                  },
                                ),
                              ),
                              AppLocale.tr(
                                    context,
                                    LocaleKeys.letsGetYouSetUp,
                                    "Let’s get you set up",
                                  )
                                  .appText(
                                    fraunces: true,
                                    fontSize: 28,
                                    textAlign: TextAlign.start,
                                  )
                                  .appPadding(left: 20.r, right: 20.r),
                              AppLocale.tr(
                                    context,
                                    LocaleKeys.onlyAskWhatWeNeedSubtitle,
                                    "We only ask for what we need to make your first suggestion useful.",
                                  )
                                  .appText(
                                    textAlign: TextAlign.start,
                                    fontSize: 14,
                                    color: greyColor,
                                  )
                                  .appPadding(left: 20.r, right: 20.r),
                              21.spaceH,
                              AppTextField(
                                controller: phoneTextEditingController,
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.phoneNumberUpperLabel,
                                  "PHONE NUMBER",
                                ),
                                hint: AppLocale.tr(
                                  context,
                                  LocaleKeys.enterMobileNumberHint,
                                  "Enter mobile number",
                                ),
                                keyboardType: TextInputType.phone,
                                inputFormatters: <TextInputFormatter>[
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9+]'),
                                  ),
                                ],
                                onChanged: (val) {
                                  context.read<RegisterCubit>().changeProps(
                                    phoneNumber: val,
                                    phoneNumberError: '',
                                  );
                                },
                                error: state.phoneNumberError.isNotEmpty
                                    ? state.phoneNumberError
                                    : null,
                              ).appPadding(left: 20.r, right: 20.r),
                              16.spaceH,
                              AppTextField(
                                controller: emailTextEditingController,
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.emailUpperLabel,
                                  "EMAIL",
                                ),
                                hint: "you@example.com",
                                keyboardType: TextInputType.emailAddress,
                                onChanged: (val) {
                                  context.read<RegisterCubit>().changeProps(
                                    emailAddress: val,
                                    emailAddressError: '',
                                  );
                                },
                                error: state.emailAddressError.isNotEmpty
                                    ? state.emailAddressError
                                    : null,
                              ).appPadding(left: 20.r, right: 20.r),
                              28.spaceH,
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      color: greyColor2,
                                      height: 1.r,
                                    ),
                                  ),
                                  12.spaceW,
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.orWord,
                                    "or",
                                  ).appText(
                                    textAlign: TextAlign.start,
                                    fontSize: 14,
                                    color: greyColor,
                                  ),
                                  12.spaceW,
                                  Expanded(
                                    child: Container(
                                      color: greyColor2,
                                      height: 1.r,
                                    ),
                                  ),
                                ],
                              ).appPadding(left: 20.r, right: 20.r),
                              24.spaceH,
                              if (Platform.isIOS) ...[
                                AppButton(
                                  onTap: state.isAuthSubmitting
                                      ? null
                                      : () {
                                          FocusScope.of(context).unfocus();
                                          context
                                              .read<RegisterCubit>()
                                              .signInWithApple();
                                        },
                                  backgroundColor: const Color(0xFF1F222A),
                                  isLoading: isAppleLoading,
                                  loaderColor: Colors.white,
                                  widget: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16.w,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Assets.v2.icons.icAppleIcon.image(
                                          color: Colors.white,
                                          height: 24.r,
                                          width: 24.r,
                                        ),
                                        10.spaceW,
                                        Flexible(
                                          child:
                                              AppLocale.tr(
                                                context,
                                                LocaleKeys.continueWithApple,
                                                "Continue with Apple",
                                              ).appText(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                14.spaceH,
                              ],
                              AppButton(
                                onTap: state.isAuthSubmitting
                                    ? null
                                    : () {
                                        FocusScope.of(context).unfocus();
                                        context
                                            .read<RegisterCubit>()
                                            .googleAuthenticate();
                                      },
                                backgroundColor: const Color(0xFF1F222A),
                                isLoading: isGoogleLoading,
                                loaderColor: Colors.white,
                                widget: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16.w,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Assets.v2.icons.icGoogleIcon.image(
                                        height: 24.r,
                                        width: 24.r,
                                      ),
                                      10.spaceW,
                                      Flexible(
                                        child:
                                            AppLocale.tr(
                                              context,
                                              LocaleKeys.continueWithGoogle,
                                              "Continue with Google",
                                            ).appText(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              24.spaceH,
                              AppButton(
                                onTap: state.isAuthSubmitting
                                    ? null
                                    : () {
                                        FocusScope.of(context).unfocus();
                                        context.read<RegisterCubit>().sendOtp();
                                      },
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.continueBtn,
                                  "Continue",
                                ),
                                isLoading: isContinueLoading,
                              ),
                              16.spaceH,
                              Center(
                                child: RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: getTextStyle(
                                      color: greyColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    children: <InlineSpan>[
                                      TextSpan(
                                        text: AppLocale.tr(
                                          context,
                                          LocaleKeys.byContinuingAgreePrefix,
                                          "By continuing, you agree to our\n",
                                        ),
                                      ),
                                      TextSpan(
                                        text: AppLocale.tr(
                                          context,
                                          LocaleKeys.termsConditions,
                                          "Terms & Conditions",
                                        ),
                                        style: getTextStyle(
                                          color: primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          textDecoration:
                                              TextDecoration.underline,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () {
                                            if (!mounted) return;
                                            context.push(RoutePaths.terms);
                                          },
                                      ),
                                      TextSpan(
                                        text:
                                            " ${AppLocale.tr(context, LocaleKeys.and, 'and')} ",
                                      ),
                                      TextSpan(
                                        text: AppLocale.tr(
                                          context,
                                          LocaleKeys.privacyPolicy,
                                          "Privacy Policy",
                                        ),
                                        style: getTextStyle(
                                          color: primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          textDecoration:
                                              TextDecoration.underline,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () {
                                            if (!mounted) return;
                                            context.push(RoutePaths.privacy);
                                          },
                                      ),
                                      const TextSpan(text: "."),
                                    ],
                                  ),
                                ).appPadding(left: 20.r, right: 20.r),
                              ),
                              28.spaceH,
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
      listener: (context, state) {
        state.apiResultStatus.whenOrNull(
          data: (data) async {
            if (data is Map<String, dynamic> &&
                (data['uid']?.toString().trim().isNotEmpty ?? false)) {
              final UserModel userModel = UserModel.fromJson(data);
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

              await preferences.putBool(SharedPreference.isLogin, true);
              if (!context.mounted) return;
              final bool handledInvite = await navigateForPendingInvitation(
                context: context,
                userModel: userModel,
                router: router,
              );
              if (handledInvite) return;

              if (!context.mounted) return;
              if (userModel.isOnboardingCompleted) {
                router.go(RoutePaths.base);
              } else {
                router.go(RoutePaths.onboarding);
              }
            } else {
              final String destination = state.isPhoneAuth
                  ? state.phoneNumber.trim()
                  : state.emailAddress.trim();
              final bool isPhone = state.isPhoneAuth;
              final String verificationId = state.phoneVerificationId;
              final int? resendToken = state.phoneResendToken;
              final String linkedEmail = state.linkedEmail;
              final String linkedPhone = state.linkedPhone;

              if (!context.mounted) {
                return;
              }
              context.read<RegisterCubit>().changeProps(
                apiResultStatus: const ApiResultStatus.initial(),
              );
              context.push(
                RoutePaths.otp,
                extra: <String, dynamic>{
                  'destination': destination,
                  'verificationId': verificationId,
                  'resendToken': resendToken,
                  'isPhoneAuth': isPhone,
                  'linkedEmail': linkedEmail,
                  'linkedPhone': linkedPhone,
                },
              );
            }
          },
          error: (error) {
            if (!context.mounted) {
              return;
            }
            final String message = error.toString().replaceAll(
              "Exception: ",
              "",
            );
            final bool isCancelled = isSilentSignInCancellation(message);
            context.read<RegisterCubit>().changeProps(
              apiResultStatus: const ApiResultStatus.initial(),
            );
            if (isCancelled) return;
            showSnackBar(message: message, type: SnackBarType.ERROR);
          },
        );
      },
    );
  }
}
