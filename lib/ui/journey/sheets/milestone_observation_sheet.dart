import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Bottom sheet matching Mockup 11 panel 3 ("Little Milestones Observation").
/// Parents explicitly choose Yes / Not yet / Not sure; optional and editable anytime.
Future<MilestoneObservationStatus?> showMilestoneObservationSheet(
  BuildContext context, {
  required MilestoneDefinition prompt,
  required String childName,
  required int? ageMonths,
  required MilestoneObservationStatus initialStatus,
}) async {
  return showModalBottomSheet<MilestoneObservationStatus>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    useSafeArea: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
    ),
    builder: (BuildContext sheetContext) {
      MilestoneObservationStatus? selected =
          initialStatus == MilestoneObservationStatus.notAnswered
          ? null
          : initialStatus;
      final String ageBadge = ageMonths != null
          ? AppLocale.tr(
              context,
              LocaleKeys.ageMonthsObservationChip,
              '$ageMonths months · Observation',
              namedArgs: <String, String>{'months': '$ageMonths'},
            )
          : AppLocale.tr(
              context,
              LocaleKeys.everydayObservationChip,
              'Everyday · Observation',
            );

      return StatefulBuilder(
        builder:
            (
              BuildContext sbContext,
              void Function(void Function()) setModalState,
            ) {
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Center(
                          child: Container(
                            width: 40.w,
                            height: 4.h,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0D7CE),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                        ),
                        12.spaceH,
                        Row(
                          children: <Widget>[
                            Expanded(
                              child:
                                  AppLocale.tr(
                                    sbContext,
                                    LocaleKeys.littleMilestonesTitle,
                                    'Little Milestones',
                                  ).appText(
                                    fontSize: 22,
                                    fraunces: true,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(sheetContext).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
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
                          child: ageBadge.appText(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF7D5A00),
                          ),
                        ),
                        14.spaceH,
                        prompt
                            .resolvedQuestion(childName)
                            .appText(
                              fontSize: 22,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                              height: 1.25,
                            ),
                        6.spaceH,
                        AppLocale.tr(
                          sbContext,
                          LocaleKeys.thinkAboutNoticedEverydayDesc,
                          'Think about what you have noticed during everyday life.',
                        ).appText(
                          fontSize: 13.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                        16.spaceH,
                        _ObservationChoiceTile(
                          label: AppLocale.tr(
                            sbContext,
                            LocaleKeys.yesNoticedOption,
                            'Yes, I’ve noticed this!',
                          ),
                          selected:
                              selected == MilestoneObservationStatus.noticed,
                          onTap: () => setModalState(
                            () => selected = MilestoneObservationStatus.noticed,
                          ),
                        ),
                        10.spaceH,
                        _ObservationChoiceTile(
                          label: AppLocale.tr(
                            sbContext,
                            LocaleKeys.notYetOption,
                            'Not yet',
                          ),
                          selected:
                              selected == MilestoneObservationStatus.notYet,
                          onTap: () => setModalState(
                            () => selected = MilestoneObservationStatus.notYet,
                          ),
                        ),
                        10.spaceH,
                        _ObservationChoiceTile(
                          label: AppLocale.tr(
                            sbContext,
                            LocaleKeys.imNotSureOption,
                            'I’m not sure',
                          ),
                          selected:
                              selected == MilestoneObservationStatus.notSure,
                          onTap: () => setModalState(
                            () => selected = MilestoneObservationStatus.notSure,
                          ),
                        ),
                        18.spaceH,
                        AppButton(
                          padding: EdgeInsets.zero,
                          height: 50.h,
                          backgroundColor: selected == null
                              ? const Color(0xFFE7C5BC)
                              : const Color(0xFFE06547),
                          borderColor: selected == null
                              ? const Color(0xFFE7C5BC)
                              : const Color(0xFFE06547),
                          title: AppLocale.tr(
                            sbContext,
                            LocaleKeys.saveObservationBtn,
                            'Save observation',
                          ),
                          onTap: selected == null
                              ? () {}
                              : () => Navigator.of(sheetContext).pop(selected),
                        ),
                        12.spaceH,
                        AppLocale.tr(
                          sbContext,
                          LocaleKeys.milestoneObservationHint,
                          'Optional. You can update this observation later. For concerns, speak with your pediatrician.',
                        ).appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          height: 1.4,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
      );
    },
  );
}

class _ObservationChoiceTile extends StatelessWidget {
  const _ObservationChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18.r),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF3F1FC) : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: selected ? secondaryColor : const Color(0xFFE6DFD8),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? secondaryColor : greyColor6,
              size: 20.sp,
            ),
            10.spaceW,
            Expanded(
              child: label.appText(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
