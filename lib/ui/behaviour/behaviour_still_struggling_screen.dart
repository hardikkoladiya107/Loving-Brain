import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/safety_concern/safety_concern_screen.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

/// Still Struggling screen matching Mockup 9 Screen 3.
/// Offers calming steps retry or Ask Brainy; strictly shows 1:1 expert sessions
/// as Coming soon only (booking disabled) plus visible urgent safety help path.
class BehaviourStillStrugglingScreen extends StatefulWidget {
  const BehaviourStillStrugglingScreen({super.key});

  @override
  State<BehaviourStillStrugglingScreen> createState() =>
      _BehaviourStillStrugglingScreenState();
}

class _BehaviourStillStrugglingScreenState
    extends State<BehaviourStillStrugglingScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              PhaseBHubHeader(
                title: AppLocale.tr(
                  context,
                  LocaleKeys.stillStrugglingTitle,
                  'Still struggling?',
                ),
                subtitle: AppLocale.tr(
                  context,
                  LocaleKeys.stillStrugglingSubtitle,
                  'It’s okay if the steps haven’t helped yet.',
                ),
              ),
              18.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(color: const Color(0xFFF0E9E2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.supportRightNowTitle,
                      'Support right now',
                    ).appText(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    12.spaceH,
                    AppButton(
                      padding: EdgeInsets.zero,
                      height: 48.h,
                      backgroundColor: const Color(0xFF4F467A),
                      borderColor: const Color(0xFF4F467A),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.tryCalmingStepsAgain,
                        'Try the calming steps again',
                      ),
                      onTap: () => AppBackButton.popOrHome(context),
                    ),
                    10.spaceH,
                    AppButton(
                      padding: EdgeInsets.zero,
                      height: 46.h,
                      backgroundColor: const Color(0xFFF3F1FC),
                      borderColor: const Color(0xFFE0DAF8),
                      textColor: const Color(0xFF4F467A),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.askBrainyAction,
                        'Ask Brainy',
                      ),
                      onTap: () => context.push(
                        RoutePaths.brainyConversation,
                        extra: BrainyEntryContext.fromCalmPlan(),
                      ),
                    ),
                  ],
                ),
              ),
              14.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(18.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFEBE8FA),
                  borderRadius: BorderRadius.circular(22.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 34.w,
                          height: 34.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: secondaryColor,
                            size: 18.sp,
                          ),
                        ),
                        10.spaceW,
                        Expanded(
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.oneOnOneExpertsTitle,
                                '1:1 expert sessions',
                              ).appText(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                              ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF2BC),
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.comingSoonBadge,
                                'Coming soon',
                              ).appText(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF8C6300),
                              ),
                        ),
                      ],
                    ),
                    10.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.oneOnOneExpertsBody,
                      'Speak privately with a qualified child behaviour expert for personalised guidance.',
                    ).appText(
                      fontSize: 13,
                      color: greyColor6,
                      height: 1.4,
                      textAlign: TextAlign.start,
                    ),
                    14.spaceH,
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD7D1F5),
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      child: Center(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.bookingNotYetAvailable,
                              'Booking not yet available',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF5A5284),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              14.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFECEA),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.shield_outlined,
                          color: const Color(0xFFB54224),
                          size: 18.sp,
                        ),
                        8.spaceW,
                        Expanded(
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.worriedAboutSafetyTitle,
                                'Worried about safety?',
                              ).appText(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFB54224),
                                textAlign: TextAlign.start,
                              ),
                        ),
                      ],
                    ),
                    6.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.worriedAboutSafetySubtitle,
                      'If anyone is in immediate danger:',
                    ).appText(
                      fontSize: 13,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                    4.spaceH,
                    InkWell(
                      onTap: () => context.push(
                        RoutePaths.safetyConcern,
                        extra: <String, dynamic>{
                          'mode': SafetyConcernMode.acute,
                        },
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 4.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.getUrgentHelpBtn,
                                    'Get urgent help',
                                  ).appText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFB54224),
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: const Color(0xFFB54224),
                              size: 20.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              16.spaceH,
              InkWell(
                onTap: () {
                  final GoRouter? router = GoRouter.maybeOf(context);
                  if (router != null) {
                    while (router.canPop() &&
                        router.state.uri.path != RoutePaths.behaviour) {
                      router.pop();
                    }
                    if (router.state.uri.path != RoutePaths.behaviour) {
                      router.go(RoutePaths.base);
                    }
                  } else {
                    AppBackButton.popOrHome(context);
                  }
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 6.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.backToBehaviourLink,
                              'Back to Behaviour',
                            ).appText(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF4F467A),
                              textAlign: TextAlign.start,
                            ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: const Color(0xFF4F467A),
                        size: 20.sp,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
