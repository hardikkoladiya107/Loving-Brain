import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/locale_refresh.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/invite_method_chooser_sheet.dart';
import 'package:loving_brain/ui/parent_profile_v2/bloc/parent_profile_v2_cubit.dart';
import 'package:loving_brain/ui/parent_profile_v2/bloc/parent_profile_v2_state.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/editable_field_card.dart';
import 'package:loving_brain/ui/widget/info_box.dart';
import 'package:loving_brain/ui/widget/location_picker_sheet.dart';
import 'package:loving_brain/ui/widget/setting_tile.dart';
import 'package:loving_brain/ui/parent_profile_v2/sheets/pilot_feedback_sheet.dart';

class ParentProfileScreen extends StatefulWidget {
  const ParentProfileScreen({super.key});

  @override
  State<ParentProfileScreen> createState() => _ParentProfileScreenState();
}

class _ParentProfileScreenState extends State<ParentProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ParentProfileV2Cubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        PilotFeatureFlags.instance.changes,
        MembershipRepo.instance.changes,
      ]),
      builder: (BuildContext context, Widget? _) {
        return BlocConsumer<ParentProfileV2Cubit, ParentProfileV2State>(
          listener: (context, state) {
            state.saveStatus.whenOrNull(
              loading: () => EasyLoading.show(
                status: AppLocale.tr(
                  context,
                  LocaleKeys.savingLoading,
                  'Saving...',
                ),
              ),
              data: (dynamic message) async {
                EasyLoading.dismiss();
                if (state.language.isNotEmpty) {
                  await AppLocale.apply(
                    context,
                    AppLocale.optionFor(state.language).code,
                  );
                  if (context.mounted) {
                    LocaleRefresh.refreshAll(context);
                  }
                }
                if (!context.mounted) {
                  return;
                }
                showSnackBar(
                  message:
                      message?.toString() ??
                      AppLocale.tr(
                        context,
                        LocaleKeys.profileSavedSuccessfully,
                        'Profile saved successfully',
                      ),
                  type: SnackBarType.SUCCESS,
                );
              },
              error: (Exception exception) {
                EasyLoading.dismiss();
                if (!context.mounted) {
                  return;
                }
                final String errorMsg = exception.toString().replaceAll(
                  'Exception: ',
                  '',
                );
                showSnackBar(message: errorMsg, type: SnackBarType.ERROR);
                if (errorMsg.toLowerCase().contains('sign out and sign in') ||
                    errorMsg.toLowerCase().contains('sign in again') ||
                    errorMsg.toLowerCase().contains('security') ||
                    errorMsg.toLowerCase().contains('requires-recent-login')) {
                  _showReauthPromptDialog(context, errorMsg);
                }
              },
            );

            state.logoutStatus.whenOrNull(
              loading: () => EasyLoading.show(),
              data: (_) {
                EasyLoading.dismiss();
                if (!context.mounted) return;
                context.go(RoutePaths.welcome);
              },
              error: (Exception exception) {
                EasyLoading.dismiss();
                if (!context.mounted) return;
                context.go(RoutePaths.welcome);
              },
            );

            state.deleteAccountStatus.whenOrNull(
              loading: () => EasyLoading.show(),
              data: (_) {
                EasyLoading.dismiss();
                if (!context.mounted) return;
                context.go(RoutePaths.welcome);
              },
              error: (Exception exception) {
                EasyLoading.dismiss();
                if (!context.mounted) return;
                final String errorMsg = exception.toString().replaceAll(
                  'Exception: ',
                  '',
                );
                showSnackBar(message: errorMsg, type: SnackBarType.ERROR);
                if (exception is ReauthRequiredException ||
                    errorMsg.toLowerCase().contains('sign out and sign in') ||
                    errorMsg.toLowerCase().contains('sign in again') ||
                    errorMsg.toLowerCase().contains('security') ||
                    errorMsg.toLowerCase().contains('requires-recent-login')) {
                  _showReauthPromptDialog(context, errorMsg);
                }
              },
            );
          },
          builder: (BuildContext context, ParentProfileV2State state) {
            final ParentProfileV2Cubit cubit = context
                .read<ParentProfileV2Cubit>();
            final PilotFeatureFlags pilotFlags = PilotFeatureFlags.instance;
            final MembershipStateData membershipData = MembershipRepo.instance
                .loadState();
            final bool showAnyMembershipEntry =
                pilotFlags.showSubscriptionUi ||
                pilotFlags.enablePaidSubscriptions;
            final bool showManageMembershipTile =
                pilotFlags.enablePaidSubscriptions &&
                membershipData.isPlusActive;
            final bool showUnlockPlusBanner =
                showAnyMembershipEntry && !showManageMembershipTile;
            return Scaffold(
              backgroundColor: const Color(0xFFFEF8F4),
              body: Stack(
                children: [
                  Positioned(
                    left: -150.w,
                    top: -150.h,
                    child: Container(
                      width: 400.w,
                      height: 400.w,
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
                  Positioned(
                    right: -150.w,
                    bottom: 0,
                    child: Container(
                      width: 400.w,
                      height: 400.w,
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
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20.w,
                            vertical: 8.h,
                          ),
                          child: Row(
                            children: [
                              const AppBackButton(),
                              Expanded(
                                child: Center(
                                  child:
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.yourProfileTitle,
                                        "Your profile",
                                      ).appText(
                                        fontSize: 24,
                                        color: greyColor9,
                                        fraunces: true,
                                      ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                position: PopupMenuPosition.under,
                                offset: Offset(0, 8.h),
                                color: Colors.white,
                                surfaceTintColor: Colors.transparent,
                                elevation: 12,
                                shadowColor: Colors.black.withValues(
                                  alpha: 0.12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20.r),
                                  side: const BorderSide(
                                    color: Color(0xFFF3ECE7),
                                    width: 1,
                                  ),
                                ),
                                onSelected: (value) {
                                  if (value == 'logout') {
                                    _showLogoutDialog(context);
                                  } else if (value == 'delete') {
                                    _showDeleteAccountDialog(context);
                                  }
                                },
                                itemBuilder: (BuildContext context) =>
                                    <PopupMenuEntry<String>>[
                                      PopupMenuItem<String>(
                                        value: 'logout',
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16.w,
                                          vertical: 6.h,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 36.w,
                                              height: 36.w,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFF0E5),
                                                borderRadius:
                                                    BorderRadius.circular(12.r),
                                              ),
                                              child: Icon(
                                                Icons.logout_rounded,
                                                color: primaryColor,
                                                size: 18.sp,
                                              ),
                                            ),
                                            12.spaceW,
                                            Flexible(
                                              child:
                                                  AppLocale.tr(
                                                    context,
                                                    LocaleKeys.logOutAction,
                                                    "Log out",
                                                  ).appText(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: greyColor9,
                                                    textAlign: TextAlign.start,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuDivider(height: 1),
                                      PopupMenuItem<String>(
                                        value: 'delete',
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16.w,
                                          vertical: 6.h,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 36.w,
                                              height: 36.w,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFEBEE),
                                                borderRadius:
                                                    BorderRadius.circular(12.r),
                                              ),
                                              child: Icon(
                                                Icons.delete_outline_rounded,
                                                color: const Color(0xFFD84315),
                                                size: 18.sp,
                                              ),
                                            ),
                                            12.spaceW,
                                            Flexible(
                                              child:
                                                  AppLocale.tr(
                                                    context,
                                                    LocaleKeys
                                                        .deleteAccountTitle,
                                                    "Delete account",
                                                  ).appText(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: const Color(
                                                      0xFFD84315,
                                                    ),
                                                    textAlign: TextAlign.start,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.more_vert_rounded,
                                    color: darkBlue,
                                    size: 24.sp,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            children: [
                              24.spaceH,
                              Center(
                                child: Container(
                                  width: 80.w,
                                  height: 80.w,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFDC21A),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.face,
                                    size: 48.sp,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              32.spaceH,
                              EditableFieldCard(
                                label: AppLocale.tr(
                                  context,
                                  LocaleKeys.yourNameUpper,
                                  "YOUR NAME",
                                ),
                                value: state.name,
                                errorText: state.nameError,
                                maxLength: 50,
                                onChanged: (v) => cubit.updateField(name: v),
                                onEdit: () {},
                              ),
                              12.spaceH,
                              EditableFieldCard(
                                label: AppLocale.tr(
                                  context,
                                  LocaleKeys.yourEmailUpper,
                                  "YOUR EMAIL",
                                ),
                                value: state.user?.email ?? "",
                                readOnly: true,
                              ),
                              12.spaceH,
                              EditableFieldCard(
                                label: AppLocale.tr(
                                  context,
                                  LocaleKeys.preferredLanguageUpper,
                                  "PREFERRED LANGUAGE",
                                ),
                                value: state.language.isNotEmpty
                                    ? AppLocale.optionFor(
                                        state.language,
                                      ).nativeLabel
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys.selectLanguageHint,
                                        "Select language",
                                      ),
                                readOnly: true,
                                onTap: () => _showLanguagePickerSheet(
                                  context,
                                  state.language,
                                ),
                                onEdit: () => _showLanguagePickerSheet(
                                  context,
                                  state.language,
                                ),
                              ),
                              12.spaceH,
                              EditableFieldCard(
                                label: AppLocale.tr(
                                  context,
                                  LocaleKeys.locationTimezoneUpper,
                                  "LOCATION / TIME ZONE",
                                ),
                                value: state.location,
                                hintText: AppLocale.tr(
                                  context,
                                  LocaleKeys.selectLocationTimezoneHint,
                                  "Select location & time zone",
                                ),
                                readOnly: true,
                                onTap: () => showLocationPickerSheet(
                                  context,
                                  initialLocation: state.location,
                                  initialLocationData: cubit.locationData,
                                  onLocationSelected: cubit.updateLocationData,
                                ),
                                onEdit: () => showLocationPickerSheet(
                                  context,
                                  initialLocation: state.location,
                                  initialLocationData: cubit.locationData,
                                  onLocationSelected: cubit.updateLocationData,
                                ),
                              ),
                              24.spaceH,
                              InfoBox.orange(
                                iconData: null,
                                body: AppLocale.tr(
                                  context,
                                  LocaleKeys.timezoneUsageInfo,
                                  "Your time zone is used to work out sleep windows, so it's worth updating if you travel for a while.",
                                ),
                              ),
                              32.spaceH,
                              if (showUnlockPlusBanner) ...<Widget>[
                                _buildUnlockPlusBanner(context),
                                16.spaceH,
                              ],
                              AppLocale.tr(
                                context,
                                LocaleKeys.settingsAndFamilyUpper,
                                "SETTINGS & FAMILY",
                              ).appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: greyColor,
                                letterSpacing: 1.2,
                                textAlign: TextAlign.start,
                              ),
                              12.spaceH,
                              if (showManageMembershipTile) ...<Widget>[
                                SettingTile(
                                  icon: const Icon(
                                    Icons.workspace_premium_outlined,
                                    color: secondaryColor,
                                  ),
                                  iconBackgroundColor: const Color(0xFFF3F2FF),
                                  title: AppLocale.tr(
                                    context,
                                    LocaleKeys.yourMembershipTitle,
                                    'Your membership',
                                  ),
                                  subtitle: AppLocale.tr(
                                    context,
                                    LocaleKeys.managePlusProgramsSubtitle,
                                    "Manage LovingBrain Plus & programs",
                                  ),
                                  onTap: () async {
                                    await context.push(RoutePaths.membership);
                                    if (mounted) {
                                      setState(() {});
                                    }
                                  },
                                ),
                                12.spaceH,
                              ],
                              SettingTile(
                                icon: const Icon(
                                  Icons.child_care_rounded,
                                  color: secondaryColor,
                                ),
                                iconBackgroundColor: const Color(0xFFF3F2FF),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.manageChildrenTitle,
                                  'Manage children',
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.manageChildrenSubtitle,
                                  'Switch active child or add another child',
                                ),
                                onTap: () async {
                                  await showChildSwitcherSheet(
                                    context,
                                    onChildUpdated: () {
                                      if (!mounted) return;
                                      context
                                          .read<ParentProfileV2Cubit>()
                                          .init();
                                      try {
                                        context.read<TodayCubit>().init();
                                      } catch (_) {}
                                    },
                                  );
                                },
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.person_add_alt_1_outlined,
                                  color: secondaryColor,
                                ),
                                iconBackgroundColor: const Color(0xFFF3F2FF),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.invitePartnerTitle,
                                  "Invite Partner",
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.invitePartnerSubtitle,
                                  "Share your 6-character code or join theirs",
                                ),
                                onTap: () {
                                  openInviteCaregiverFlow(context);
                                },
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.medical_services_outlined,
                                  color: primaryColor,
                                ),
                                iconBackgroundColor: const Color(0xFFFFF0E5),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.carePassPartnerClinicTitle,
                                  "Care Pass & Partner Clinic",
                                ),
                                subtitle:
                                    (state.user?.clinicPartnerId != null &&
                                        state.user!.clinicPartnerId!.isNotEmpty)
                                    ? AppLocale.tr(
                                        context,
                                        LocaleKeys
                                            .manageCarePassTimelineSubtitle,
                                        "Manage clinic Care Pass & timeline",
                                      )
                                    : (PilotFeatureFlags
                                              .instance
                                              .enablePaidSubscriptions
                                          ? AppLocale.tr(
                                              context,
                                              LocaleKeys
                                                  .enterClinicCodeOrPersonalPassSubtitle,
                                              "Enter clinic partner code or get Personal Pass",
                                            )
                                          : AppLocale.tr(
                                              context,
                                              LocaleKeys
                                                  .enterClinicPartnerCodeShort,
                                              "Enter clinic partner code",
                                            )),
                                onTap: () async {
                                  await context.push(RoutePaths.carePassEntry);
                                  if (context.mounted) {
                                    cubit.init();
                                  }
                                },
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.group_outlined,
                                  color: secondaryColor,
                                ),
                                iconBackgroundColor: const Color(0xFFF1EEFF),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.familyAndCaregiversTitle,
                                  "Family & Caregivers",
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.familyAndCaregiversSubtitle,
                                  "Manage co-parents, permissions and invites",
                                ),
                                onTap: () {
                                  context.push(RoutePaths.familyMenu);
                                },
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.notifications_outlined,
                                  color: Color(0xFFF59E0B),
                                ),
                                iconBackgroundColor: const Color(0xFFFFF3E0),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.notificationsTitle,
                                  "Notifications",
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.notificationsSubtitle,
                                  "Quiet hours and predictive alert preferences",
                                ),
                                onTap: () {
                                  context.push(RoutePaths.notifications);
                                },
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.lock_outline_rounded,
                                  color: Color(0xFF10B981),
                                ),
                                iconBackgroundColor: const Color(0xFFE8F5E9),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.privacyAndDataTitle,
                                  "Privacy & Data",
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.privacyAndDataSubtitle,
                                  "Offline sync, export and data controls",
                                ),
                                onTap: () {
                                  context.push(RoutePaths.privacyData);
                                },
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.star_outline_rounded,
                                  color: primaryColor,
                                ),
                                iconBackgroundColor: const Color(0xFFFFF0E5),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.pilotFeedbackTitle,
                                  'Share pilot feedback',
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.rateLovingBrainSubtitle,
                                  "Rate how helpful LovingBrain feels (1-5)",
                                ),
                                onTap: () => showPilotFeedbackSheet(context),
                              ),
                              12.spaceH,
                              SettingTile(
                                icon: const Icon(
                                  Icons.shield_outlined,
                                  color: primaryColor,
                                ),
                                iconBackgroundColor: const Color(0xFFFFEBEE),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.helpAndSafetyTitle,
                                  "Help & Safety",
                                ),
                                subtitle: AppLocale.tr(
                                  context,
                                  LocaleKeys.helpAndSafetySubtitle,
                                  "Medical disclaimers and crisis support",
                                ),
                                onTap: () {
                                  context.push(RoutePaths.helpSafety);
                                },
                              ),
                              if (state.isEdited) 120.spaceH else 40.spaceH,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.isEdited) _buildBottomActions(context),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    final bool isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: isKeyboardOpen ? 10.h : 24.h,
          bottom: isKeyboardOpen
              ? 10.h
              : (20.h + MediaQuery.of(context).padding.bottom),
          left: 20.w,
          right: 20.w,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFEF8F4).withValues(alpha: 0.0),
              const Color(0xFFFEF8F4),
              const Color(0xFFFEF8F4),
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        child: AppButton(
          title: AppLocale.tr(
            context,
            LocaleKeys.saveChangesAction,
            "Save changes",
          ),
          onTap: () {
            FocusScope.of(context).unfocus();
            context.read<ParentProfileV2Cubit>().saveProfile();
          },
        ),
      ),
    );
  }

  void _showLanguagePickerSheet(BuildContext context, String currentLanguage) {
    final List<AppLanguageOption> options = AppLocale.supportedOptions;
    final AppLanguageOption currentOption = AppLocale.optionFor(
      currentLanguage,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (BuildContext sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
          ),
          padding: EdgeInsets.fromLTRB(
            20.w,
            12.h,
            20.w,
            MediaQuery.of(sheetContext).padding.bottom + 16.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: greyColor7,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              16.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.selectPreferredLanguageTitle,
                "Select preferred language",
              ).appText(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
              12.spaceH,
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: Color(0xFFF0EBE5)),
                  itemBuilder: (BuildContext ctx, int index) {
                    final AppLanguageOption option = options[index];
                    final bool isSelected = option.code == currentOption.code;
                    return ListTile(
                      contentPadding: EdgeInsets.symmetric(horizontal: 4.w),
                      title: option.nativeLabel.appText(
                        fontSize: 16,
                        color: isSelected ? secondaryColor : darkBlue,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        textAlign: TextAlign.start,
                      ),
                      subtitle: option.englishSubtitle.isNotEmpty
                          ? option.englishSubtitle.appText(
                              fontSize: 12,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            )
                          : null,
                      trailing: isSelected
                          ? const Icon(Icons.check, color: secondaryColor)
                          : null,
                      onTap: () async {
                        final ParentProfileV2Cubit cubit = context
                            .read<ParentProfileV2Cubit>();
                        Navigator.pop(sheetContext);
                        await AppLocale.apply(context, option.code);
                        await cubit.persistLanguageImmediate(
                          option.canonicalName,
                        );
                        if (context.mounted) {
                          LocaleRefresh.refreshAll(context);
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final ParentProfileV2Cubit cubit = context.read<ParentProfileV2Cubit>();
    _showThemedConfirmDialog(
      context: context,
      icon: Icons.logout_rounded,
      iconColor: primaryColor,
      iconBgColor: const Color(0xFFFFF0E5),
      title: AppLocale.tr(context, LocaleKeys.logOutConfirmTitle, 'Log out?'),
      message: AppLocale.tr(
        context,
        LocaleKeys.logOutConfirmMessage,
        'Are you sure you want to log out of your account?',
      ),
      confirmText: AppLocale.tr(context, LocaleKeys.logOutAction, 'Log out'),
      confirmColor: primaryColor,
      onConfirm: cubit.logout,
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    final ParentProfileV2Cubit cubit = context.read<ParentProfileV2Cubit>();
    _showThemedConfirmDialog(
      context: context,
      icon: Icons.delete_outline_rounded,
      iconColor: const Color(0xFFD84315),
      iconBgColor: const Color(0xFFFFEBEE),
      title: AppLocale.tr(
        context,
        LocaleKeys.deleteAccountConfirmTitle,
        'Delete account?',
      ),
      message: AppLocale.tr(
        context,
        LocaleKeys.deleteAccountConfirmMessage,
        'Are you sure you want to delete your account? This action is permanent and cannot be undone.',
      ),
      confirmText: AppLocale.tr(context, LocaleKeys.delete, 'Delete'),
      confirmColor: const Color(0xFFD84315),
      onConfirm: cubit.deleteAccount,
    );
  }

  void _showReauthPromptDialog(BuildContext context, String message) {
    final ParentProfileV2Cubit cubit = context.read<ParentProfileV2Cubit>();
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
                    color: Color(0xFFFFF0E5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.security_rounded,
                    color: primaryColor,
                    size: 26.sp,
                  ),
                ),
                16.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.signInRequiredTitle,
                  "Sign-in required",
                ).appText(fontSize: 20, color: greyColor9, fraunces: true),
                10.spaceH,
                message.appText(
                  fontSize: 14,
                  color: greyColor,
                  height: 1.4,
                  textAlign: TextAlign.center,
                ),
                24.spaceH,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        height: 48.h,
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
                        height: 48.h,
                        padding: EdgeInsets.zero,
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.signOutAction,
                          'Sign out',
                        ),
                        backgroundColor: primaryColor,
                        borderColor: primaryColor,
                        textColor: Colors.white,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          cubit.logout();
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

  Widget _buildUnlockPlusBanner(BuildContext context) {
    final bool billingActive =
        PilotFeatureFlags.instance.enablePaidSubscriptions;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: () async {
          await context.push(RoutePaths.membership);
          if (mounted) {
            setState(() {});
          }
        },
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 15.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.r),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF5D54C8), Color(0xFF7B73EE)],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: secondaryColor.withValues(alpha: 0.24),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: const Color(0xFFFCD34D),
                  size: 24.sp,
                ),
              ),
              14.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 6.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        AppLocale.tr(
                          context,
                          LocaleKeys.unlockLovingBrainPlus,
                          'Unlock LovingBrain Plus',
                        ).appText(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          textAlign: TextAlign.start,
                        ),
                        if (!billingActive) _buildComingSoonPill(context),
                      ],
                    ),
                    4.spaceH,
                    (billingActive
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.plusBannerFullGuidesSubtitle,
                                'Full guides, Extended Brainy AI & Expert Q&A',
                              )
                            : AppLocale.tr(
                                context,
                                LocaleKeys.explorePlusPreviewSubtitle,
                                'Explore LovingBrain Plus benefits',
                              ))
                        .appText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.9),
                          textAlign: TextAlign.start,
                        ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 22.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComingSoonPill(BuildContext context) {
    const Color fgColor = Color(0xFFFEF08A);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.5.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFCD34D).withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: const Color(0xFFFCD34D).withValues(alpha: 0.72),
          width: 1.w,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.schedule_rounded, size: 12.sp, color: fgColor),
          4.spaceW,
          AppLocale.tr(
            context,
            LocaleKeys.comingSoonBadge,
            'Coming soon',
          ).appText(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: fgColor,
            letterSpacing: 0.2,
          ),
        ],
      ),
    );
  }

  void _showThemedConfirmDialog({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String message,
    required String confirmText,
    required Color confirmColor,
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28.r),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 24.h),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 28.sp),
                  ),
                  18.spaceH,
                  title.appText(
                    fontSize: 22,
                    color: greyColor9,
                    fraunces: true,
                  ),
                  10.spaceH,
                  message.appText(fontSize: 14, color: greyColor, height: 1.4),
                  24.spaceH,
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          height: 48.h,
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
                          height: 48.h,
                          padding: EdgeInsets.zero,
                          title: confirmText,
                          backgroundColor: confirmColor,
                          borderColor: confirmColor,
                          textColor: Colors.white,
                          onTap: () {
                            Navigator.pop(dialogContext);
                            onConfirm();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
