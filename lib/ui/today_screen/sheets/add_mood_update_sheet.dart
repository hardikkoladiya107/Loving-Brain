import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_choice_chip.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/snack_bar.dart';
import '../bloc/today_cubit.dart';
import '../bloc/today_state.dart';

void showAddMoodUpdateSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFFFFFFFF),
    isScrollControlled: true,
    useSafeArea: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
    ),
    builder: (BuildContext context) => const AddMoodUpdateSheet(),
  );
}

class AddMoodUpdateSheet extends StatelessWidget {
  const AddMoodUpdateSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final List<({String canonical, String labelKey})> parentMoods =
        const <({String canonical, String labelKey})>[
          (canonical: 'Calm', labelKey: LocaleKeys.calm),
          (canonical: 'Tired', labelKey: LocaleKeys.parentStateTired),
          (
            canonical: 'Overwhelmed',
            labelKey: LocaleKeys.parentStateOverwhelmed,
          ),
          (canonical: 'Okay', labelKey: LocaleKeys.parentStateOkay),
        ];
    final List<String> images = <String>[
      Assets.v2.images.imgMoodHappy.path,
      Assets.v2.images.imgMoodGood.path,
      Assets.v2.images.imgMoodStable.path,
      Assets.v2.images.imgMoodBad.path,
      Assets.v2.images.imgMoodSad.path,
    ];

    return BlocConsumer<TodayCubit, TodayState>(
      listener: (BuildContext context, TodayState state) {
        state.saveStatus.whenOrNull(
          data: (_) {
            Navigator.pop(context);
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.moodSavedAsContext,
                'Saved. Feeling stays private — only used to support your context.',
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
      builder: (BuildContext context, TodayState state) {
        final bool isError =
            state.showMoodUpdateErrors && state.selectedChildMoodIndex == -1;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 2.h,
                      width: 60.w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10.r),
                        color: greyColor7,
                      ),
                    ),
                  ],
                ),
                12.spaceH,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.howIsChildFeelingQuestion,
                            'How is ${state.childName.isNotEmpty ? state.childName : AppLocale.tr(context, LocaleKeys.yourChild, 'your child')} feeling?',
                            namedArgs: <String, String>{
                              'childName': state.childName.isNotEmpty
                                  ? state.childName
                                  : AppLocale.tr(
                                      context,
                                      LocaleKeys.yourChild,
                                      'your child',
                                    ),
                            },
                          ).appText(
                            fontSize: 28,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                    ),
                    if (isError) ...[
                      8.spaceW,
                      Icon(Icons.error, color: Colors.red, size: 24.sp),
                    ],
                  ],
                ),
                if (isError) ...[
                  6.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.selectHowChildFeelingError,
                    'Please select how your child is feeling',
                  ).appText(
                    color: Colors.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    textAlign: TextAlign.start,
                  ),
                ],
                12.spaceH,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(images.length, (int index) {
                    final bool isSelected =
                        state.selectedChildMoodIndex == index;
                    final List<({String fallback, String key})>
                    moodLabels = const <({String fallback, String key})>[
                      (fallback: 'Very happy', key: LocaleKeys.moodVeryHappy),
                      (fallback: 'Content', key: LocaleKeys.moodContent),
                      (fallback: 'Neutral', key: LocaleKeys.moodNeutral),
                      (fallback: 'Unsettled', key: LocaleKeys.moodUnsettled),
                      (fallback: 'Upset', key: LocaleKeys.moodUpset),
                    ];
                    final String moodLabel = AppLocale.tr(
                      context,
                      moodLabels[index].key,
                      moodLabels[index].fallback,
                    );
                    return Semantics(
                      label: moodLabel,
                      selected: isSelected,
                      button: true,
                      child: GestureDetector(
                        onTap: () =>
                            context.read<TodayCubit>().setChildMood(index),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFEF8F5)
                                : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: isSelected
                                ? const [
                                    BoxShadow(
                                      color: Color(0x6B6B6B40),
                                      spreadRadius: 1,
                                      blurRadius: 80,
                                    ),
                                  ]
                                : [],
                            border: Border.all(
                              color: isError && !isSelected
                                  ? Colors.red
                                  : (isSelected
                                        ? secondaryColor
                                        : Colors.transparent),
                            ),
                          ),
                          padding: EdgeInsets.all(12.r),
                          child: Container(
                            height: 30.w,
                            width: 30.w,
                            padding: EdgeInsets.all(8.r),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              image: DecorationImage(
                                image: AssetImage(images[index]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                12.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.andHowAreYouDoingUpper,
                  'AND HOW ARE YOU DOING? OPTIONAL',
                ).appText(
                  color: secondaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
                12.spaceH,
                Wrap(
                  spacing: 8.w,
                  runSpacing: 10.h,
                  children: List.generate(parentMoods.length, (int index) {
                    final ({String canonical, String labelKey}) mood =
                        parentMoods[index];
                    final bool isSelected =
                        state.selectedParentMood == mood.canonical;
                    return AppChoiceChip(
                      label: AppLocale.tr(
                        context,
                        mood.labelKey,
                        mood.canonical,
                      ),
                      isSelected: isSelected,
                      onTap: () {
                        final String nextMood = isSelected
                            ? ''
                            : mood.canonical;
                        context.read<TodayCubit>().setParentMood(nextMood);
                      },
                    );
                  }),
                ),
                16.spaceH,
                AppButton(
                  isLoading: state.isLoading,
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.saveUpdateBtn,
                    'Save update',
                  ),
                  onTap: () {
                    if (state.selectedChildMoodIndex == -1) {
                      context.read<TodayCubit>().triggerMoodUpdateErrors();
                      showSnackBar(
                        message: AppLocale.tr(
                          context,
                          LocaleKeys.selectHowChildFeelingError,
                          'Please select how your child is feeling',
                        ),
                        type: SnackBarType.ERROR,
                      );
                    } else {
                      context.read<TodayCubit>().saveMoodLog();
                    }
                  },
                  backgroundColor: primaryColor,
                  textColor: Colors.white,
                ),
                24.spaceH,
              ],
            ).appPadding(all: 16.r),
          ),
        );
      },
    );
  }
}
