import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/programs_state.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Programs Hub matching Mockup 13 (`Programs`, `My learning`,
/// doctor-review disclosure banner, `Rest Together`, `Ask an Expert`, and
/// non-mascot editorial `Short programs`).
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key, this.initialProgramId = ''});

  final String initialProgramId;

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  MembershipStateData _membership = const MembershipStateData();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshHub();
    });
  }

  void _refreshHub() {
    if (!mounted) {
      return;
    }
    context.read<ProgramsCubit>().init(
      initialProgramId: widget.initialProgramId,
    );
    setState(() {
      _membership = MembershipRepo.instance.loadState();
    });
  }

  Future<void> _pushAndRefresh(String route, {Object? extra}) async {
    await context.push(route, extra: extra);
    if (mounted) {
      _refreshHub();
    }
  }

  void _showMyLearningSheet(CarePartnerSnapshot? snapshot) {
    final List<ShortProgramItem> startedShort = ProgramsAndExpertContent
        .shortPrograms
        .where((ShortProgramItem item) {
          return MembershipRepo.instance
              .loadCompletedLessons(item.programId)
              .isNotEmpty;
        })
        .toList();
    final List<ProgramCatalogItem> enrolledCatalog = ProgramsCatalog.allPrograms
        .where((ProgramCatalogItem item) {
          return snapshot?.programProgress[item.programId] != null;
        })
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        final bool nothingStarted =
            !_membership.restTogetherEnrolled &&
            startedShort.isEmpty &&
            enrolledCatalog.isEmpty;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 44.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: greyColor5,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
                16.spaceH,
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.myLearningTitle,
                  'My learning',
                ).appText(
                  fontSize: 24,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                6.spaceH,
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.resumeActiveProgramsSubtitle,
                  'Resume active programs and self-paced guides.',
                ).appText(
                  fontSize: 13,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
                16.spaceH,
                if (_membership.restTogetherEnrolled) ...<Widget>[
                  _buildLearningTile(
                    title: AppLocale.tr(
                      sheetContext,
                      LocaleKeys.restTogetherTitle,
                      'Rest Together',
                    ),
                    subtitle: AppLocale.tr(
                      sheetContext,
                      LocaleKeys.dayOf21Enrolled,
                      'Day ${(_membership.restTogetherCompletedDays.length + 1).clamp(1, 21)} of 21 · Enrolled',
                      namedArgs: <String, String>{
                        'day':
                            (_membership.restTogetherCompletedDays.length + 1)
                                .clamp(1, 21)
                                .toString(),
                      },
                    ),
                    tint: const Color(0xFFFFEFE6),
                    accent: primaryColor,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pushAndRefresh(RoutePaths.restTogether);
                    },
                  ),
                  10.spaceH,
                ],
                for (final ShortProgramItem item in startedShort) ...<Widget>[
                  _buildLearningTile(
                    title: item.title,
                    subtitle: AppLocale.tr(
                      sheetContext,
                      LocaleKeys.guidesReadProgress,
                      '${MembershipRepo.instance.loadCompletedLessons(item.programId).length} of ${item.lessons.length} guides read',
                      namedArgs: <String, String>{
                        'done': MembershipRepo.instance
                            .loadCompletedLessons(item.programId)
                            .length
                            .toString(),
                        'total': item.lessons.length.toString(),
                      },
                    ),
                    tint: Color(item.cardTintHex),
                    accent: Color(item.accentColorHex),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pushAndRefresh(
                        RoutePaths.shortProgramDetail,
                        extra: item.programId,
                      );
                    },
                  ),
                  10.spaceH,
                ],
                for (final ProgramCatalogItem item
                    in enrolledCatalog) ...<Widget>[
                  _buildLearningTile(
                    title: item.title,
                    subtitle: item.subtitle,
                    tint: const Color(0xFFF3F2FF),
                    accent: secondaryColor,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pushAndRefresh(
                        RoutePaths.enrolledJourney,
                        extra: item.programId,
                      );
                    },
                  ),
                  10.spaceH,
                ],
                if (nothingStarted)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF6F1),
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: const Color(0xFFF0E9E2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.noActiveProgramYet,
                          'No active program yet',
                        ).appText(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.exploreProgramsPrompt,
                          'Explore Rest Together or open any short guide below to begin at your own pace.',
                        ).appText(
                          fontSize: 13,
                          color: greyColor6,
                          height: 1.4,
                          textAlign: TextAlign.start,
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

  Widget _buildLearningTile({
    required String title,
    required String subtitle,
    required Color tint,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: <Widget>[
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
                  3.spaceH,
                  subtitle.appText(
                    fontSize: 12.5,
                    color: greyColor,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 15.sp, color: darkBlue),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProgramsCubit, ProgramsState>(
      listener: (BuildContext context, ProgramsState state) {
        state.progressStatus.whenOrNull(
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
      builder: (BuildContext context, ProgramsState state) {
        final ChildModel? activeChild = preferences.getChildModel();
        final String childName =
            (activeChild?.childName?.trim().isNotEmpty ?? false)
            ? activeChild!.childName!.trim()
            : AppLocale.tr(context, LocaleKeys.child, 'Child');
        final String ageSubtitle = AgeUtils.childAgeSubtitle(activeChild);
        final CarePartnerSnapshot? snapshot = state.snapshot;
        final bool hasCarePassAccess =
            snapshot != null && snapshot.carePass.hasFullProgramAccess();
        final MembershipConfig config = PilotConfigRepo.instance.activeConfig;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshHub();
              },
              child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
                children: <Widget>[
                  _buildTopBar(context, childName, snapshot),
                  14.spaceH,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            AppLocale.tr(
                              context,
                              LocaleKeys.programsTitle,
                              'Programs',
                            ).appText(
                              fontSize: 30,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                              height: 1.12,
                            ),
                            4.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.programsSubtitle,
                              'Structured support & short guides',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                            if (ageSubtitle.isNotEmpty) ...<Widget>[
                              2.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.childWithAgeSubtitle,
                                '$childName · $ageSubtitle',
                                namedArgs: <String, String>{
                                  'childName': childName,
                                  'age': ageSubtitle,
                                },
                              ).appText(
                                fontSize: 12,
                                color: greyColor13,
                                textAlign: TextAlign.start,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  16.spaceH,
                  _buildDoctorReviewedDisclosureCard(),
                  if (PilotFeatureFlags
                          .instance
                          .enableRestTogetherRecommendations ||
                      _membership.restTogetherEnrolled) ...<Widget>[
                    16.spaceH,
                    _buildRestTogetherFeaturedCard(config),
                  ],
                  if (PilotFeatureFlags.instance.enableAskAnExpert) ...<Widget>[
                    16.spaceH,
                    _buildAskAnExpertCard(),
                  ],
                  if (PilotFeatureFlags
                      .instance
                      .enableShortPrograms) ...<Widget>[
                    22.spaceH,
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              AppLocale.tr(
                                context,
                                LocaleKeys.shortProgramsTitle,
                                'Short programs',
                              ).appText(
                                fontSize: 22,
                                fraunces: true,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                              ),
                              2.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.calmSelfPacedPreviewSubtitle,
                                'Calm, self-paced parent guides · preview first',
                              ).appText(
                                fontSize: 12.5,
                                color: greyColor6,
                                textAlign: TextAlign.start,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    12.spaceH,
                    _buildShortProgramsGrid(hasCarePassAccess),
                  ],
                  if (hasCarePassAccess) ...<Widget>[
                    20.spaceH,
                    _buildCarePassCatalogSection(snapshot),
                  ],
                  if (PilotFeatureFlags.instance.showSubscriptionUi ||
                      PilotFeatureFlags
                          .instance
                          .enablePaidSubscriptions) ...<Widget>[
                    18.spaceH,
                    _buildMembershipSummaryFooter(hasCarePassAccess),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    String childName,
    CarePartnerSnapshot? snapshot,
  ) {
    return Row(
      children: <Widget>[
        if (Navigator.of(context).canPop()) ...<Widget>[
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
          8.spaceW,
        ],
        Flexible(
          child: GestureDetector(
            onTap: () async {
              await showChildSwitcherSheet(context);
              if (mounted) {
                _refreshHub();
              }
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(color: const Color(0xFFF0E9E2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircleAvatar(
                    radius: 11.r,
                    backgroundColor: const Color(0xFFF6C65B),
                    child: Icon(Icons.person, size: 13.sp, color: Colors.white),
                  ),
                  6.spaceW,
                  Flexible(
                    child: childName.appText(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  4.spaceW,
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16.sp,
                    color: greyColor6,
                  ),
                ],
              ),
            ),
          ),
        ),
        8.spaceW,
        Flexible(
          child: GestureDetector(
            onTap: () => _showMyLearningSheet(snapshot),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: const Color(0xFFE7DFD7)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.auto_stories_outlined,
                    size: 15.sp,
                    color: secondaryColor,
                  ),
                  6.spaceW,
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.myLearningTitle,
                            'My learning',
                          ).appText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            maxLines: 1,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDoctorReviewedDisclosureCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: const Color(0xFFEFE8E1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 58.w,
            height: 36.w,
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  child: _buildPortraitChip('DR', const Color(0xFF665FCE)),
                ),
                Positioned(
                  left: 22.w,
                  child: _buildPortraitChip('LC', const Color(0xFF2B7A56)),
                ),
              ],
            ),
          ),
          10.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 6.w,
                  runSpacing: 4.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.doctorReviewedProgramsTitle,
                      'Doctor-reviewed programs',
                    ).appText(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F2FF),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.samplePortraitsReviewPending,
                            'Sample portraits · review pending',
                          ).appText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: secondaryColor,
                          ),
                    ),
                  ],
                ),
                6.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.doctorReviewedProgramsDesc,
                  'Practical, steady support prepared with pediatric and maternal educators. Educational guidance, not personal medical care.',
                ).appText(
                  fontSize: 12.5,
                  color: greyColor6,
                  height: 1.4,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitChip(String initials, Color color) {
    return Container(
      width: 34.w,
      height: 34.w,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: initials.appText(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
  }

  Widget _buildRestTogetherFeaturedCard(MembershipConfig config) {
    final bool enrolled = _membership.restTogetherEnrolled;
    final int day = (_membership.restTogetherCompletedDays.length + 1).clamp(
      1,
      21,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEFE6),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 54.w,
                height: 54.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  image: DecorationImage(
                    fit: BoxFit.cover,
                    image: AssetImage(
                      Assets.v2.images.imgRestTogetherFamily.path,
                    ),
                  ),
                ),
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.twentyOneDayGuidedSleepProgramUpper,
                      '21-DAY GUIDED SLEEP PROGRAM',
                    ).appText(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                      textAlign: TextAlign.start,
                    ),
                    3.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.restTogetherTitle,
                      'Rest Together',
                    ).appText(
                      fontSize: 22,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: enrolled ? lightGreenColor : Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child:
                    (enrolled
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.dayOf21Slash,
                                'Day $day / 21',
                                namedArgs: <String, String>{
                                  'day': day.toString(),
                                },
                              )
                            : '₹${config.restTogetherPriceInr}')
                        .appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: enrolled ? greenColor : darkBlue,
                        ),
              ),
            ],
          ),
          12.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.restTogetherProgramCardDesc,
            'Structured evening routines, daily 5-minute steps, group sessions, and mentor Q&A. One-time program fee — no subscription needed.',
          ).appText(
            fontSize: 13,
            color: greyColor,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          14.spaceH,
          AppButton(
            height: 46.h,
            padding: EdgeInsets.zero,
            title: enrolled
                ? AppLocale.tr(
                    context,
                    LocaleKeys.continueProgramAction,
                    'Continue program',
                  )
                : AppLocale.tr(
                    context,
                    LocaleKeys.exploreProgramAction,
                    'Explore program',
                  ),
            onTap: () => _pushAndRefresh(RoutePaths.restTogether),
          ),
        ],
      ),
    );
  }

  Widget _buildAskAnExpertCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F2FF),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: secondaryColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              Icons.question_answer_outlined,
              color: secondaryColor,
              size: 22.sp,
            ),
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppLocale.tr(
                  context,
                  LocaleKeys.askAnExpertTitle,
                  'Ask an Expert',
                ).appText(
                  fontSize: 18,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                4.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.askExpertProgramBannerDesc,
                  'Browse reviewed answers & submit a private written question · expected reply 1 working day* (not live chat).',
                ).appText(
                  fontSize: 12.5,
                  color: greyColor,
                  height: 1.4,
                  textAlign: TextAlign.start,
                ),
                12.spaceH,
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: secondaryColor.withValues(alpha: 0.35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 10.h,
                    ),
                  ),
                  onPressed: () => _pushAndRefresh(RoutePaths.askExpert),
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.exploreQaAction,
                        'Explore Q&A',
                      ).appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: secondaryColor,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortProgramsGrid(bool hasCarePassAccess) {
    final List<ShortProgramItem> items = ProgramsAndExpertContent.shortPrograms;
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final ShortProgramItem left = items[i];
      final ShortProgramItem? right = i + 1 < items.length
          ? items[i + 1]
          : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _buildShortProgramCard(left, hasCarePassAccess)),
              12.spaceW,
              Expanded(
                child: right != null
                    ? _buildShortProgramCard(right, hasCarePassAccess)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < items.length) {
        rows.add(12.spaceH);
      }
    }
    return Column(children: rows);
  }

  Widget _buildShortProgramCard(ShortProgramItem item, bool hasCarePassAccess) {
    final int doneCount = MembershipRepo.instance
        .loadCompletedLessons(item.programId)
        .length;
    final Color accent = Color(item.accentColorHex);
    final Color tint = Color(item.cardTintHex);
    final bool unlocked =
        !PilotFeatureFlags.instance.enablePaidSubscriptions ||
        _membership.isPlusActive;

    return GestureDetector(
      onTap: () =>
          _pushAndRefresh(RoutePaths.shortProgramDetail, extra: item.programId),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: accent.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                6.spaceW,
                Expanded(
                  child: item.categoryLabel.appText(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accent,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                  ),
                ),
              ],
            ),
            10.spaceH,
            item.title.appText(
              fontSize: 17,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
              height: 1.18,
            ),
            6.spaceH,
            item.lessonCountLabel.appText(
              fontSize: 11.5,
              color: greyColor,
              height: 1.35,
              textAlign: TextAlign.start,
            ),
            const Spacer(),
            10.spaceH,
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child:
                  (doneCount > 0
                          ? AppLocale.tr(
                              context,
                              LocaleKeys.doneCountFraction,
                              '$doneCount/${item.lessons.length} done',
                              namedArgs: <String, String>{
                                'done': doneCount.toString(),
                                'total': item.lessons.length.toString(),
                              },
                            )
                          : unlocked
                          ? AppLocale.tr(
                              context,
                              LocaleKeys.unlockedLabel,
                              'Unlocked',
                            )
                          : AppLocale.tr(
                              context,
                              LocaleKeys.previewLessonLabel,
                              'Preview lesson',
                            ))
                      .appText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: doneCount > 0 ? greenColor : darkBlue,
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarePassCatalogSection(CarePartnerSnapshot snapshot) {
    final String partnerName = snapshot.clinicPartner?.name.trim() ?? '';
    final String sponsorName = snapshot.carePass.clinicSponsorName.trim();
    final String clinicName = partnerName.isNotEmpty
        ? partnerName
        : sponsorName.isNotEmpty
        ? sponsorName
        : AppLocale.tr(
            context,
            LocaleKeys.partnerClinicDefault,
            'Partner Clinic',
          );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: const Color(0xFFE6EFEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.verified_rounded, color: greenColor, size: 18.sp),
              8.spaceW,
              Expanded(
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.includedWithClinicCarePass,
                      'Included with $clinicName Care Pass',
                      namedArgs: <String, String>{'clinicName': clinicName},
                    ).appText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
              ),
            ],
          ),
          8.spaceH,
          for (final ProgramCatalogItem item
              in ProgramsCatalog.allPrograms) ...<Widget>[
            GestureDetector(
              onTap: () => _pushAndRefresh(
                RoutePaths.programmeDetail,
                extra: item.programId,
              ),
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.only(top: 6.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6FAF8),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          item.title.appText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          2.spaceH,
                          item.subtitle.appText(
                            fontSize: 11.5,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: darkBlue,
                      size: 18.sp,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMembershipSummaryFooter(bool hasCarePassAccess) {
    return GestureDetector(
      onTap: () => _pushAndRefresh(RoutePaths.membership),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: const Color(0xFFEDE6DF)),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.workspace_premium_outlined,
              color: primaryColor,
              size: 20.sp,
            ),
            10.spaceW,
            Expanded(
              child:
                  (hasCarePassAccess
                          ? AppLocale.tr(
                              context,
                              LocaleKeys.carePassActiveViewDetails,
                              'Clinic Care Pass active · view membership details',
                            )
                          : _membership.isPlusActive
                          ? AppLocale.tr(
                              context,
                              LocaleKeys.plusActiveManagePlan,
                              'LovingBrain Plus active · manage plan',
                            )
                          : AppLocale.tr(
                              context,
                              LocaleKeys.plusExploreOptionalMembership,
                              'LovingBrain Plus · explore optional membership',
                            ))
                      .appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
            ),
            Icon(Icons.chevron_right_rounded, color: darkBlue, size: 18.sp),
          ],
        ),
      ),
    );
  }
}
