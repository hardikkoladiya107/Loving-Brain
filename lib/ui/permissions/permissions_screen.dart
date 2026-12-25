import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';

import 'bloc/permissions_cubit.dart';
import 'bloc/permissions_state.dart';

/// Screen 58: Caregiver Permissions.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class PermissionsScreen extends StatefulWidget {
  final String? caregiverName;
  final String? caregiverRole;
  final String? caregiverId;
  final String? caregiverEmail;

  const PermissionsScreen({
    super.key,
    this.caregiverName,
    this.caregiverRole,
    this.caregiverId,
    this.caregiverEmail,
  });

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PermissionsCubit>().init(
        caregiverName: widget.caregiverName,
        role: widget.caregiverRole,
        caregiverId: widget.caregiverId,
        caregiverEmail: widget.caregiverEmail,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PermissionsCubit, PermissionsState>(
      listener: (BuildContext context, PermissionsState state) {
        state.saveStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic data) {
            EasyLoading.dismiss();
            if (data == 'permissions_saved') {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.permissionsSavedSuccessfully,
                  'Permissions saved successfully',
                ),
                type: SnackBarType.SUCCESS,
              );
              AppBackButton.popOrHome(context);
            } else if (data == 'access_revoked') {
              showSnackBar(
                message: AppLocale.tr(
                  context,
                  LocaleKeys.accessRemovedForCaregiver,
                  'Access removed for ${state.caregiverName}',
                  namedArgs: <String, String>{
                    'caregiverName': state.caregiverName,
                  },
                ),
                type: SnackBarType.SUCCESS,
              );
              AppBackButton.popOrHome(context);
            }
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
      builder: (BuildContext context, PermissionsState state) {
        final PermissionsCubit cubit = context.read<PermissionsCubit>();

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          bottomNavigationBar: _buildBottomActions(context, state, cubit),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.w,
                top: -150.h,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              // Bottom Right Glow
              Positioned(
                right: -150.w,
                bottom: 0,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: InkWell(
                        onTap: () => AppBackButton.popOrHome(context),
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            color: darkBlue,
                            size: 24.sp,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.whatCaregiverCanSee,
                            'What ${state.caregiverName} can see',
                            namedArgs: <String, String>{
                              'caregiverName': state.caregiverName,
                            },
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.changeAnyOfThisAnytime,
                            'Change any of this at any time.',
                          ).appText(
                            fontSize: 14,
                            color: greyColor,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.permSleepUpdates,
                              'Sleep updates',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.napsBedtimesNightWakingSub,
                              'Naps, bedtimes and night waking',
                            ),
                            value: state.sleepEnabled,
                            onChanged: (_) => cubit.toggleSleep(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.permFeedingUpdates,
                              'Feeding updates',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.breastfeedBottleSolidMealsSub,
                              'Breastfeed, bottle and solid meals',
                            ),
                            value: state.feedingEnabled,
                            onChanged: (_) => cubit.toggleFeeding(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.permBehaviourUpdates,
                              'Behaviour updates',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.difficultMomentsCalmingPatternsSub,
                              'Difficult moments and calming patterns',
                            ),
                            value: state.behaviourEnabled,
                            onChanged: (_) => cubit.toggleBehaviour(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.healthNotesTitle,
                              'Health notes',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.illnessTeethingMedicationSub,
                              'Illness, teething and medication',
                            ),
                            value: state.healthNotesEnabled,
                            onChanged: (_) => cubit.toggleHealthNotes(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.permVaccinationRecords,
                              'Vaccination records',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.scheduleStatusEnteredDosesSub,
                              'Schedule status and entered doses',
                            ),
                            value: state.vaccinationEnabled,
                            onChanged: (_) => cubit.toggleVaccination(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.permUpcomingVisitReminders,
                              'Upcoming visit reminders',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.opdFollowUpsSharedPlansSub,
                              'OPD follow-ups and shared plans',
                            ),
                            value: state.plansEnabled,
                            onChanged: (_) => cubit.togglePlans(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.childEssentialsTitle,
                              'Child essentials',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.allergiesContactsDetails,
                              'Allergies, contacts and key details',
                            ),
                            value: state.childEssentialsEnabled,
                            onChanged: (_) => cubit.toggleChildEssentials(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.permFamilyNotes,
                              'Family notes',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.sharedCaregiverHandoverNotesSub,
                              'Shared caregiver handover notes',
                            ),
                            value: state.familyNotesEnabled,
                            onChanged: (_) => cubit.toggleFamilyNotes(),
                          ),
                          12.spaceH,
                          _buildToggleCard(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.mentorshipSummariesTitle,
                              'Mentorship summaries',
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.notesFromSessionsWithGuideSub,
                              'Notes from sessions with a guide',
                            ),
                            value: state.mentorshipEnabled,
                            onChanged: (_) => cubit.toggleMentorship(),
                          ),
                          16.spaceH,
                          Container(
                            padding: EdgeInsets.all(16.r),
                            decoration: BoxDecoration(
                              color: softPeachOrange,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  color: primaryColor,
                                  size: 20.sp,
                                ),
                                12.spaceW,
                                Expanded(
                                  child:
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys
                                            .parentReflectionsNeverSharedNote,
                                        'Parent reflections and private notes are never shared with co-parents or caregivers under any circumstances.',
                                      ).appText(
                                        fontSize: 13,
                                        color: greyColor9,
                                        textAlign: TextAlign.start,
                                        height: 1.4,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          24.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildToggleCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title.appText(
                  fontSize: 16,
                  color: greyColor9,
                  fontWeight: FontWeight.w500,
                  textAlign: TextAlign.start,
                ),
                4.spaceH,
                subtitle.appText(
                  fontSize: 14,
                  color: greyColor,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
          16.spaceW,
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFF673AB7), // Purple
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFE6DDD5),
            trackOutlineColor: const WidgetStatePropertyAll<Color>(
              Color(0xFFE6DDD5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    PermissionsState state,
    PermissionsCubit cubit,
  ) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.only(
          top: 12.h,
          bottom: 16.h,
          left: 20.w,
          right: 20.w,
        ),
        decoration: const BoxDecoration(color: Color(0xFFFEF8F4)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              title: state.isSaving
                  ? AppLocale.tr(context, LocaleKeys.savingLoading, 'Saving...')
                  : AppLocale.tr(
                      context,
                      LocaleKeys.savePermissionsBtn,
                      'Save permissions',
                    ),
              onTap: state.isSaving
                  ? () {}
                  : () {
                      cubit.savePermissions();
                    },
            ),
            16.spaceH,
            BaseButton(
              onTap: state.isSaving
                  ? () {}
                  : () {
                      _showRemoveAccessDialog(
                        context,
                        cubit,
                        state.caregiverName,
                      );
                    },
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.removeCaregiversAccess,
                    "Remove ${state.caregiverName}'s access",
                    namedArgs: <String, String>{
                      'caregiverName': state.caregiverName,
                    },
                  ).appText(
                    fontSize: 16,
                    color: greyColor,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRemoveAccessDialog(
    BuildContext context,
    PermissionsCubit cubit,
    String caregiverName,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_remove_outlined,
                    color: const Color(0xFFD84315),
                    size: 26.sp,
                  ),
                ),
                16.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.removeAccessTitle,
                  'Remove access?',
                ).appText(fontSize: 20, color: greyColor9, fraunces: true),
                8.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.removeAccessConfirmDesc,
                  'Are you sure you want to remove access for $caregiverName? They will no longer see your family logs.',
                  namedArgs: <String, String>{'caregiverName': caregiverName},
                ).appText(
                  fontSize: 14,
                  color: greyColor,
                  textAlign: TextAlign.center,
                  height: 1.4,
                ),
                20.spaceH,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        height: 44.h,
                        padding: EdgeInsets.zero,
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.cancel,
                          'Cancel',
                        ),
                        backgroundColor: const Color(0xFFF8F5F2),
                        borderColor: const Color(0xFFE9E2DC),
                        textColor: greyColor9,
                        onTap: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    12.spaceW,
                    Expanded(
                      child: AppButton(
                        height: 44.h,
                        padding: EdgeInsets.zero,
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.removeAction,
                          'Remove',
                        ),
                        backgroundColor: const Color(0xFFD84315),
                        borderColor: const Color(0xFFD84315),
                        textColor: Colors.white,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          cubit.revokeAccess();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
