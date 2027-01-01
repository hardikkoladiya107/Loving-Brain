import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/today_screen/widgets/action_grid.dart';
import 'package:loving_brain/ui/today_screen/widgets/add_sleep_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/care_partner_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/doctor_intro_video_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/heads_up_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/main_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/nice_work_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/noticed_row.dart';
import 'package:loving_brain/ui/today_screen/widgets/rest_together_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/today_header.dart';
import 'package:loving_brain/ui/today_screen/widgets/vaccination_banner.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';
import 'package:loving_brain/ui/widget/offline_banner.dart';

import 'bloc/today_cubit.dart';
import 'bloc/today_state.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _isOffline = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TodayCubit>().init();
    });

    Connectivity().checkConnectivity().then((List<ConnectivityResult> results) {
      if (!mounted) return;
      setState(() {
        _isOffline =
            results.isEmpty ||
            results.every(
              (ConnectivityResult r) => r == ConnectivityResult.none,
            );
      });
    });

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      if (!mounted) return;
      setState(() {
        _isOffline =
            results.isEmpty ||
            results.every(
              (ConnectivityResult r) => r == ConnectivityResult.none,
            );
      });
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _headsUpBrainyContext(TodayState state) {
    return BrainyEntryContext.fromHeadsUp(
      headline: state.headsUpHeadline,
      reason: state.headsUpReason,
      windowStart: state.headsUpWindowStart,
      windowEnd: state.headsUpWindowEnd,
      confidenceLabel: state.confidenceLevel,
      childName: state.childName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        PilotFeatureFlags.instance.changes,
        MembershipRepo.instance.changes,
      ]),
      builder: (BuildContext context, Widget? _) {
        return BlocConsumer<TodayCubit, TodayState>(
          listenWhen: (TodayState prev, TodayState curr) =>
              prev.carePartnerStatus != curr.carePartnerStatus,
          listener: (BuildContext context, TodayState state) {
            state.carePartnerStatus.whenOrNull(
              loading: () => EasyLoading.show(),
              data: (dynamic msg) {
                EasyLoading.dismiss();
                showSnackBar(
                  message:
                      msg?.toString() ??
                      AppLocale.tr(
                        context,
                        LocaleKeys.updatedGenericToast,
                        'Updated',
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
          builder: (BuildContext context, TodayState state) {
            return Scaffold(
              backgroundColor: const Color(0xFFFEF8F4),
              body: Stack(
                children: [
                  Positioned(
                    left: -283.w,
                    top: -283.w,
                    child: IgnorePointer(
                      child: Container(
                        width: 450.w,
                        height: 450.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              cardColor4.withValues(alpha: 0.5),
                              cardColor4.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
                          child: const TodayHeader(),
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            color: primaryColor,
                            onRefresh: () => context.read<TodayCubit>().init(),
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                20.w,
                                8.h,
                                20.w,
                                16.h,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_isOffline) ...[
                                    16.spaceH,
                                    const OfflineBanner(isVisible: true),
                                  ],
                                  SizedBox(height: 24.h),
                                  if (state.isLoading &&
                                      state.activeChildId.isEmpty) ...[
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 48.h,
                                      ),
                                      child: const Center(
                                        child: AppLoadingIndicator(),
                                      ),
                                    ),
                                  ] else if (state.activeChildId.isEmpty) ...[
                                    _buildNoChildCard(context),
                                  ] else ...[
                                    const CarePartnerCard(),
                                    if (state.showBehaviourHeadsUp) ...[
                                      SizedBox(height: 14.h),
                                      const HeadsUpCard(),
                                      SizedBox(height: 12.h),
                                      AppButton(
                                        title: AppLocale.tr(
                                          context,
                                          LocaleKeys.askBrainyAction,
                                          'Ask Brainy',
                                        ),
                                        onTap: () {
                                          context.push(
                                            RoutePaths.brainyConversation,
                                            extra: _headsUpBrainyContext(state),
                                          );
                                        },
                                        backgroundColor: Colors.white,
                                        textColor: greyColor9,
                                      ),
                                    ],
                                    if (state.showHealthHeadsUp &&
                                        !state.showBehaviourHeadsUp) ...[
                                      SizedBox(height: 14.h),
                                      const HeadsUpCard(isHealthNote: true),
                                    ],
                                    SizedBox(height: 14.h),
                                    if (state.hasSleepLogs)
                                      const MainCard()
                                    else
                                      const AddSleepCard(),
                                    SizedBox(height: 18.h),
                                    const ActionGrid(),
                                    SizedBox(height: 18.h),
                                    const VaccinationBanner(),
                                    if (state.hasMultiDayPatterns &&
                                        (state.showBehaviourHeadsUp ||
                                            state.showNoticed)) ...[
                                      SizedBox(height: 18.h),
                                      const NoticedRow(),
                                    ],
                                    if (state.hasMultiDayPatterns &&
                                        state.showNiceWork) ...[
                                      SizedBox(height: 18.h),
                                      const NiceWorkCard(),
                                    ],
                                    if (PilotFeatureFlags
                                            .instance
                                            .enableRestTogetherRecommendations &&
                                        state.showSupportOffer &&
                                        !state.isSupportOfferDismissed &&
                                        !MembershipRepo.instance
                                            .loadState()
                                            .restTogetherEnrolled) ...[
                                      SizedBox(height: 18.h),
                                      const RestTogetherCard(),
                                    ],
                                    if (PilotConfigRepo
                                        .instance
                                        .activeConfig
                                        .doctorIntroEnabled) ...[
                                      SizedBox(height: 18.h),
                                      const DoctorIntroVideoCard(),
                                    ],
                                  ],
                                  SizedBox(height: 100.h),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNoChildCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFF3ECE7)),
      ),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF0E5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.child_care_rounded,
              color: primaryColor,
              size: 32.sp,
            ),
          ),
          16.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.noChildProfileLinked,
            'No child profile linked',
          ).appText(fontSize: 22, color: greyColor9, fraunces: true),
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.noChildProfileLinkedDesc,
            'You are not currently linked to a child. You can create a new child profile to start tracking routines, or ask your partner to send an invite.',
          ).appText(
            fontSize: 14,
            color: greyColor,
            textAlign: TextAlign.center,
            height: 1.4,
          ),
          24.spaceH,
          AppButton(
            title: AppLocale.tr(
              context,
              LocaleKeys.addChildProfileButton,
              'Add child profile',
            ),
            onTap: () async {
              final TodayCubit cubit = context.read<TodayCubit>();
              await context.push(
                RoutePaths.childProfilePath(
                  preferences.getUserModel()?.uid ?? '',
                  fromManageChildren: true,
                ),
              );
              cubit.init();
            },
          ),
        ],
      ),
    );
  }
}
