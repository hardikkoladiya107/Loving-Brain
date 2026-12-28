import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_cubit.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_state.dart';
import 'package:loving_brain/ui/widget/sleep_header.dart';

class ForecastHeader extends StatelessWidget {
  const ForecastHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final SleepForecastState state = context.watch<SleepForecastCubit>().state;
    final String? savedChildName = preferences
        .getChildModel()
        ?.childName
        ?.trim();
    final String childDisplay =
        (savedChildName != null && savedChildName.isNotEmpty)
        ? savedChildName
        : state.childName;
    final bool hasForecast = state.hasRealLogs;

    return SleepHeader(
      showBackButton: true,
      childName: childDisplay,
      onChildSwitched: () => context.read<SleepForecastCubit>().init(),
      titleWidget: AppLocale.tr(context, LocaleKeys.sleepTitle, 'Sleep')
          .appText(
            fontSize: 28,
            color: Colors.white,
            fraunces: true,
            textAlign: TextAlign.start,
          ),
      chipText: AppLocale.tr(
        context,
        LocaleKeys.sleepForecastChip,
        'Sleep Forecast',
      ),
      chipIcon: Icons.nightlight_round,
      timeText: hasForecast
          ? '${state.windowStart} – ${state.windowEnd}'
          : AppLocale.tr(
              context,
              LocaleKeys.sleepForecastLearnTitle,
              'Let’s learn your child’s sleep',
            ),
      estimateText: hasForecast
          ? AppLocale.tr(
              context,
              LocaleKeys.likelyBedtimeEstimateMayChange,
              'Likely bedtime · Estimate may change.',
            )
          : AppLocale.tr(
              context,
              LocaleKeys.addSleepUpdateForForecast,
              'Add a sleep update to see a likely bedtime window.',
            ),
      cloudImagePath: Assets.v2.images.imgNoriSleepForecaste.path,
    );
  }
}
