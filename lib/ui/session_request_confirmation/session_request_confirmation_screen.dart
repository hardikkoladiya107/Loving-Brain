import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/base_screen/bloc/base_cubit.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';

import 'bloc/session_request_confirmation_cubit.dart';
import 'bloc/session_request_confirmation_state.dart';

/// Screen 48: Session Request Confirmation.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class SessionRequestConfirmationScreen extends StatefulWidget {
  final String? guideName;

  const SessionRequestConfirmationScreen({super.key, this.guideName});

  @override
  State<SessionRequestConfirmationScreen> createState() =>
      _SessionRequestConfirmationScreenState();
}

class _SessionRequestConfirmationScreenState
    extends State<SessionRequestConfirmationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SessionRequestConfirmationCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final String gName =
        widget.guideName ??
        AppLocale.tr(context, LocaleKeys.yourGuideDefault, "Your Guide");

    return BlocConsumer<
      SessionRequestConfirmationCubit,
      SessionRequestConfirmationState
    >(
      listener:
          (BuildContext context, SessionRequestConfirmationState state) {},
      builder: (BuildContext context, SessionRequestConfirmationState state) {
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
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20.r),
                          onTap: () => AppBackButton.popOrHome(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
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
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          _buildConfirmationCard(context, gName),
                          16.spaceH,
                          _buildInTheMeantimeCard(context, gName),
                          24.spaceH,
                          Container(
                            padding: EdgeInsets.all(16.r),
                            decoration: BoxDecoration(
                              color: softPeachOrange,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys
                                      .nothingChargedFeeAgreedBeforeSession,
                                  "Nothing has been charged. Any fee is agreed with you before a session is confirmed.",
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor9,
                                  textAlign: TextAlign.start,
                                ),
                          ),
                          140.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConfirmationCard(BuildContext context, String guideName) {
    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.requestSentTitle,
        'Request sent',
      ),
      chipIcon: Icons.check_circle,
      chipColor: const Color(0xFF29985E),
      chipBgColor: const Color(0xFFE7F2ED),
      title: AppLocale.tr(
        context,
        LocaleKeys.wellBeInTouchSoonHeading,
        'We’ll be in touch soon',
      ),
      titleFontSize: 24.sp,
      subtitle: AppLocale.tr(
        context,
        LocaleKeys.wellConfirmAvailabilityContactShortlyDesc,
        "We’ll confirm $guideName’s availability and contact you shortly.",
        namedArgs: <String, String>{'guideName': guideName},
      ),
    );
  }

  Widget _buildInTheMeantimeCard(BuildContext context, String guideName) {
    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.inTheMeantimeChip,
        'In the meantime',
      ),
      chipIcon: Icons.info,
      chipColor: primaryColor,
      chipBgColor: orangeLightColor,
      title: AppLocale.tr(
        context,
        LocaleKeys.keepLoggingYourUpdatesHeading,
        'Keep logging your updates',
      ),
      titleFontSize: 20.sp,
      subtitle: AppLocale.tr(
        context,
        LocaleKeys.guideCanSeeTwoWeeksNoScratchDesc,
        'It means $guideName can see the last two weeks before you talk, so you won\'t have to explain from scratch.',
        namedArgs: <String, String>{'guideName': guideName},
      ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: 12.h,
          bottom: 24.h,
          left: 20.w,
          right: 20.w,
        ),
        decoration: const BoxDecoration(color: Color(0xFFFEF2EA)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              title: AppLocale.tr(
                context,
                LocaleKeys.journeyBackToJourney,
                "Back to Journey",
              ),
              onTap: () {
                final int journeyIndex =
                    PilotFeatureFlags.instance.enableProgramsTab ? 3 : 2;
                context.read<BaseCubit>().changeProps(
                  bottomNavigationIndex: journeyIndex,
                );
                if (Navigator.of(context).canPop()) {
                  Navigator.of(
                    context,
                  ).popUntil((Route<dynamic> route) => route.isFirst);
                } else {
                  context.go(RoutePaths.base);
                }
              },
            ),
            16.spaceH,
            BaseButton(
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.viewYourRequestBtn,
                    "View your request",
                  ).appText(
                    fontSize: 14,
                    color: greyColor,
                    fontWeight: FontWeight.w500,
                    textAlign: TextAlign.center,
                  ),
              onTap: () {
                context.push(RoutePaths.parentSuccessGuide);
              },
            ),
          ],
        ),
      ),
    );
  }
}
