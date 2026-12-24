import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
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

/// Phase C Membership overview screen matching Mockup 20:
/// - Respects active Clinic Care Pass (surfaces clinic benefits first and never
///   double-charges Care Pass users for included features)
/// - Presents optional LovingBrain Plus (`₹499/mo`) and renewal management
/// - Distinguishes standalone one-time `Rest Together` (`₹5,499`).
class MembershipScreen extends StatefulWidget {
  const MembershipScreen({super.key});

  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MembershipCubit>().init();
    });
  }

  Future<void> _confirmCancelRenewal(MembershipCubit cubit) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Cancel future renewal?'),
          content: const Text(
            'Your LovingBrain Plus access stays active until the end of the current billing period. No future monthly charges will occur.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep plan'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Cancel renewal'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) {
      await cubit.cancelFuturePlusRenewal();
    }
  }

  Future<void> _openCheckout(CheckoutItemKind kind) async {
    if (!PilotFeatureFlags.instance.enablePaidSubscriptions) {
      showSnackBar(
        message:
            'Coming soon · Subscriptions will open shortly. All preview features are unlocked.',
        type: SnackBarType.None,
      );
      return;
    }
    await context.push(RoutePaths.subscriptionCheckout, extra: kind);
    if (mounted) {
      context.read<MembershipCubit>().init();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MembershipCubit, MembershipState>(
      listener: (BuildContext context, MembershipState state) {
        state.manageStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic data) {
            EasyLoading.dismiss();
            if (data is String && data.isNotEmpty) {
              showSnackBar(message: data, type: SnackBarType.SUCCESS);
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
      builder: (BuildContext context, MembershipState state) {
        final MembershipCubit cubit = context.read<MembershipCubit>();
        final MembershipStateData membership = state.membership;
        final MembershipConfig config = state.config;
        final bool hasCarePass = cubit.hasCarePassAccess;
        final String renewalText = membership.nextRenewalAt != null
            ? DateFormat('d MMM yyyy').format(membership.nextRenewalAt!)
            : 'Monthly billing cycle';

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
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
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: hasCarePass
                            ? lightGreenColor
                            : membership.isPlusActive
                            ? const Color(0xFFF3F2FF)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: const Color(0xFFEBE4DC)),
                      ),
                      child:
                          (hasCarePass
                                  ? 'Clinic Care Pass active'
                                  : membership.isPlusActive
                                  ? 'LovingBrain Plus'
                                  : 'Free plan')
                              .appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: hasCarePass
                                    ? greenColor
                                    : membership.isPlusActive
                                    ? secondaryColor
                                    : darkBlue,
                              ),
                    ),
                  ],
                ),
                16.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.yourMembershipTitle,
                  'Your membership',
                ).appText(
                  fontSize: 30,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  height: 1.12,
                ),
                4.spaceH,
                'Clear plan benefits with zero surprise charges.'.appText(
                  fontSize: 13.5,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
                18.spaceH,
                if (hasCarePass) ...<Widget>[
                  _buildCarePassCard(cubit.clinicName),
                  16.spaceH,
                ],
                _buildPlusPlanCard(
                  context: context,
                  cubit: cubit,
                  membership: membership,
                  config: config,
                  hasCarePass: hasCarePass,
                  renewalText: renewalText,
                ),
                16.spaceH,
                _buildRestTogetherCard(context, membership, config),
                16.spaceH,
                _buildAlwaysFreeCard(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCarePassCard(String clinicName) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: lightGreenColor,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: greenColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.verified_rounded, color: greenColor, size: 20.sp),
              8.spaceW,
              Expanded(
                child: 'Included with $clinicName Care Pass'.appText(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
              ),
            ],
          ),
          8.spaceH,
          'Your Clinic Care Pass includes connected clinic reminders, Pre-OPD Summary, Vaccination schedule & records, and limited Brainy AI access. Plus adds Extended Brainy AI, Short programs, and Ask an Expert — upgrading is optional.'
              .appText(
                fontSize: 13,
                color: greyColor,
                height: 1.4,
                textAlign: TextAlign.start,
              ),
        ],
      ),
    );
  }

  Widget _buildPlusPlanCard({
    required BuildContext context,
    required MembershipCubit cubit,
    required MembershipStateData membership,
    required MembershipConfig config,
    required bool hasCarePass,
    required String renewalText,
  }) {
    final List<String> features = <String>[
      'Extended Brainy AI access (${config.brainyDailyLimitPlus} messages/day)',
      'Full library of self-paced Short programs',
      'Vaccination tracking and reminders',
      'Ask an Expert (${config.monthlyQuestionAllowance} private questions/month)',
    ];

    return Container(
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
          Row(
            children: <Widget>[
              Expanded(
                child: 'LovingBrain Plus'.appText(
                  fontSize: 22,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F2FF),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: '₹${config.plusMonthlyPriceInr} / month'.appText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
          10.spaceH,
          for (final String bullet in features) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 16.sp,
                  color: secondaryColor,
                ).appPadding(top: 2.h),
                8.spaceW,
                Expanded(
                  child: bullet.appText(
                    fontSize: 13,
                    color: greyColor,
                    height: 1.4,
                    textAlign: TextAlign.start,
                  ),
                ),
              ],
            ),
            6.spaceH,
          ],
          8.spaceH,
          if (membership.isPlusActive) ...<Widget>[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F2FF),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child:
                  (membership.willCancelAtPeriodEnd
                          ? 'Cancellation scheduled · Active until $renewalText'
                          : 'Active plan · Next renewal: $renewalText')
                      .appText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
            ),
            12.spaceH,
            if (!membership.willCancelAtPeriodEnd)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(double.infinity, 46.h),
                  side: const BorderSide(color: Color(0xFFE7DFD7)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                ),
                onPressed: () => _confirmCancelRenewal(cubit),
                child: 'Cancel future renewal'.appText(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                ),
              )
            else
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(double.infinity, 46.h),
                  side: BorderSide(
                    color: secondaryColor.withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                ),
                onPressed: () => cubit.resumePlusRenewal(),
                child: 'Resume future renewal'.appText(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                ),
              ),
          ] else ...<Widget>[
            if (!PilotFeatureFlags
                .instance
                .enablePaidSubscriptions) ...<Widget>[
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F2FF),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child:
                    'Preview UI · Billing is not active yet and features remain unlocked.'
                        .appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: secondaryColor,
                          textAlign: TextAlign.start,
                        ),
              ),
              8.spaceH,
            ],
            10.spaceH,
            AppButton(
              height: 48.h,
              padding: EdgeInsets.zero,
              title: hasCarePass
                  ? 'Optional Plus · ₹${config.plusMonthlyPriceInr}/mo'
                  : 'Upgrade to Plus · ₹${config.plusMonthlyPriceInr}/mo',
              onTap: () => _openCheckout(CheckoutItemKind.plusSubscription),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRestTogetherCard(
    BuildContext context,
    MembershipStateData membership,
    MembershipConfig config,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEFE6),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: 'Rest Together'.appText(
                  fontSize: 19,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child:
                    (membership.restTogetherEnrolled
                            ? 'Enrolled'
                            : '₹${config.restTogetherPriceInr} · One-time')
                        .appText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: membership.restTogetherEnrolled
                              ? greenColor
                              : darkBlue,
                        ),
              ),
            ],
          ),
          6.spaceH,
          '21-day guided sleep program · separate one-time purchase with no monthly renewal.'
              .appText(
                fontSize: 12.5,
                color: greyColor,
                height: 1.4,
                textAlign: TextAlign.start,
              ),
          12.spaceH,
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              minimumSize: Size(double.infinity, 44.h),
              side: BorderSide(color: primaryColor.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r),
              ),
            ),
            onPressed: () async {
              await context.push(RoutePaths.restTogether);
              if (context.mounted) {
                context.read<MembershipCubit>().init();
              }
            },
            child:
                (membership.restTogetherEnrolled
                        ? 'Open Rest Together'
                        : 'Explore Rest Together')
                    .appText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlwaysFreeCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          'Always free on LovingBrain'.appText(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          'Daily routine logging, Little Milestones, Family sharing, Vaccination records, and Urgent Help tools always remain free.'
              .appText(
                fontSize: 12.5,
                color: greyColor6,
                height: 1.4,
                textAlign: TextAlign.start,
              ),
        ],
      ),
    );
  }
}
