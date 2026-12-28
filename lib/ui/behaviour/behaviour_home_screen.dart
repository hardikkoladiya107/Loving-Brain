import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/behaviour/sheets/behaviour_log_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/behaviour_cubit.dart';
import 'bloc/behaviour_state.dart';

/// Behaviour Home Screen matching Mockup 9 Screen 1.
class BehaviourHomeScreen extends StatefulWidget {
  const BehaviourHomeScreen({super.key});

  @override
  State<BehaviourHomeScreen> createState() => _BehaviourHomeScreenState();
}

class _BehaviourHomeScreenState extends State<BehaviourHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BehaviourCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BehaviourCubit, BehaviourState>(
      listener: (BuildContext context, BehaviourState state) {},
      builder: (BuildContext context, BehaviourState state) {
        final BehaviourCubit cubit = context.read<BehaviourCubit>();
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
                      LocaleKeys.behaviourTitle,
                      'Behaviour',
                    ),
                    childName: state.childName,
                    onChildChanged: cubit.init,
                  ),
                  18.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2BC),
                      borderRadius: BorderRadius.circular(24.r),
                      border: Border.all(color: const Color(0xFFF3DE96)),
                    ),
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.difficultMomentBannerTitle,
                                    'Having a difficult moment?',
                                  ).appText(
                                    fontSize: 20,
                                    fraunces: true,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                    height: 1.2,
                                  ),
                                  6.spaceH,
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.difficultMomentBannerSubtitle,
                                    'Simple support when your child is upset.',
                                  ).appText(
                                    fontSize: 13,
                                    color: const Color(0xFF6B5924),
                                    textAlign: TextAlign.start,
                                  ),
                                ],
                              ),
                            ),
                            10.spaceW,
                            Container(
                              width: 82.w,
                              height: 88.h,
                              decoration: BoxDecoration(
                                image: DecorationImage(
                                  fit: BoxFit.contain,
                                  image: AssetImage(
                                    Assets.v2.images.imgLuma.path,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        14.spaceH,
                        AppButton(
                          padding: EdgeInsets.zero,
                          height: 48.h,
                          backgroundColor: const Color(0xFF4F467A),
                          borderColor: const Color(0xFF4F467A),
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.helpCalmDownBtn,
                            'Help my child calm down',
                          ),
                          onTap: () =>
                              context.push(RoutePaths.behaviourCalming),
                        ),
                      ],
                    ),
                  ),
                  14.spaceH,
                  InkWell(
                    borderRadius: BorderRadius.circular(22.r),
                    onTap: () => showBehaviourLogSheet(context),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 38.w,
                            height: 38.w,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F1FC),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Icon(
                              Icons.add_rounded,
                              color: secondaryColor,
                              size: 20.sp,
                            ),
                          ),
                          12.spaceW,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.logDifficultMomentTitle,
                                  'Log a difficult moment',
                                ).appText(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                                2.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.logDifficultMomentSubtitle,
                                  'Tell us what happened.',
                                ).appText(
                                  fontSize: 12.5,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: greyColor6,
                            size: 20.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                  22.spaceH,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.patternsYouNoticedTitle,
                              'Patterns you’ve noticed',
                            ).appText(
                              fontSize: 19,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      TextButton(
                        onPressed: () =>
                            context.push(RoutePaths.behaviourHistory),
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.history,
                              'History',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: secondaryColor,
                            ),
                      ),
                    ],
                  ),
                  if (state.hasSufficientPatterns)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(18.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBE8FA),
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.fromYourRecordedMoments,
                                  'From your recorded moments',
                                ).appText(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: secondaryColor,
                                ),
                          ),
                          12.spaceH,
                          state.timePatternTitle.appText(
                            fontSize: 19,
                            fraunces: true,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          4.spaceH,
                          state.timePatternBody.appText(
                            fontSize: 13,
                            color: greyColor6,
                            height: 1.4,
                            textAlign: TextAlign.start,
                          ),
                          if (state.whatHelpedSummary.isNotEmpty) ...<Widget>[
                            14.spaceH,
                            const Divider(height: 1, color: Color(0xFFDCD6F5)),
                            12.spaceH,
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 34.w,
                                  height: 34.w,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.favorite_border_rounded,
                                    size: 16.sp,
                                    color: secondaryColor,
                                  ),
                                ),
                                10.spaceW,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.whatHasHelpedTitle,
                                        'What has helped',
                                      ).appText(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: darkBlue,
                                        textAlign: TextAlign.start,
                                      ),
                                      2.spaceH,
                                      state.whatHelpedSummary.appText(
                                        fontSize: 12.5,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    )
                  else if (!context.read<BehaviourCubit>().canViewBehaviour)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F1FC),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.behaviourRecordsRestrictedPrivacy,
                            'Behaviour records are restricted by parent privacy settings.',
                          ).appText(
                            fontSize: 13.5,
                            color: greyColor6,
                            height: 1.4,
                            textAlign: TextAlign.start,
                          ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F1FC),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.addFewMomentsPatternsHint,
                            'Add a few recorded moments over time and any clear timing or calming patterns will appear here.',
                          ).appText(
                            fontSize: 13.5,
                            color: greyColor6,
                            height: 1.4,
                            textAlign: TextAlign.start,
                          ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
