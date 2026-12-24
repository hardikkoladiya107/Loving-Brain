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
    backgroundColor: Colors.white,
    isScrollControlled: true,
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
  int _selectedRating = 0;
  bool _submitting = false;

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
              context,
              LocaleKeys.pilotFeedbackTitle,
              'Share pilot feedback',
            ).appText(
              fontSize: 24,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
            ),
            6.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.pilotFeedbackSubtitle,
              'How helpful has LovingBrain been for your routine? Only your rating (1-5) is saved.',
            ).appText(
              fontSize: 13.5,
              color: greyColor6,
              height: 1.4,
              textAlign: TextAlign.start,
            ),
            18.spaceH,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List<Widget>.generate(5, (int index) {
                final int score = index + 1;
                final bool active = _selectedRating >= score;
                return GestureDetector(
                  onTap: () => setState(() => _selectedRating = score),
                  child: Container(
                    width: 54.w,
                    height: 54.w,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFFFEFE6) : Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: active ? primaryColor : const Color(0xFFEAE3DC),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          active
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: active ? primaryColor : greyColor4,
                          size: 22.sp,
                        ),
                        2.spaceH,
                        '$score'.appText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            20.spaceH,
            Opacity(
              opacity: _selectedRating > 0 && !_submitting ? 1.0 : 0.45,
              child: AppButton(
                height: 48.h,
                padding: EdgeInsets.zero,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.submitFeedbackBtn,
                  'Submit rating',
                ),
                onTap: _selectedRating > 0 && !_submitting ? _submit : () {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}
