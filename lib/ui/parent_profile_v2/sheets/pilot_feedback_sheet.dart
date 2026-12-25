import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Opens a privacy-safe 1-5 pilot satisfaction survey bottom sheet.
/// Only stores numeric score + submission count (no symptom or health notes).
Future<bool?> showPilotFeedbackSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: const Color(0xFFFEF8F4),
    isScrollControlled: true,
    useSafeArea: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
    ),
    builder: (BuildContext sheetContext) => const _PilotFeedbackSheetBody(),
  );
}

class _PilotFeedbackSheetBody extends StatefulWidget {
  const _PilotFeedbackSheetBody();

  @override
  State<_PilotFeedbackSheetBody> createState() =>
      _PilotFeedbackSheetBodyState();
}

class _PilotFeedbackSheetBodyState extends State<_PilotFeedbackSheetBody> {
  static const Color _accentTerracotta = Color(0xFFC85B40);
  static const Color _starGold = Color(0xFFF2994A);

  int _selectedRating = 0;
  bool _submitting = false;

  String _ratingDescriptor(BuildContext context, int rating) {
    switch (rating) {
      case 1:
        return AppLocale.tr(
          context,
          LocaleKeys.pilotRating1Label,
          'Needs work',
        );
      case 2:
        return AppLocale.tr(
          context,
          LocaleKeys.pilotRating2Label,
          'Could be better',
        );
      case 3:
        return AppLocale.tr(context, LocaleKeys.pilotRating3Label, 'Okay');
      case 4:
        return AppLocale.tr(context, LocaleKeys.pilotRating4Label, 'Helpful');
      case 5:
        return AppLocale.tr(
          context,
          LocaleKeys.pilotRating5Label,
          'Very helpful',
        );
      default:
        return AppLocale.tr(
          context,
          LocaleKeys.pilotRatingPromptHint,
          'Tap a star from 1 to 5',
        );
    }
  }

  Future<void> _submit() async {
    if (_selectedRating < 1 || _submitting) {
      return;
    }
    setState(() => _submitting = true);
    await CarePartnerAnalytics.instance.submitParentSatisfaction(
      rating: _selectedRating,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
    showSnackBar(
      message: AppLocale.tr(
        context,
        LocaleKeys.pilotRatingThankYou,
        'Thank you for rating your pilot experience.',
      ),
      type: SnackBarType.SUCCESS,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasSelection = _selectedRating > 0;
    final bool canSubmit = hasSelection && !_submitting;

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCD3CB),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              14.spaceH,
              Row(
                children: <Widget>[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEDE4),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.star_rounded,
                          size: 14.sp,
                          color: _accentTerracotta,
                        ),
                        5.spaceW,
                        AppLocale.tr(
                          context,
                          LocaleKeys.pilotFeedbackUpper,
                          'PILOT FEEDBACK',
                        ).appText(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _accentTerracotta,
                          letterSpacing: 0.7,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Material(
                    color: Colors.transparent,
                    child: Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFEAE2DA)),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: Center(
                          child: Icon(
                            Icons.close_rounded,
                            size: 18.sp,
                            color: greyColor6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              14.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.pilotFeedbackTitle,
                'Share pilot feedback',
              ).appText(
                fontSize: 24,
                fraunces: true,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              6.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.pilotFeedbackSubtitle,
                'How helpful has LovingBrain been for your routine?',
              ).appText(
                fontSize: 13.5,
                color: greyColor6,
                height: 1.4,
                textAlign: TextAlign.start,
              ),
              18.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 14.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(color: const Color(0xFFEDE4DC)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12.r,
                      offset: Offset(0, 4.h),
                    ),
                  ],
                ),
                child: Column(
                  children: <Widget>[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: hasSelection
                            ? const Color(0xFFFFF3EA)
                            : const Color(0xFFF9F5F1),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            hasSelection
                                ? Icons.star_rounded
                                : Icons.touch_app_outlined,
                            size: 15.sp,
                            color: hasSelection ? _starGold : greyColor6,
                          ),
                          6.spaceW,
                          Flexible(
                            child: _ratingDescriptor(context, _selectedRating)
                                .appText(
                                  fontSize: 12.5,
                                  fontWeight: hasSelection
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: hasSelection
                                      ? _accentTerracotta
                                      : greyColor6,
                                  textAlign: TextAlign.center,
                                ),
                          ),
                        ],
                      ),
                    ),
                    14.spaceH,
                    Row(
                      children: List<Widget>.generate(5, (int index) {
                        final int score = index + 1;
                        final bool isFilled = _selectedRating >= score;
                        final bool isExact = _selectedRating == score;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: index < 4 ? 8.w : 0,
                            ),
                            child: Semantics(
                              button: true,
                              selected: isExact,
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedRating = score),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  height: 64.h,
                                  decoration: BoxDecoration(
                                    color: isExact
                                        ? const Color(0xFFFFECE3)
                                        : isFilled
                                        ? const Color(0xFFFFF7F1)
                                        : const Color(0xFFFCF9F6),
                                    borderRadius: BorderRadius.circular(16.r),
                                    border: Border.all(
                                      color: isExact
                                          ? _accentTerracotta
                                          : isFilled
                                          ? const Color(0xFFF3B79F)
                                          : const Color(0xFFECE4DC),
                                      width: isExact ? 1.6 : 1.0,
                                    ),
                                    boxShadow: isExact
                                        ? <BoxShadow>[
                                            BoxShadow(
                                              color: _accentTerracotta
                                                  .withValues(alpha: 0.14),
                                              blurRadius: 10.r,
                                              offset: Offset(0, 3.h),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Icon(
                                        isFilled
                                            ? Icons.star_rounded
                                            : Icons.star_outline_rounded,
                                        color: isFilled
                                            ? _starGold
                                            : const Color(0xFFB8B0A8),
                                        size: isExact ? 26.sp : 23.sp,
                                      ),
                                      3.spaceH,
                                      '$score'.appText(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isExact
                                            ? _accentTerracotta
                                            : isFilled
                                            ? darkBlue
                                            : greyColor6,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    10.spaceH,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.pilotScaleLowLabel,
                                'Not helpful',
                              ).appText(
                                fontSize: 11.5,
                                color: greyColor6,
                                textAlign: TextAlign.start,
                              ),
                        ),
                        12.spaceW,
                        Flexible(
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.pilotScaleHighLabel,
                                'Very helpful',
                              ).appText(
                                fontSize: 11.5,
                                color: greyColor6,
                                textAlign: TextAlign.end,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              14.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5EFE9),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16.sp,
                      color: const Color(0xFF287D55),
                    ),
                    8.spaceW,
                    Expanded(
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.pilotPrivacyNote,
                            'Only your 1–5 rating is saved. No personal notes or child data are collected.',
                          ).appText(
                            fontSize: 12,
                            color: greyColor,
                            textAlign: TextAlign.start,
                            height: 1.35,
                          ),
                    ),
                  ],
                ),
              ),
              18.spaceH,
              AppButton(
                height: 52.h,
                padding: EdgeInsets.zero,
                isLoading: _submitting,
                backgroundColor: canSubmit
                    ? _accentTerracotta
                    : const Color(0xFFE9DFD7),
                borderColor: canSubmit
                    ? _accentTerracotta
                    : const Color(0xFFE9DFD7),
                textColor: canSubmit ? Colors.white : const Color(0xFF9C9188),
                title: AppLocale.tr(
                  context,
                  LocaleKeys.submitFeedbackBtn,
                  'Submit rating',
                ),
                onTap: canSubmit ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
