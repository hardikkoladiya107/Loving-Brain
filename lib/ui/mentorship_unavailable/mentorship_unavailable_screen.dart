import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/info_box.dart';

import 'bloc/mentorship_unavailable_cubit.dart';
import 'bloc/mentorship_unavailable_state.dart';

/// Screen 71: Mentor Service Unavailable / Waitlist.
/// Conforms to AGENTS.md §5.1, §6.1, and §9.
class MentorshipUnavailableScreen extends StatefulWidget {
  final String? detail;

  const MentorshipUnavailableScreen({super.key, this.detail});

  @override
  State<MentorshipUnavailableScreen> createState() =>
      _MentorshipUnavailableScreenState();
}

class _MentorshipUnavailableScreenState
    extends State<MentorshipUnavailableScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MentorshipUnavailableCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MentorshipUnavailableCubit, MentorshipUnavailableState>(
      listener: (BuildContext context, MentorshipUnavailableState state) {
        state.waitlistStatus.whenOrNull(
          data: (_) {
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.joinedWaitlistSuccessToast,
                "You have joined the waitlist! We'll notify you as soon as a slot opens.",
              ),
              type: SnackBarType.SUCCESS,
            );
          },
          error: (Exception error) {
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, MentorshipUnavailableState state) {
        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leadingWidth: 64.w,
            leading: Padding(
              padding: EdgeInsets.only(left: 16.w),
              child: const Center(child: AppBackButton()),
            ),
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                16.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.availableGuidesTitle,
                  "Available guides",
                ).appText(
                  fontSize: 32,
                  color: const Color(0xFF1E293B),
                  fraunces: true,
                ),
                24.spaceH,
                Container(
                  padding: EdgeInsets.all(24.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InfoBox(
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.fullyBookedBadge,
                          "Fully booked",
                        ),
                        body:
                            widget.detail ??
                            AppLocale.tr(
                              context,
                              LocaleKeys.sleepGuidesBookedNextTwoWeeksDesc,
                              "Our sleep guides are booked for the next two weeks. We’ll let you know as soon as something opens up.",
                            ),
                        backgroundColor: lightYellowColor,
                        textColor: yellowColor1,
                        iconColor: yellowColor1,
                      ),
                      24.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.noSuitableTimesRightNowTitle,
                        "No suitable times right now",
                      ).appText(
                        fontSize: 20,
                        color: const Color(0xFF1E293B),
                        fraunces: true,
                        height: 1.2,
                      ),
                      12.spaceH,
                      (widget.detail ??
                              AppLocale.tr(
                                context,
                                LocaleKeys.sleepGuidesBookedNextTwoWeeksDesc,
                                "Our sleep guides are booked for the next two weeks. We’ll let you know as soon as something opens up.",
                              ))
                          .appText(
                            fontSize: 16,
                            color: const Color(0xFF64748B),
                            height: 1.4,
                          ),
                    ],
                  ),
                ),
                16.spaceH,
                Container(
                  padding: EdgeInsets.all(24.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InfoBox(
                        body: "",
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.anotherOptionBadge,
                          "Another option",
                        ),
                        backgroundColor: const Color(0xFFD1FAE5),
                        textColor: const Color(0xFF059669),
                        iconColor: const Color(0xFF059669),
                      ),
                      24.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.twoGuidesCoverBehaviourTitle,
                        "Two guides cover behaviour and general parenting",
                      ).appText(
                        fontSize: 20,
                        color: const Color(0xFF1E293B),
                        fraunces: true,
                        height: 1.2,
                      ),
                      12.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.stillHelpEveningRoutinesDesc,
                        "They can still help with evening routines.",
                      ).appText(
                        fontSize: 16,
                        color: const Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ],
                  ),
                ),
                16.spaceH,
                Container(
                  padding: EdgeInsets.all(24.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.nothingChargedWaitlistNoCommitNote,
                        "Nothing has been charged, and joining the waitlist doesn't commit you to anything.",
                      ).appText(
                        fontSize: 16,
                        color: const Color(0xFF1E293B),
                        height: 1.4,
                      ),
                ),
                32.spaceH,
                AppButton(
                  title: state.isWaitlistJoined
                      ? AppLocale.tr(
                          context,
                          LocaleKeys.waitlistJoinedBtn,
                          "Waitlist joined",
                        )
                      : AppLocale.tr(
                          context,
                          LocaleKeys.joinWaitlistBtn,
                          "Join the waitlist",
                        ),
                  isLoading: state.isLoading,
                  backgroundColor: state.isWaitlistJoined
                      ? const Color(0xFFD1FAE5)
                      : primaryColor,
                  textColor: state.isWaitlistJoined
                      ? const Color(0xFF059669)
                      : Colors.white,
                  borderColor: state.isWaitlistJoined
                      ? const Color(0xFF059669)
                      : primaryColor,
                  onTap: state.isWaitlistJoined
                      ? null
                      : () => context
                            .read<MentorshipUnavailableCubit>()
                            .joinWaitlist(),
                ),
                12.spaceH,
                AppButton(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.seeOtherGuidesBtn,
                    "See other guides",
                  ),
                  backgroundColor: Colors.transparent,
                  textColor: const Color(0xFF1E293B),
                  borderColor: const Color(0xFFE2E8F0),
                  onTap: () => AppBackButton.popOrHome(context),
                ),
                16.spaceH,
                Center(
                  child: InkWell(
                    onTap: () {
                      context.push(
                        RoutePaths.brainyConversation,
                        extra: BrainyEntryContext.fromMentorshipUnavailable(
                          supportConcern: widget.detail,
                        ),
                      );
                    },
                    child: Padding(
                      padding: EdgeInsets.all(8.w),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.askBrainyInsteadLink,
                            "Ask Brainy instead",
                          ).appText(
                            fontSize: 16,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
                40.spaceH,
              ],
            ),
          ),
        );
      },
    );
  }
}
