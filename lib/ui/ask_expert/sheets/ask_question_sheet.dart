import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_check_tile.dart';

/// Opens the asynchronous private Ask an Expert question sheet matching Mockup 17:
/// - Text-only 600-character submission (no photo attachment, no live chat, no AI)
/// - Live multilingual red-flag detection (`Seek urgent medical help`, queue block)
/// - Contact info / link removal guard
/// - Always-visible urgent safety routing
/// - Default-off optional anonymised community library consent.
Future<void> showAskQuestionSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
    ),
    builder: (BuildContext sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: const AskQuestionSheetBody(),
      );
    },
  );
}

class AskQuestionSheetBody extends StatefulWidget {
  const AskQuestionSheetBody({super.key});

  @override
  State<AskQuestionSheetBody> createState() => _AskQuestionSheetBodyState();
}

class _AskQuestionSheetBodyState extends State<AskQuestionSheetBody> {
  static const List<String> _topics = <String>[
    'Sleep & routines',
    'Feeding & nutrition',
    'Behaviour & feelings',
    'Parent wellbeing',
  ];

  final TextEditingController _controller = TextEditingController();
  String _selectedTopic = _topics.first;
  bool _includeChildAge = false;
  bool _includeRoutineContext = false;
  bool _allowAnonymisedLibrary = false;
  bool _submitting = false;
  AskExpertSafetyResult _safety = const AskExpertSafetyResult();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQuestionChanged(String value) {
    setState(() {
      _safety = AskExpertSafetyFilter.evaluate(value);
    });
  }

  String _localizedTopic(BuildContext context, String topic) {
    switch (topic) {
      case 'Sleep & routines':
        return AppLocale.tr(
          context,
          LocaleKeys.qaTopicSleepRoutines,
          'Sleep & routines',
        );
      case 'Feeding & nutrition':
        return AppLocale.tr(
          context,
          LocaleKeys.qaTopicFeedingNutrition,
          'Feeding & nutrition',
        );
      case 'Behaviour & feelings':
        return AppLocale.tr(
          context,
          LocaleKeys.qaTopicBehaviourFeelings,
          'Behaviour & feelings',
        );
      case 'Parent wellbeing':
        return AppLocale.tr(
          context,
          LocaleKeys.catParentWellbeing,
          'Parent wellbeing',
        );
      default:
        return topic;
    }
  }

  Future<void> _submit() async {
    final AskExpertSafetyResult latestSafety = AskExpertSafetyFilter.evaluate(
      _controller.text,
    );
    if (_submitting || latestSafety.blocksQueue) {
      if (mounted) {
        setState(() => _safety = latestSafety);
      }
      return;
    }
    setState(() => _submitting = true);
    try {
      final bool ok = await context.read<AskExpertCubit>().submitQuestion(
        topicLabel: _selectedTopic,
        questionText: _controller.text,
        includeChildAge: _includeChildAge,
        includeRoutineContext: _includeRoutineContext,
        allowAnonymisedLibrary: _allowAnonymisedLibrary,
      );
      if (!mounted) {
        return;
      }
      if (ok) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String text = _controller.text;
    final String trimmed = text.trim();
    final int meaningfulChars = RegExp(
      r'[a-zA-Z0-9\u0900-\u0D7F]',
    ).allMatches(trimmed).length;
    final bool canSubmit =
        !_submitting &&
        trimmed.length <= 600 &&
        meaningfulChars >= 8 &&
        !_safety.blocksQueue;

    return SafeArea(
      child: SingleChildScrollView(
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
            14.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.askAQuestionBtn,
              'Ask a question',
            ).appText(
              fontSize: 24,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
            ),
            4.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.askQuestionSheetInfoBanner,
              'Written asynchronous reply from our team · expected reply: 1 working day* · not live chat.',
            ).appText(
              fontSize: 12.5,
              color: greyColor6,
              height: 1.35,
              textAlign: TextAlign.start,
            ),
            14.spaceH,
            DropdownButtonFormField<String>(
              initialValue: _selectedTopic,
              dropdownColor: Colors.white,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFFAF8F6),
                labelText: AppLocale.tr(
                  context,
                  LocaleKeys.topicLabel,
                  'Topic',
                ),
                labelStyle: getTextStyle(fontSize: 13, color: greyColor6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: secondaryColor),
                ),
              ),
              items: _topics
                  .map(
                    (String topic) => DropdownMenuItem<String>(
                      value: topic,
                      child: _localizedTopic(context, topic).appText(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (String? next) {
                if (next != null) {
                  setState(() => _selectedTopic = next);
                }
              },
            ),
            12.spaceH,
            TextField(
              controller: _controller,
              maxLength: 600,
              maxLines: 4,
              onChanged: _onQuestionChanged,
              style: getTextStyle(fontSize: 14, color: darkBlue),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFFAF8F6),
                hintText: AppLocale.tr(
                  context,
                  LocaleKeys.describeQuestionHintPrivacy,
                  'Describe your parenting question clearly (no phone numbers, emails, or urgent medical emergencies).',
                ),
                hintStyle: getTextStyle(fontSize: 13.5, color: greyColor6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: const BorderSide(color: secondaryColor),
                ),
              ),
            ),
            if (_safety.isUrgentRedFlag) ...<Widget>[
              10.spaceH,
              _buildUrgentMedicalBanner(context),
            ] else if (_safety.hasContactDetails) ...<Widget>[
              10.spaceH,
              _buildContactWarningBanner(),
            ],
            10.spaceH,
            AppCheckTile(
              value: _includeChildAge,
              fontSize: 13,
              label: AppLocale.tr(
                context,
                LocaleKeys.includeChildAgeContext,
                'Include child age context',
              ),
              onChanged: (bool v) => setState(() => _includeChildAge = v),
            ),
            8.spaceH,
            AppCheckTile(
              value: _includeRoutineContext,
              fontSize: 13,
              label: AppLocale.tr(
                context,
                LocaleKeys.includeRoutineSummary,
                'Include routine summary',
              ),
              onChanged: (bool v) => setState(() => _includeRoutineContext = v),
            ),
            8.spaceH,
            AppCheckTile(
              value: _allowAnonymisedLibrary,
              fontSize: 12.5,
              labelColor: greyColor6,
              label: AppLocale.tr(
                context,
                LocaleKeys.allowAnonymisedQaOptIn,
                'Allow anonymised version in Q&A library (optional · off by default)',
              ),
              onChanged: (bool v) =>
                  setState(() => _allowAnonymisedLibrary = v),
            ),
            10.spaceH,
            GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                context.push(RoutePaths.safetyConcern);
              },
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.needUrgentHelpEmergencyLink,
                    'Need urgent help right now? View emergency guidance ->',
                  ).appText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                    textAlign: TextAlign.start,
                  ),
            ),
            14.spaceH,
            Opacity(
              opacity: canSubmit ? 1.0 : 0.45,
              child: AppButton(
                height: 48.h,
                padding: EdgeInsets.zero,
                title: _submitting
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.sendingAction,
                        'Sending...',
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.sendPrivateQuestionBtn,
                        'Send private question',
                      ),
                onTap: canSubmit ? _submit : () {},
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUrgentMedicalBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE5DF),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: primaryColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.warning_amber_rounded,
                color: primaryColor,
                size: 20.sp,
              ),
              8.spaceW,
              Expanded(
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.seekUrgentMedicalHelp,
                      'Seek urgent medical help',
                    ).appText(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
              ),
            ],
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.urgentSymptomCannotQueueMsg,
            'This question mentions an urgent symptom and cannot be queued for asynchronous review. Please contact emergency services or your pediatrician immediately.',
          ).appText(
            fontSize: 12.5,
            color: darkBlue,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          10.spaceH,
          AppButton(
            height: 42.h,
            padding: EdgeInsets.zero,
            title: AppLocale.tr(
              context,
              LocaleKeys.openUrgentHelpOptionsBtn,
              'Open urgent help options',
            ),
            onTap: () {
              Navigator.of(context).pop();
              context.push(RoutePaths.safetyConcern);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContactWarningBanner() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: yellowColor1),
      ),
      child:
          AppLocale.tr(
            context,
            LocaleKeys.removeContactDetailsBeforeSubmitting,
            'For your family’s privacy, please remove phone numbers, email addresses, or website links before submitting.',
          ).appText(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
    );
  }
}
