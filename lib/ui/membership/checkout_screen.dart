import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/bloc/membership_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Checkout summary screen matching Mockups 20 & 21:
/// - Cleanly distinguishes recurring Plus (`₹499 / month`) from one-time
///   Rest Together (`₹5,499` + `No recurring charge`)
/// - Handles failed/cancelled payments without charging and lets parent retry.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    this.itemKind = CheckoutItemKind.plusSubscription,
  });

  final CheckoutItemKind itemKind;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _termsExpanded = false;
  bool _submitting = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MembershipCubit>().init();
    });
  }

  @override
  void dispose() {
    EasyLoading.dismiss();
    super.dispose();
  }

  Future<void> _onContinueToPayment(MembershipCubit cubit) async {
    if (_submitting) {
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = '';
    });
    try {
      final bool ok = await cubit.completeCheckout(widget.itemKind);
      if (!mounted) {
        return;
      }
      if (ok) {
        context.pushReplacement(
          RoutePaths.paymentSuccess,
          extra: widget.itemKind,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRestTogether =
        widget.itemKind == CheckoutItemKind.restTogetherProgram;

    return BlocConsumer<MembershipCubit, MembershipState>(
      listener: (BuildContext context, MembershipState state) {
        state.checkoutStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (_) => EasyLoading.dismiss(),
          error: (Exception error) {
            EasyLoading.dismiss();
            if (!mounted) {
              return;
            }
            final String clean = error.toString().replaceAll('Exception: ', '');
            setState(() => _errorMessage = clean);
            showSnackBar(message: clean, type: SnackBarType.ERROR);
          },
        );
      },
      builder: (BuildContext context, MembershipState state) {
        final MembershipCubit cubit = context.read<MembershipCubit>();
        final MembershipConfig config = state.config;
        final int amount = isRestTogether
            ? config.restTogetherPriceInr
            : config.plusMonthlyPriceInr;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 14.h),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF0E9E2))),
              ),
              child: AppButton(
                height: 50.h,
                padding: EdgeInsets.zero,
                isLoading: _submitting,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.continueToPaymentBtn,
                  'Continue to payment',
                ),
                onTap: _submitting ? () {} : () => _onContinueToPayment(cubit),
              ),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24.r),
                        onTap: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            GoRouter.maybeOf(context)?.go(RoutePaths.base);
                          }
                        },
                        child: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: darkBlue,
                            size: 20.sp,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                16.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.reviewYourPurchaseTitle,
                  'Review your purchase',
                ).appText(
                  fontSize: 30,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  height: 1.12,
                ),
                18.spaceH,
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(18.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: const Color(0xFFEBE4DC)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      (isRestTogether
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.restTogetherTitle,
                                  'Rest Together',
                                )
                              : AppLocale.tr(
                                  context,
                                  LocaleKeys.lovingBrainPlusName,
                                  'LovingBrain Plus',
                                ))
                          .appText(
                            fontSize: 22,
                            fraunces: true,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                      4.spaceH,
                      (isRestTogether
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.restTogetherSummarySubtitle,
                                  '21-day guided sleep program · mentor support',
                                )
                              : AppLocale.tr(
                                  context,
                                  LocaleKeys.plusSummarySubtitle,
                                  'Monthly membership · self-paced library & Q&A allowance',
                                ))
                          .appText(
                            fontSize: 13.5,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                      16.spaceH,
                      const Divider(height: 1),
                      14.spaceH,
                      Row(
                        children: <Widget>[
                          Expanded(
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.totalDueTodayLabel,
                                  'Total due today',
                                ).appText(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: greyColor,
                                  textAlign: TextAlign.start,
                                ),
                          ),
                          (isRestTogether
                                  ? '₹$amount'
                                  : AppLocale.tr(
                                      context,
                                      LocaleKeys.inrAmountPerMonth,
                                      '₹$amount / month',
                                      namedArgs: <String, String>{
                                        'amount': amount.toString(),
                                      },
                                    ))
                              .appText(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                              ),
                        ],
                      ),
                      10.spaceH,
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: isRestTogether
                              ? lightGreenColor
                              : const Color(0xFFF3F2FF),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child:
                            (isRestTogether
                                    ? AppLocale.tr(
                                        context,
                                        LocaleKeys.noRecurringOneTime,
                                        'No recurring charge · One-time enrollment',
                                      )
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys.renewsMonthlyCancelAnytime,
                                        'Renews monthly · Cancel anytime before renewal',
                                      ))
                                .appText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isRestTogether
                                      ? greenColor
                                      : secondaryColor,
                                  textAlign: TextAlign.start,
                                ),
                      ),
                    ],
                  ),
                ),
                if (_errorMessage.isNotEmpty) ...<Widget>[
                  14.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE5DF),
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: primaryColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.tr(
                          context,
                          LocaleKeys.paymentDidNotComplete,
                          'Payment did not complete',
                        ).appText(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        _errorMessage.appText(
                          fontSize: 12.5,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ],
                16.spaceH,
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: const Color(0xFFF0E9E2)),
                  ),
                  child: Column(
                    children: <Widget>[
                      InkWell(
                        borderRadius: BorderRadius.circular(18.r),
                        onTap: () =>
                            setState(() => _termsExpanded = !_termsExpanded),
                        child: Padding(
                          padding: EdgeInsets.all(16.w),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child:
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.termsAndCancellationNotice,
                                      'Terms & cancellation notice',
                                    ).appText(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                              ),
                              Icon(
                                _termsExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: darkBlue,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_termsExpanded)
                        Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                          child:
                              (isRestTogether
                                      ? AppLocale.tr(
                                          context,
                                          LocaleKeys.restTogetherTermsBody,
                                          'One-time enrollment grants access to Rest Together modules and mentor Q&A. Does not auto-renew. Educational coaching is not personal medical advice.',
                                        )
                                      : AppLocale.tr(
                                          context,
                                          LocaleKeys.plusTermsBody,
                                          'Plus renews monthly until cancelled. Cancelling stops future charges while keeping access until period end. Educational guidance is not personal medical advice.',
                                        ))
                                  .appText(
                                    fontSize: 12.5,
                                    color: greyColor6,
                                    height: 1.4,
                                    textAlign: TextAlign.start,
                                  ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
