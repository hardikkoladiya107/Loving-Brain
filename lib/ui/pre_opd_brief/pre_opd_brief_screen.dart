import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';
import 'package:share_plus/share_plus.dart';

import 'bloc/pre_opd_brief_cubit.dart';
import 'bloc/pre_opd_brief_state.dart';

/// Visit Summary (Pre-OPD Summary) matching Mockup 4 Screen 2:
/// Auto-summarizes recent saved Sleep, Feeding, and Health updates + 1 editable
/// question for the doctor, with manual "Share summary" confirmation.
class PreOpdBriefScreen extends StatefulWidget {
  const PreOpdBriefScreen({super.key, this.initialQuestion = ''});

  final String initialQuestion;

  @override
  State<PreOpdBriefScreen> createState() => _PreOpdBriefScreenState();
}

class _PreOpdBriefScreenState extends State<PreOpdBriefScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final PreOpdBriefCubit cubit = context.read<PreOpdBriefCubit>();
      await cubit.init();
      if (!mounted) {
        return;
      }
      final String injected = widget.initialQuestion.trim();
      if (injected.isNotEmpty) {
        final String existing = cubit.state.topQuestion.trim();
        if (existing.isEmpty) {
          cubit.updateTopQuestion(injected);
        } else if (!existing.toLowerCase().contains(injected.toLowerCase())) {
          cubit.updateTopQuestion('$existing · $injected');
        }
      }
    });
  }

  Future<void> _editUpdatesDialog(
    BuildContext context,
    PreOpdBriefCubit cubit,
    PreOpdBriefState state,
  ) async {
    final ({String sleep, String feeding, String health})? result =
        await showDialog<({String sleep, String feeding, String health})>(
          context: context,
          builder: (BuildContext dialogContext) {
            return TextControllerScope(
              initialTexts: <String>[
                state.sleepObservation,
                state.feedingObservation,
                state.healthObservation,
              ],
              builder:
                  (
                    BuildContext scopeCtx,
                    List<TextEditingController> controllers,
                  ) {
                    final TextEditingController sleepCtrl = controllers[0];
                    final TextEditingController feedingCtrl = controllers[1];
                    final TextEditingController healthCtrl = controllers[2];
                    return AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22.r),
                      ),
                      title: AppLocale.tr(
                        dialogContext,
                        LocaleKeys.editVisitNotesTitle,
                        'Edit visit notes',
                      ).appText(fontSize: 20, fraunces: true, color: darkBlue),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (cubit.canViewSleep) ...<Widget>[
                              AppLocale.tr(
                                dialogContext,
                                LocaleKeys.sleep,
                                'Sleep',
                              ).appText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                              ),
                              4.spaceH,
                              TextField(
                                controller: sleepCtrl,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  border: const OutlineInputBorder(),
                                  hintText: AppLocale.tr(
                                    dialogContext,
                                    LocaleKeys.sleepObservationLabel,
                                    'Sleep observation',
                                  ),
                                ),
                              ),
                              10.spaceH,
                            ],
                            if (cubit.canViewFeeding) ...<Widget>[
                              AppLocale.tr(
                                dialogContext,
                                LocaleKeys.quickUpdateFeeding,
                                'Feeding',
                              ).appText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                              ),
                              4.spaceH,
                              TextField(
                                controller: feedingCtrl,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  border: const OutlineInputBorder(),
                                  hintText: AppLocale.tr(
                                    dialogContext,
                                    LocaleKeys.feedingObservationLabel,
                                    'Feeding observation',
                                  ),
                                ),
                              ),
                              10.spaceH,
                            ],
                            if (cubit.canViewHealth) ...<Widget>[
                              AppLocale.tr(
                                dialogContext,
                                LocaleKeys.quickUpdateHealth,
                                'Health',
                              ).appText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                              ),
                              4.spaceH,
                              TextField(
                                controller: healthCtrl,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  border: const OutlineInputBorder(),
                                  hintText: AppLocale.tr(
                                    dialogContext,
                                    LocaleKeys.healthObservationLabel,
                                    'Health observation',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: AppLocale.tr(
                            dialogContext,
                            LocaleKeys.cancel,
                            'Cancel',
                          ).appText(color: greyColor6),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, (
                            sleep: sleepCtrl.text,
                            feeding: feedingCtrl.text,
                            health: healthCtrl.text,
                          )),
                          child:
                              AppLocale.tr(
                                dialogContext,
                                LocaleKeys.save,
                                'Save',
                              ).appText(
                                color: primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    );
                  },
            );
          },
        );

    if (result != null && mounted) {
      cubit.updateSleep(result.sleep);
      cubit.updateFeeding(result.feeding);
      cubit.updateHealth(result.health);
    }
  }

  Future<void> _editDoctorQuestionDialog(
    BuildContext context,
    PreOpdBriefCubit cubit,
    PreOpdBriefState state,
  ) async {
    final String? updated = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: <String>[state.topQuestion],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController qCtrl = controllers.first;
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                  title: AppLocale.tr(
                    dialogContext,
                    LocaleKeys.questionForYourDoctor,
                    'Question for your doctor',
                  ).appText(fontSize: 20, fraunces: true, color: darkBlue),
                  content: TextField(
                    controller: qCtrl,
                    maxLines: 3,
                    autofocus: true,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      hintText: AppLocale.tr(
                        dialogContext,
                        LocaleKeys.whatShouldIKeepTrackBeforeNextVisitHint,
                        'What should I keep track of before the next visit?',
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: AppLocale.tr(
                        dialogContext,
                        LocaleKeys.cancel,
                        'Cancel',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext, qCtrl.text.trim()),
                      child:
                          AppLocale.tr(
                            dialogContext,
                            LocaleKeys.save,
                            'Save',
                          ).appText(
                            color: primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                );
              },
        );
      },
    );
    if (updated != null && mounted) {
      cubit.updateTopQuestion(updated);
    }
  }

  Future<void> _shareSummary(
    BuildContext context,
    PreOpdBriefCubit cubit,
  ) async {
    final String shareSubject = AppLocale.tr(
      context,
      LocaleKeys.visitSummaryTitle,
      'Visit summary',
    );
    final String savedCopiedToast = AppLocale.tr(
      context,
      LocaleKeys.visitSummarySavedAndCopiedToast,
      'Visit summary saved and copied to clipboard.',
    );
    final PreOpdBriefModel? saved = await cubit.generateAndSaveBrief();
    final String text = saved?.summaryText ?? cubit.buildShareableSummaryText();
    await Clipboard.setData(ClipboardData(text: text));
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: shareSubject),
      );
    } catch (_) {
      if (mounted) {
        showSnackBar(message: savedCopiedToast, type: SnackBarType.SUCCESS);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PreOpdBriefCubit, PreOpdBriefState>(
      listener: (BuildContext context, PreOpdBriefState state) {
        state.saveStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message:
                  msg?.toString() ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.visitSummarySavedSimpleToast,
                    'Visit summary saved',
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
      builder: (BuildContext context, PreOpdBriefState state) {
        final PreOpdBriefCubit cubit = context.read<PreOpdBriefCubit>();
        final String questionDisplay = state.topQuestion.trim().isNotEmpty
            ? state.topQuestion.trim()
            : AppLocale.tr(
                context,
                LocaleKeys.tapEditToAddTopQuestionHint,
                'Tap Edit to add your top question for the doctor.',
              );

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        PhaseBHubHeader(
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.visitSummaryTitle,
                            'Visit summary',
                          ),
                          subtitle: AppLocale.tr(
                            context,
                            LocaleKeys.childsUpdatesLast7DaysSub,
                            '${state.childName}’s updates · Last 7 days',
                            namedArgs: <String, String>{
                              'childName': state.childName,
                            },
                          ),
                          childName: state.childName,
                          onChildChanged: cubit.init,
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
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Expanded(
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.recentUpdatesTitle,
                                          'Recent updates',
                                        ).appText(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: darkBlue,
                                          textAlign: TextAlign.start,
                                        ),
                                  ),
                                  if (cubit.canViewSleep ||
                                      cubit.canViewFeeding ||
                                      cubit.canViewHealth)
                                    TextButton(
                                      onPressed: () => _editUpdatesDialog(
                                        context,
                                        cubit,
                                        state,
                                      ),
                                      child:
                                          AppLocale.tr(
                                            context,
                                            LocaleKeys.edit,
                                            'Edit',
                                          ).appText(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFFD96443),
                                          ),
                                    ),
                                ],
                              ),
                              8.spaceH,
                              _SummaryCategoryRow(
                                icon: Icons.nightlight_round,
                                iconBg: const Color(0xFFF3F1FC),
                                iconColor: secondaryColor,
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.sleep,
                                  'Sleep',
                                ),
                                summary: cubit.canViewSleep
                                    ? state.sleepObservation
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys
                                            .sleepRecordsRestrictedPrivacy,
                                        'Sleep records are restricted by parent privacy settings.',
                                      ),
                              ),
                              const Divider(
                                height: 18,
                                color: Color(0xFFF2ECE6),
                              ),
                              _SummaryCategoryRow(
                                icon: Icons.local_drink_outlined,
                                iconBg: const Color(0xFFFFF4DC),
                                iconColor: const Color(0xFFB87000),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.quickUpdateFeeding,
                                  'Feeding',
                                ),
                                summary: cubit.canViewFeeding
                                    ? state.feedingObservation
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys
                                            .feedingNotesRestrictedPrivacy,
                                        'Feeding records are restricted by parent privacy settings.',
                                      ),
                              ),
                              const Divider(
                                height: 18,
                                color: Color(0xFFF2ECE6),
                              ),
                              _SummaryCategoryRow(
                                icon: Icons.medical_information_rounded,
                                iconBg: const Color(0xFFFFEFE9),
                                iconColor: const Color(0xFFD96443),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.quickUpdateHealth,
                                  'Health',
                                ),
                                summary: cubit.canViewHealth
                                    ? state.healthObservation
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys.healthNotesRestrictedPrivacy,
                                        'Health notes are restricted by parent privacy settings.',
                                      ),
                              ),
                            ],
                          ),
                        ),
                        16.spaceH,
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
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Expanded(
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.questionForYourDoctor,
                                          'Question for your doctor',
                                        ).appText(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                          color: darkBlue,
                                          textAlign: TextAlign.start,
                                        ),
                                  ),
                                  TextButton(
                                    onPressed: () => _editDoctorQuestionDialog(
                                      context,
                                      cubit,
                                      state,
                                    ),
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.edit,
                                          'Edit',
                                        ).appText(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFD96443),
                                        ),
                                  ),
                                ],
                              ),
                              8.spaceH,
                              InkWell(
                                borderRadius: BorderRadius.circular(16.r),
                                onTap: () => _editDoctorQuestionDialog(
                                  context,
                                  cubit,
                                  state,
                                ),
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(14.w),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF4F2FC),
                                    borderRadius: BorderRadius.circular(16.r),
                                  ),
                                  child: questionDisplay.appText(
                                    fontSize: 14,
                                    color: state.topQuestion.trim().isNotEmpty
                                        ? darkBlue
                                        : greyColor6,
                                    textAlign: TextAlign.start,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (state.formError.isNotEmpty) ...<Widget>[
                          10.spaceH,
                          state.formError.appText(
                            fontSize: 12.5,
                            color: const Color(0xFFD84315),
                            textAlign: TextAlign.start,
                          ),
                        ],
                        16.spaceH,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 16.sp,
                              color: greyColor6,
                            ),
                            8.spaceW,
                            Expanded(
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.visitSummaryConsentNote,
                                    'From your updates. Review before sharing. Nothing is sent automatically.',
                                  ).appText(
                                    fontSize: 12.5,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                    height: 1.35,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 50.h,
                    backgroundColor: const Color(0xFFE06547),
                    borderColor: const Color(0xFFE06547),
                    widget: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.ios_share_rounded,
                            color: Colors.white,
                            size: 18.sp,
                          ),
                          8.spaceW,
                          Flexible(
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.shareSummaryBtn,
                                  'Share summary',
                                ).appText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  textAlign: TextAlign.center,
                                ),
                          ),
                        ],
                      ),
                    ),
                    onTap: () => _shareSummary(context, cubit),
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

class _SummaryCategoryRow extends StatelessWidget {
  const _SummaryCategoryRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.summary,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 34.w,
          height: 34.w,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, size: 17.sp, color: iconColor),
        ),
        12.spaceW,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              title.appText(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              2.spaceH,
              summary.appText(
                fontSize: 13,
                color: greyColor6,
                textAlign: TextAlign.start,
                height: 1.35,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
