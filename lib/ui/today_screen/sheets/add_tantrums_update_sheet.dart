import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_choice_chip.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/router/route_paths.dart';
import '../bloc/today_cubit.dart';
import '../bloc/today_state.dart';
import 'instant_result_sheet.dart';

void showAddTantrumsUpdateSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext context) => const AddTantrumsUpdateSheet(),
  );
}

class AddTantrumsUpdateSheet extends StatelessWidget {
  const AddTantrumsUpdateSheet({super.key});

  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && context.mounted) {
      final DateTime now = DateTime.now();
      final DateTime dt = DateTime(
        now.year,
        now.month,
        now.day,
        picked.hour,
        picked.minute,
      );
      if (dt.isAfter(now)) {
        showSnackBar(
          message: AppLocale.tr(
            context,
            LocaleKeys.chooseTimeNotFutureError,
            "Please choose a time that isn't in the future.",
          ),
          type: SnackBarType.ERROR,
        );
        return;
      }
      final String formatted = DateFormat('hh:mm a').format(dt);
      context.read<TodayCubit>().setTantrumTime(formatted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<({String canonical, String labelKey})> triggers =
        const <({String canonical, String labelKey})>[
          (canonical: 'Hunger', labelKey: LocaleKeys.triggerHunger),
          (canonical: 'Tiredness', labelKey: LocaleKeys.triggerTiredness),
          (canonical: 'Transition', labelKey: LocaleKeys.triggerTransition),
          (canonical: 'Unknown', labelKey: LocaleKeys.triggerUnknown),
        ];

    return BlocConsumer<TodayCubit, TodayState>(
      listener: (BuildContext context, TodayState state) {
        state.saveStatus.whenOrNull(
          data: (dynamic data) {
            final NavigatorState navigator = Navigator.of(context);
            final BuildContext rootContext = navigator.context;
            final GoRouter router = GoRouter.of(context);
            navigator.pop();
            if (data == 'offline_queued') {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.savedOfflineWillSync,
                  'Saved offline. Will sync when reconnected.',
                ),
                type: SnackBarType.SUCCESS,
              );
            } else if (state.didForecastChangeSignificantly &&
                rootContext.mounted) {
              showInstantResultSheet(
                rootContext,
                title: state.instantResultTitle.isNotEmpty
                    ? state.instantResultTitle
                    : AppLocale.tr(
                        rootContext,
                        LocaleKeys.harderWindowLikelyHeadline,
                        'A harder window may be more likely',
                      ),
                reason: state.forecastChangeReason.isNotEmpty
                    ? state.forecastChangeReason
                    : AppLocale.tr(
                        rootContext,
                        LocaleKeys.recentPatternsUpdatedWindow,
                        'Recent patterns updated the challenging window.',
                      ),
                action: state.instantResultAction.isNotEmpty
                    ? state.instantResultAction
                    : AppLocale.tr(
                        rootContext,
                        LocaleKeys.exploreCalmPlanButton,
                        'Explore Calm Plan',
                      ),
                actionSubtitle: state.instantResultActionSubtitle.isNotEmpty
                    ? state.instantResultActionSubtitle
                    : AppLocale.tr(
                        rootContext,
                        LocaleKeys.strategiesChallengingWindow,
                        'Strategies for the upcoming challenging window.',
                      ),
                onActionTap: () {
                  router.push(RoutePaths.calmPlan);
                },
              );
            } else {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.tantrumSavedQuietly,
                  'Logged. No judgment — just one more piece of the picture.',
                ),
                type: SnackBarType.SUCCESS,
              );
            }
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
        final bool isWhatHappenedError =
            state.showTantrumUpdateErrors &&
            state.tantrumWhatHappened.trim().isEmpty;
        final bool isTimeError =
            state.showTantrumUpdateErrors && state.tantrumTime == null;
        return DraggableScrollableSheet(
          initialChildSize: 0.94,
          minChildSize: 0.4,
          maxChildSize: 0.96,
          expand: false,
          builder: (BuildContext sheetCtx, ScrollController scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 4.h,
                            width: 48.w,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10.r),
                              color: greyColor7,
                            ),
                          ),
                        ],
                      ),
                      12.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.tantrumUpdateSheetTitle,
                        'Tantrum update',
                      ).appText(
                        fontSize: 28,
                        fraunces: true,
                        textAlign: TextAlign.start,
                      ),
                      24.spaceH,
                      _buildTextInput(
                        context: context,
                        label: AppLocale.tr(
                          context,
                          LocaleKeys.whatHappenedUpper,
                          'WHAT HAPPENED',
                        ),
                        hint: AppLocale.tr(
                          context,
                          LocaleKeys.refusedLeaveParkHint,
                          'Refused to leave the park',
                        ),
                        isError: isWhatHappenedError,
                        onChanged: (String val) => context
                            .read<TodayCubit>()
                            .setTantrumWhatHappened(val),
                      ),
                      16.spaceH,
                      _buildTimePickerInput(
                        context: context,
                        label: AppLocale.tr(
                          context,
                          LocaleKeys.approximateTimeUpper,
                          'APPROXIMATE TIME',
                        ),
                        time: state.tantrumTime,
                        isError: isTimeError,
                        onTap: () => _pickTime(context),
                      ),
                      24.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.intensityUpper,
                        'INTENSITY',
                      ).appText(
                        color: secondaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 1.2,
                        textAlign: TextAlign.start,
                      ),
                      12.spaceH,
                      SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 4.h,
                          activeTrackColor: secondaryColor,
                          inactiveTrackColor: greyColor11,
                          thumbColor: Colors.white,
                          overlayColor: secondaryColor.withValues(alpha: 0.2),
                        ),
                        child: Slider(
                          value: state.tantrumIntensity,
                          onChanged: (double value) => context
                              .read<TodayCubit>()
                              .setTantrumIntensity(value),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AppLocale.tr(
                            context,
                            LocaleKeys.intensityMild,
                            'Mild',
                          ).appText(color: greyColor, fontSize: 12),
                          AppLocale.tr(
                            context,
                            LocaleKeys.intensityIntense,
                            'Intense',
                          ).appText(color: greyColor, fontSize: 12),
                        ],
                      ),
                      24.spaceH,
                      AppLocale.tr(
                        context,
                        LocaleKeys.possibleTriggerOptionalUpper,
                        'POSSIBLE TRIGGER (OPTIONAL)',
                      ).appText(
                        color: secondaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 1.2,
                        textAlign: TextAlign.start,
                      ),
                      12.spaceH,
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 10.h,
                        children: List.generate(triggers.length, (int index) {
                          final ({String canonical, String labelKey}) trigger =
                              triggers[index];
                          final bool isSelected = state.selectedTantrumTriggers
                              .contains(trigger.canonical);
                          return AppChoiceChip(
                            label: AppLocale.tr(
                              context,
                              trigger.labelKey,
                              trigger.canonical,
                            ),
                            isSelected: isSelected,
                            onTap: () => context
                                .read<TodayCubit>()
                                .toggleTantrumTrigger(trigger.canonical),
                          );
                        }),
                      ),
                      24.spaceH,
                      _buildTextInput(
                        context: context,
                        label: AppLocale.tr(
                          context,
                          LocaleKeys.whatHelpedOptionalUpper,
                          'WHAT HELPED (OPTIONAL)',
                        ),
                        hint: AppLocale.tr(
                          context,
                          LocaleKeys.holdingThemCloseHint,
                          'Holding them close',
                        ),
                        isError: false,
                        icon: Icons.description_outlined,
                        onChanged: (String val) => context
                            .read<TodayCubit>()
                            .setTantrumWhatHelped(val),
                      ),
                      24.spaceH,
                      AppButton(
                        isLoading: state.isLoading,
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.saveUpdateBtn,
                          'Save update',
                        ),
                        onTap: () {
                          if (state.tantrumWhatHappened.trim().isEmpty ||
                              state.tantrumTime == null) {
                            context
                                .read<TodayCubit>()
                                .triggerTantrumUpdateErrors();
                          } else {
                            context.read<TodayCubit>().saveTantrumLog();
                          }
                        },
                        backgroundColor: primaryColor,
                        textColor: Colors.white,
                      ),
                      24.spaceH,
                    ],
                  ).appPadding(all: 16.r),
                ),
              ),
            );
          },
        );
      },
    );
  }

  bool isErrorColor(bool isSelected, bool isError) {
    if (isError && !isSelected) return true;
    return false;
  }

  Widget _buildTextInput({
    required BuildContext context,
    required String label,
    required String hint,
    required bool isError,
    String? errorText,
    required void Function(String) onChanged,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: isError ? Colors.red : greyColor12),
          ),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: label.appText(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isError ? Colors.red : greyColor,
                      letterSpacing: 1.2,
                      textAlign: TextAlign.start,
                    ),
                  ),
                  if (isError)
                    Icon(Icons.error, color: Colors.red, size: 16.sp),
                ],
              ),
              4.spaceH,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: onChanged,
                      style: getTextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                        color: greyColor9,
                      ),
                      decoration: InputDecoration(
                        hintText: hint,
                        hintStyle: getTextStyle(
                          fontSize: 16.sp,
                          color: greyColor4,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (icon != null)
                    Icon(icon, color: primaryColor, size: 20.sp),
                ],
              ),
            ],
          ),
        ),
        if (isError) ...[
          4.spaceH,
          (errorText ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.thisFieldIsRequired,
                    'This field is required',
                  ))
              .appText(
                fontSize: 12,
                color: Colors.red,
                fontWeight: FontWeight.w500,
                textAlign: TextAlign.start,
              ),
        ],
      ],
    );
  }

  Widget _buildTimePickerInput({
    required BuildContext context,
    required String label,
    required String? time,
    required bool isError,
    String? errorText,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: isError ? Colors.red : greyColor12),
            ),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: label.appText(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isError ? Colors.red : greyColor,
                        letterSpacing: 1.2,
                        textAlign: TextAlign.start,
                      ),
                    ),
                    if (isError)
                      Icon(Icons.error, color: Colors.red, size: 16.sp),
                  ],
                ),
                4.spaceH,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child:
                          (time ??
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.selectApproximateTime,
                                    'Select approximate time',
                                  ))
                              .appText(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: time == null ? greyColor4 : greyColor9,
                                textAlign: TextAlign.start,
                              ),
                    ),
                    8.spaceW,
                    Icon(
                      Icons.access_time_filled,
                      color: primaryColor,
                      size: 20.sp,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (isError) ...[
          4.spaceH,
          (errorText ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.pleaseSelectApproximateTimeError,
                    'Please select an approximate time',
                  ))
              .appText(
                fontSize: 12,
                color: Colors.red,
                fontWeight: FontWeight.w500,
                textAlign: TextAlign.start,
              ),
        ],
      ],
    );
  }
}
