import 'package:cached_network_image/cached_network_image.dart';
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
import 'package:loving_brain/ui/widget/app_button.dart';

/// Clinic Card on the Today screen.
///
/// Strict Phase A rules:
/// - Shows ONLY if the selected child has an active/expiring Clinic Care Pass.
/// - Contains ONLY Clinic info + `Book OPD` + `Pre-OPD Summary`.
/// - Never displays clinic upgrade banners, Personal Pass upsells, or vaccination info.
class CarePartnerCard extends StatelessWidget {
  const CarePartnerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;
    final TodayCubit cubit = context.read<TodayCubit>();
    final CarePartnerSnapshot? snap = state.carePartnerSnapshot;
    if (snap == null || !snap.isLinkedToClinic || snap.clinicPartner == null) {
      return const SizedBox.shrink();
    }

    final ClinicPartnerModel clinic = snap.clinicPartner!;
    final CarePassModel pass = snap.carePass;
    final CarePassStatus passStatus = pass.effectiveStatus();

    // Only show clinic card with Book OPD + Pre-OPD Summary when pass is active.
    final bool isPassActive =
        passStatus == CarePassStatus.active ||
        passStatus == CarePassStatus.expiringSoon;
    if (!isPassActive) {
      return const SizedBox.shrink();
    }

    final bool isExpiringSoon = passStatus == CarePassStatus.expiringSoon;
    final Color statusColor = isExpiringSoon
        ? const Color(0xFFB45309)
        : greenColor;
    final Color statusBg = isExpiringSoon
        ? const Color(0xFFFFF3E0)
        : const Color(0xFFEAF7EF);
    final String statusText = isExpiringSoon
        ? AppLocale.tr(
            context,
            LocaleKeys.passExpiringSoon,
            'Pass Expiring Soon',
          )
        : AppLocale.tr(
            context,
            LocaleKeys.carePassActiveLabel,
            'Care Pass active',
          );
    final String untilText = pass.expiresAt != null
        ? AppLocale.tr(
            context,
            LocaleKeys.carePassUntilLabel,
            'Until {date}',
            namedArgs: <String, String>{
              'date': AppLocale.formatDate(
                pass.expiresAt!,
                'd MMM yyyy',
                context: context,
              ),
            },
          )
        : '';

    return GestureDetector(
      onTap: () async {
        await context.push(RoutePaths.clinicCarePass);
        if (context.mounted) {
          cubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
        }
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: const Color(0xFFEFE7DF)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _ClinicAvatar(clinic: clinic),
                12.spaceW,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      clinic.name.appText(
                        fontSize: 17,
                        fraunces: true,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (clinic.location.isNotEmpty ||
                          clinic.doctorName.isNotEmpty) ...<Widget>[
                        3.spaceH,
                        <String>[
                              if (clinic.location.isNotEmpty) clinic.location,
                              if (clinic.location.isEmpty &&
                                  clinic.doctorName.isNotEmpty)
                                clinic.doctorName,
                            ]
                            .join(' · ')
                            .appText(
                              fontSize: 12.5,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                      ],
                    ],
                  ),
                ),
                8.spaceW,
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20.sp,
                  color: greyColor6,
                ),
              ],
            ),
            12.spaceH,
            Wrap(
              spacing: 8.w,
              runSpacing: 4.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.verified_rounded,
                        color: statusColor,
                        size: 14.sp,
                      ),
                      5.spaceW,
                      Flexible(
                        child: statusText.appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                          textAlign: TextAlign.start,
                        ),
                      ),
                    ],
                  ),
                ),
                if (untilText.isNotEmpty)
                  untilText.appText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: greyColor6,
                  ),
              ],
            ),
            14.spaceH,
            Row(
              children: <Widget>[
                Expanded(
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 44.h,
                    backgroundColor: const Color(0xFFFFF2EC),
                    borderColor: primaryColor.withValues(alpha: 0.35),
                    widget: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 15.sp,
                              color: primaryColor,
                            ),
                            6.spaceW,
                            AppLocale.tr(
                              context,
                              LocaleKeys.bookOpd,
                              'Book OPD',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                    onTap: cubit.openClinicBookingFromToday,
                  ),
                ),
                10.spaceW,
                Expanded(
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 44.h,
                    backgroundColor: const Color(0xFFF3F2FF),
                    borderColor: secondaryColor.withValues(alpha: 0.35),
                    widget: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.assignment_outlined,
                              size: 16.sp,
                              color: secondaryColor,
                            ),
                            6.spaceW,
                            AppLocale.tr(
                              context,
                              LocaleKeys.preOpdSummary,
                              'Pre-OPD Summary',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: secondaryColor,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                    onTap: () async {
                      await context.push(RoutePaths.preOpdBrief);
                      if (context.mounted) {
                        cubit.refreshCarePartnerSnapshot(
                          syncCareSchedule: false,
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClinicAvatar extends StatelessWidget {
  const _ClinicAvatar({required this.clinic});

  final ClinicPartnerModel clinic;

  @override
  Widget build(BuildContext context) {
    final String imgUrl = clinic.photoUrl.trim().isNotEmpty
        ? clinic.photoUrl.trim()
        : clinic.badgeUrl.trim();
    if (imgUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14.r),
        child: CachedNetworkImage(
          imageUrl: imgUrl,
          width: 44.w,
          height: 44.w,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => _fallbackAvatar(),
        ),
      );
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    return Container(
      width: 44.w,
      height: 44.w,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DC),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Icon(
        Icons.local_hospital_rounded,
        color: const Color(0xFFD98200),
        size: 22.sp,
      ),
    );
  }
}
