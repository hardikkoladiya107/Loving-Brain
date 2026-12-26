import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';

/// Standalone yellow Vaccination banner on the Today screen for all parents
/// (works for both Direct parents and Care Pass parents).
class VaccinationBanner extends StatelessWidget {
  const VaccinationBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;
    final TodayCubit cubit = context.read<TodayCubit>();
    final ChildCareEventModel? primaryEvent =
        state.carePartnerSnapshot?.primaryCareEvent;
    final bool hasDueVaccine =
        primaryEvent != null &&
        primaryEvent.shouldShowTodayReminder() &&
        !primaryEvent.isFullyDone;

    final String titleText = hasDueVaccine
        ? AppLocale.tr(
            context,
            LocaleKeys.vaccinationDueSoonTitle,
            'Vaccination due soon',
          )
        : AppLocale.tr(context, LocaleKeys.vaccinationTitle, 'Vaccination');

    final String localizedStageLabel = primaryEvent == null
        ? ''
        : AppLocale.localizeCareStageLabel(
            primaryEvent.resolvedStageId,
            primaryEvent.displayLabel,
          );
    final String subtitleText = hasDueVaccine
        ? (localizedStageLabel.trim().isNotEmpty
              ? '$localizedStageLabel · ${AppLocale.tr(context, LocaleKeys.vaccinationUpcomingDoseSubtitle, 'Review upcoming vaccines & mark doses')}'
              : AppLocale.tr(
                  context,
                  LocaleKeys.vaccinationUpcomingDoseSubtitle,
                  'Review upcoming vaccines & mark doses',
                ))
        : AppLocale.tr(
            context,
            LocaleKeys.vaccinationViewScheduleSubtitle,
            'View your child’s vaccine schedule',
          );

    return GestureDetector(
      onTap: () async {
        await context.push(RoutePaths.vaccination);
        if (context.mounted) {
          cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
        }
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7DC),
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: hasDueVaccine
                ? const Color(0xFFE7BD4B)
                : const Color(0xFFF6E3A6),
            width: hasDueVaccine ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBB3),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Icon(
                Icons.vaccines_rounded,
                color: const Color(0xFFA85F00),
                size: 22.sp,
              ),
            ),
            12.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  titleText.appText(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  3.spaceH,
                  subtitleText.appText(
                    fontSize: 12.5,
                    color: const Color(0xFF6B5325),
                    textAlign: TextAlign.start,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    height: 1.3,
                  ),
                ],
              ),
            ),
            8.spaceW,
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 108.w),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.vaccinationViewScheduleAction,
                          'View schedule',
                        ).appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFA85F00),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          height: 1.2,
                        ),
                  ),
                  2.spaceW,
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18.sp,
                    color: const Color(0xFFA85F00),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
