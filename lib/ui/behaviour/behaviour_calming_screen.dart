import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/behaviour/sheets/behaviour_log_sheet.dart';
import 'package:loving_brain/ui/safety_concern/safety_concern_screen.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

/// Calming Support screen ("Let's take a moment") matching Mockup 9 Screen 2.
/// Gives immediate calm, practical steps without forcing logging first.
class BehaviourCalmingScreen extends StatefulWidget {
  const BehaviourCalmingScreen({super.key});

  @override
  State<BehaviourCalmingScreen> createState() => _BehaviourCalmingScreenState();
}

class _BehaviourCalmingScreenState extends State<BehaviourCalmingScreen> {
  Future<void> _handleFeelingBetter(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22.r),
          ),
          title: AppLocale.tr(
            context,
            LocaleKeys.gladThingsSettled,
            'Glad things settled',
          ).appText(
            fontSize: 20,
            fraunces: true,
            color: darkBlue,
          ),
          content: AppLocale.tr(
            context,
            LocaleKeys.returnOrNoteWhatHelped,
            'Would you like to return to Behaviour or optionally note what helped?',
          ).appText(fontSize: 13.5, color: greyColor6, height: 1.4),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                if (context.canPop()) {
                  context.pop();
                }
              },
              child: AppLocale.tr(
                context,
                LocaleKeys.backToBehaviourButton,
                'Back to Behaviour',
              ).appText(
                color: greyColor6,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await showBehaviourLogSheet(context);
                if (context.mounted && context.canPop()) {
                  context.pop();
                }
              },
              child: AppLocale.tr(
                context,
                LocaleKeys.logWhatHelpedBtn,
                'Log what helped',
              ).appText(
                color: secondaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        );
      },
    );
  }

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
                  LocaleKeys.letsTakeAMomentTitle,
                  'Let’s take a moment',
                ),
                subtitle: AppLocale.tr(
                  context,
                  LocaleKeys.letsTakeAMomentSubtitle,
                  'Take things one step at a time.',
                ),
              ),
              16.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF2BC),
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: const Color(0xFFF3DE96)),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.favorite_border_rounded,
                      color: const Color(0xFF8C6300),
                      size: 20.sp,
                    ),
                    12.spaceW,
                    Expanded(
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.dontSolveEverythingBanner,
                            'You don’t have to solve everything right now.',
                          ).appText(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                    ),
                  ],
                ),
              ),
              14.spaceH,
              _CalmStepCard(
                icon: Icons.favorite_border_rounded,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.calmStepStayCloseTitle,
                  'Stay close',
                ),
                body: AppLocale.tr(
                  context,
                  LocaleKeys.calmStepStayCloseBody,
                  'Speak gently. Keep your child safe.',
                ),
              ),
              10.spaceH,
              _CalmStepCard(
                icon: Icons.volume_down_outlined,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.calmStepQuieterSpaceTitle,
                  'Find a quieter space',
                ),
                body: AppLocale.tr(
                  context,
                  LocaleKeys.calmStepQuieterSpaceBody,
                  'Reduce noise and distractions.',
                ),
              ),
              10.spaceH,
              _CalmStepCard(
                icon: Icons.access_time_rounded,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.calmStepGiveTimeTitle,
                  'Give them time',
                ),
                body: AppLocale.tr(
                  context,
                  LocaleKeys.calmStepGiveTimeBody,
                  'Allow the moment to settle.',
                ),
              ),
              22.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.howIsYourChildNowTitle,
                'How is your child now?',
              ).appText(
                fontSize: 19,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              12.spaceH,
              InkWell(
                borderRadius: BorderRadius.circular(18.r),
                onTap: () => _handleFeelingBetter(context),
                child: Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F3EC),
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_outline_rounded,
                        color: greenColor,
                        size: 20.sp,
                      ),
                      10.spaceW,
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.feelingBetterOption,
                              'Feeling better',
                            ).appText(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1F6A49),
                              textAlign: TextAlign.start,
                            ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: const Color(0xFF1F6A49),
                        size: 20.sp,
                      ),
                    ],
                  ),
                ),
              ),
              10.spaceH,
              InkWell(
                borderRadius: BorderRadius.circular(18.r),
                onTap: () => context.push(RoutePaths.behaviourStillStruggling),
                child: Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: const Color(0xFFEAE3DC)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.favorite_border_rounded,
                        color: secondaryColor,
                        size: 20.sp,
                      ),
                      10.spaceW,
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.stillStrugglingOption,
                              'Still struggling',
                            ).appText(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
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
              16.spaceH,
              Center(
                child: TextButton(
                  onPressed: () => context.push(
                    RoutePaths.brainyConversation,
                    extra: BrainyEntryContext.gettingStarted(),
                  ),
                  child: AppLocale.tr(
                    context,
                    LocaleKeys.askBrainyAction,
                    'Ask Brainy',
                  ).appText(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF4F467A),
                  ),
                ),
              ),
              Center(
                child: TextButton.icon(
                  onPressed: () => context.push(
                    RoutePaths.safetyConcern,
                    extra: <String, dynamic>{'mode': SafetyConcernMode.acute},
                  ),
                  icon: Icon(
                    Icons.shield_outlined,
                    size: 16.sp,
                    color: const Color(0xFFB54224),
                  ),
                  label: AppLocale.tr(
                    context,
                    LocaleKeys.urgentConcernGetImmediateHelp,
                    'Urgent concern? Get immediate help',
                  ).appText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFB54224),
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

class _CalmStepCard extends StatelessWidget {
  const _CalmStepCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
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
            child: Icon(icon, size: 19.sp, color: secondaryColor),
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                title.appText(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                2.spaceH,
                body.appText(
                  fontSize: 12.5,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
