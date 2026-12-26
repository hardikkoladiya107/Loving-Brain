import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/bloc/membership_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Payment Success screen matching Mockup 21:
/// - Rest Together purchase shows `One-time purchase · No monthly renewal`
///   and `Go to program` CTA (never showing monthly renewal copy)
/// - LovingBrain Plus purchase shows next renewal date and `Go to Today` +
///   `Manage subscription` options.
class PaymentSuccessScreen extends StatefulWidget {
  const PaymentSuccessScreen({
    super.key,
    this.itemKind = CheckoutItemKind.plusSubscription,
  });

  final CheckoutItemKind itemKind;

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> {
  void _showReceiptSheet(
    BuildContext context, {
    required bool isRestTogether,
    required String receiptId,
    required int paidAmount,
    required String billingText,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.paymentReceiptTitle,
                  'Payment receipt',
                ).appText(
                  fontSize: 22,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                12.spaceH,
                _buildRow(
                  AppLocale.tr(
                    sheetContext,
                    LocaleKeys.receiptItemLabel,
                    'Item',
                  ),
                  isRestTogether
                      ? AppLocale.tr(
                          sheetContext,
                          LocaleKeys.restTogether21DayItem,
                          'Rest Together (21-day program)',
                        )
                      : AppLocale.tr(
                          sheetContext,
                          LocaleKeys.lovingBrainPlusMonthlyItem,
                          'LovingBrain Plus (Monthly)',
                        ),
                ),
                8.spaceH,
                _buildRow(
                  AppLocale.tr(
                    sheetContext,
                    LocaleKeys.receiptIdLabel,
                    'Receipt ID',
                  ),
                  receiptId,
                ),
                8.spaceH,
                _buildRow(
                  AppLocale.tr(
                    sheetContext,
                    LocaleKeys.amountPaidLabel,
                    'Amount paid',
                  ),
                  '₹$paidAmount',
                ),
                8.spaceH,
                _buildRow(
                  AppLocale.tr(
                    sheetContext,
                    LocaleKeys.billingTermsLabel,
                    'Billing terms',
                  ),
                  billingText,
                ),
                16.spaceH,
                AppButton(
                  height: 46.h,
                  padding: EdgeInsets.zero,
                  title: AppLocale.tr(
                    sheetContext,
                    LocaleKeys.closeAction,
                    'Close',
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MembershipCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isRestTogether =
        widget.itemKind == CheckoutItemKind.restTogetherProgram;

    return BlocConsumer<MembershipCubit, MembershipState>(
      listener: (BuildContext context, MembershipState state) {},
      builder: (BuildContext context, MembershipState state) {
        final MembershipStateData membership = state.membership;
        final String receiptId = isRestTogether
            ? membership.restTogetherReceiptId.trim()
            : membership.lastReceiptId.trim();
        final int paidAmount = isRestTogether
            ? membership.restTogetherPaidAmountInr
            : membership.plusPaidAmountInr;
        final String renewalText = membership.nextRenewalAt != null
            ? AppLocale.formatDate(
                membership.nextRenewalAt!,
                'd MMM yyyy',
                context: context,
              )
            : AppLocale.tr(
                context,
                LocaleKeys.monthlyBillingCycle,
                'Monthly billing cycle',
              );
        final String plusBillingText = membership.willCancelAtPeriodEnd
            ? AppLocale.tr(
                context,
                LocaleKeys.accessUntilCancellationScheduled,
                'Access until $renewalText · Cancellation scheduled',
                namedArgs: <String, String>{'date': renewalText},
              )
            : AppLocale.tr(
                context,
                LocaleKeys.renewsMonthlyOnDate,
                'Renews monthly · $renewalText',
                namedArgs: <String, String>{'date': renewalText},
              );

        if (receiptId.isEmpty) {
          return Scaffold(
            backgroundColor: const Color(0xFFFEF8F4),
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(24.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 48.sp,
                      color: greyColor6,
                    ),
                    14.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.noRecentReceiptTitle,
                      'No verified receipt found',
                    ).appText(
                      fontSize: 22,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.center,
                    ),
                    8.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.noRecentReceiptSubtitle,
                      'Complete checkout first to view your confirmation and receipt.',
                    ).appText(
                      fontSize: 13.5,
                      color: greyColor6,
                      textAlign: TextAlign.center,
                    ),
                    22.spaceH,
                    AppButton(
                      padding: EdgeInsets.zero,
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.goToTodayButton,
                        'Go to Today',
                      ),
                      onTap: () => context.go(RoutePaths.base),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20.w, 28.h, 20.w, 28.h),
              children: <Widget>[
                Center(
                  child: Container(
                    width: 68.w,
                    height: 68.w,
                    decoration: const BoxDecoration(
                      color: lightGreenColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: greenColor,
                      size: 36.sp,
                    ),
                  ),
                ),
                18.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.paymentSuccessfulTitle,
                  'Payment successful',
                ).appText(
                  fontSize: 30,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.center,
                ),
                8.spaceH,
                (isRestTogether
                        ? AppLocale.tr(
                            context,
                            LocaleKeys.enrolledRestTogetherSuccessDesc,
                            'You are now enrolled in Rest Together (21-day guided sleep program).',
                          )
                        : AppLocale.tr(
                            context,
                            LocaleKeys.plusMembershipActiveSuccessDesc,
                            'Your LovingBrain Plus membership is now active.',
                          ))
                    .appText(
                      fontSize: 14,
                      color: greyColor6,
                      height: 1.4,
                      textAlign: TextAlign.center,
                    ),
                22.spaceH,
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(18.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(color: const Color(0xFFEBE4DC)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildRow(
                        AppLocale.tr(
                          context,
                          LocaleKeys.receiptItemLabel,
                          'Item',
                        ),
                        isRestTogether
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.restTogetherTitle,
                                'Rest Together',
                              )
                            : AppLocale.tr(
                                context,
                                LocaleKeys.lovingBrainPlusName,
                                'LovingBrain Plus',
                              ),
                      ),
                      10.spaceH,
                      _buildRow(
                        AppLocale.tr(
                          context,
                          LocaleKeys.receiptIdLabel,
                          'Receipt ID',
                        ),
                        receiptId,
                      ),
                      10.spaceH,
                      if (isRestTogether)
                        _buildRow(
                          AppLocale.tr(
                            context,
                            LocaleKeys.billingLabel,
                            'Billing',
                          ),
                          AppLocale.tr(
                            context,
                            LocaleKeys.oneTimeNoMonthlyRenewal,
                            'One-time purchase · No monthly renewal',
                          ),
                        )
                      else
                        _buildRow(
                          membership.willCancelAtPeriodEnd
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.accessUntilLabel,
                                  'Access until',
                                )
                              : AppLocale.tr(
                                  context,
                                  LocaleKeys.nextRenewalLabel,
                                  'Next renewal',
                                ),
                          membership.willCancelAtPeriodEnd
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.dateWithCancellationScheduled,
                                  '$renewalText (cancellation scheduled)',
                                  namedArgs: <String, String>{
                                    'date': renewalText,
                                  },
                                )
                              : renewalText,
                        ),
                    ],
                  ),
                ),
                24.spaceH,
                if (isRestTogether) ...<Widget>[
                  AppButton(
                    height: 50.h,
                    padding: EdgeInsets.zero,
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.goToProgramBtn,
                      'Go to program',
                    ),
                    onTap: () =>
                        context.pushReplacement(RoutePaths.restTogether),
                  ),
                  10.spaceH,
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(double.infinity, 48.h),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFE7DFD7)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                    ),
                    onPressed: () => _showReceiptSheet(
                      context,
                      isRestTogether: true,
                      receiptId: receiptId,
                      paidAmount: paidAmount,
                      billingText: AppLocale.tr(
                        context,
                        LocaleKeys.oneTimeNoMonthlyRenewal,
                        'One-time purchase · No monthly renewal',
                      ),
                    ),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.viewReceiptBtn,
                          'View receipt',
                        ).appText(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                        ),
                  ),
                  10.spaceH,
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(double.infinity, 48.h),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFE7DFD7)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                    ),
                    onPressed: () => context.go(RoutePaths.base),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.goToToday,
                          'Go to Today',
                        ).appText(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                        ),
                  ),
                ] else ...<Widget>[
                  AppButton(
                    height: 50.h,
                    padding: EdgeInsets.zero,
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.goToToday,
                      'Go to Today',
                    ),
                    onTap: () => context.go(RoutePaths.base),
                  ),
                  10.spaceH,
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(double.infinity, 48.h),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFE7DFD7)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                    ),
                    onPressed: () => _showReceiptSheet(
                      context,
                      isRestTogether: false,
                      receiptId: receiptId,
                      paidAmount: paidAmount,
                      billingText: plusBillingText,
                    ),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.viewReceiptBtn,
                          'View receipt',
                        ).appText(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                        ),
                  ),
                  10.spaceH,
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(double.infinity, 48.h),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFE7DFD7)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                    ),
                    onPressed: () => context.push(RoutePaths.membership),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.manageSubscriptionButton,
                          'Manage subscription',
                        ).appText(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                        ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 100.w,
          child: label.appText(
            fontSize: 13,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
        ),
        Expanded(
          child: value.appText(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
