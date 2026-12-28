import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/setting_tile.dart';
import 'package:loving_brain/ui/widget/status_pill.dart';
import 'package:loving_brain/ui/widget/warning_box.dart';

import 'bloc/privacy_data_cubit.dart';
import 'bloc/privacy_data_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 62: Privacy & Data.
/// Conforms to AGENTS.md §5.1 and v2-doc/04_DATABASE_SCHEMA_AND_OFFLINE_RULES.md.
class PrivacyDataScreen extends StatefulWidget {
  const PrivacyDataScreen({super.key});

  @override
  State<PrivacyDataScreen> createState() => _PrivacyDataScreenState();
}

class _PrivacyDataScreenState extends State<PrivacyDataScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrivacyDataCubit>().init();
    });
  }

  void _confirmDeleteAccount(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) => Dialog(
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
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: const Color(0xFFD84315),
                    size: 28.sp,
                  ),
                ),
                18.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.deleteAccountConfirmTitle,
                  "Delete account?",
                ).appText(fontSize: 22, color: greyColor9, fraunces: true),
                10.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.deleteAccountPermanentlyConfirmDesc,
                  "Are you sure you want to permanently delete your account and all associated data? This action cannot be undone.",
                ).appText(fontSize: 14, color: greyColor, height: 1.4),
                24.spaceH,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        height: 48.h,
                        padding: EdgeInsets.zero,
                        title: AppLocale.tr(
                          dialogContext,
                          LocaleKeys.cancel,
                          "Cancel",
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
                          dialogContext,
                          LocaleKeys.delete,
                          "Delete",
                        ),
                        backgroundColor: const Color(0xFFD84315),
                        borderColor: const Color(0xFFD84315),
                        textColor: Colors.white,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          context.read<PrivacyDataCubit>().deleteAccount();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showReauthPromptDialog(BuildContext context, String message) {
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
                  dialogContext,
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
                          dialogContext,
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
                          dialogContext,
                          LocaleKeys.signOutAction,
                          'Sign out',
                        ),
                        backgroundColor: primaryColor,
                        borderColor: primaryColor,
                        textColor: Colors.white,
                        onTap: () async {
                          Navigator.pop(dialogContext);
                          try {
                            await AuthRepo.instance.logout();
                          } catch (_) {}
                          await preferences.clearAll();
                          await preferences.putBool(
                            SharedPreference.isLogin,
                            false,
                          );
                          if (context.mounted) {
                            context.go(RoutePaths.welcome);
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
      },
    );
  }

  void _showOfflineSyncSheet(BuildContext context) {
    final PrivacyDataCubit cubit = context.read<PrivacyDataCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (BuildContext sheetContext) {
        return BlocProvider<PrivacyDataCubit>.value(
          value: cubit,
          child: BlocBuilder<PrivacyDataCubit, PrivacyDataState>(
            builder: (BuildContext context, PrivacyDataState state) {
              return Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
                ),
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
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
                              borderRadius: BorderRadius.circular(2.r),
                            ),
                          ),
                        ),
                        20.spaceH,
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.offlineSyncLabel,
                          "Offline sync",
                        ).appText(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          fraunces: true,
                          color: greyColor9,
                          textAlign: TextAlign.start,
                        ),
                        6.spaceH,
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.cloudSyncOfflineStorageTitle,
                          "Cloud synchronization & offline storage",
                        ).appText(
                          fontSize: 14,
                          color: greyColor,
                          textAlign: TextAlign.start,
                        ),
                        20.spaceH,
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16.r),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F2FE),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: const Color(
                                0xFF665FCE,
                              ).withValues(alpha: 0.15),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44.w,
                                height: 44.w,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Icon(
                                    state.isSyncing
                                        ? Icons.sync_rounded
                                        : (state.pendingOfflineUpdatesCount > 0
                                              ? Icons.cloud_upload_outlined
                                              : Icons.cloud_done_rounded),
                                    color: const Color(0xFF665FCE),
                                    size: 24.sp,
                                  ),
                                ),
                              ),
                              14.spaceW,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    (state.pendingOfflineUpdatesCount > 0
                                            ? AppLocale.tr(
                                                context,
                                                LocaleKeys
                                                    .pendingOfflineUpdatesWaitingMsg,
                                                "${state.pendingOfflineUpdatesCount} ${state.pendingOfflineUpdatesCount == 1 ? 'update' : 'updates'} waiting to sync",
                                                namedArgs: <String, String>{
                                                  'count':
                                                      '${state.pendingOfflineUpdatesCount}',
                                                  'unit':
                                                      state.pendingOfflineUpdatesCount ==
                                                          1
                                                      ? AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .updateSingular,
                                                          'update',
                                                        )
                                                      : AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .updatesPlural,
                                                          'updates',
                                                        ),
                                                },
                                              )
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys.allDataUpToDateLabel,
                                                "All data is up to date",
                                              ))
                                        .appText(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: greyColor9,
                                        ),
                                    4.spaceH,
                                    (state.isSyncing
                                            ? AppLocale.tr(
                                                context,
                                                LocaleKeys.syncingInProgressSub,
                                                "Syncing in progress...",
                                              )
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys.lastSyncedColonTime,
                                                "Last synced: ${state.lastSyncedTime.isNotEmpty ? state.lastSyncedTime : AppLocale.tr(context, LocaleKeys.justNowLabel, 'Just now')}",
                                                namedArgs: <String, String>{
                                                  'time':
                                                      state
                                                          .lastSyncedTime
                                                          .isNotEmpty
                                                      ? state.lastSyncedTime
                                                      : AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .justNowLabel,
                                                          'Just now',
                                                        ),
                                                },
                                              ))
                                        .appText(
                                          fontSize: 13,
                                          color: greyColor,
                                        ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        16.spaceH,
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16.r),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF8F4),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: const Color(0xFFE9E2DC)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.shield_outlined,
                                    size: 20.sp,
                                    color: primaryColor,
                                  ),
                                  8.spaceW,
                                  Expanded(
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys
                                              .offlineResilienceGuaranteeTitle,
                                          "Offline Resilience Guarantee",
                                        ).appText(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: greyColor9,
                                        ),
                                  ),
                                ],
                              ),
                              8.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.offlineResilienceGuaranteeDesc,
                                "Loving Brain automatically saves all logs, sleep forecasts, and parent notes locally on your device. When your phone reconnects to the internet, pending logs are seamlessly uploaded so nothing typed is ever lost.",
                              ).appText(
                                fontSize: 13,
                                color: greyColor,
                                height: 1.4,
                                textAlign: TextAlign.start,
                              ),
                            ],
                          ),
                        ),
                        24.spaceH,
                        AppButton(
                          title: state.isSyncing
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.syncingBtn,
                                  "Syncing...",
                                )
                              : AppLocale.tr(
                                  context,
                                  LocaleKeys.syncNowBtn,
                                  "Sync now",
                                ),
                          isLoading: state.isSyncing,
                          backgroundColor: primaryColor,
                          textColor: Colors.white,
                          onTap: state.isSyncing
                              ? null
                              : () {
                                  sheetContext
                                      .read<PrivacyDataCubit>()
                                      .manualSyncOfflineUpdates();
                                },
                        ),
                        SizedBox(
                          height:
                              MediaQuery.of(sheetContext).padding.bottom + 12.h,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showExportConfirmationSheet(BuildContext context) {
    final PrivacyDataCubit cubit = context.read<PrivacyDataCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 24.h),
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
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              20.spaceH,
              Row(
                children: [
                  Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E5),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Icon(
                      Icons.file_download_outlined,
                      color: primaryColor,
                      size: 26.sp,
                    ),
                  ),
                  14.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.exportYourDataSheetTitle,
                          "Export your data",
                        ).appText(
                          fontSize: 20,
                          color: greyColor9,
                          fraunces: true,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.gdprCcpaPortabilityBadge,
                          "GDPR & CCPA Data Portability",
                        ).appText(
                          fontSize: 12,
                          color: greyColor,
                          fontWeight: FontWeight.w600,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              18.spaceH,
              AppLocale.tr(
                sheetContext,
                LocaleKeys.downloadBackupPortabilityDesc,
                "Download a complete, machine-readable backup of your family's records. You can save this anywhere on your device file manager, Google Drive, or iCloud.",
              ).appText(
                fontSize: 14,
                color: greyColor,
                height: 1.45,
                textAlign: TextAlign.start,
              ),
              16.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF8F4),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: const Color(0xFFF3ECE6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _exportDetailRow(
                      icon: Icons.data_object_rounded,
                      title: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.fileFormatTitle,
                        "File Format",
                      ),
                      value: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.standardJsonSubtitle,
                        "Standard structured JSON (.json)",
                      ),
                    ),
                    12.spaceH,
                    _exportDetailRow(
                      icon: Icons.checklist_rounded,
                      title: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.contentsIncludedTitle,
                        "Contents Included",
                      ),
                      value: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.contentsIncludedDesc,
                        "Child baseline profile, sleep logs, mood, tantrum records, health notes, and routines.",
                      ),
                    ),
                    12.spaceH,
                    _exportDetailRow(
                      icon: Icons.shield_outlined,
                      title: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.privacyAndStorageTitle,
                        "Privacy & Storage",
                      ),
                      value: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.privacyAndStorageDesc,
                        "Exported securely on-device. Save anywhere via file manager or share via apps.",
                      ),
                    ),
                  ],
                ),
              ),
              22.spaceH,
              AppButton(
                title: AppLocale.tr(
                  sheetContext,
                  LocaleKeys.saveToFileManagerBtn,
                  "Save to File Manager",
                ),
                widget: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.folder_open_rounded,
                        size: 20.sp,
                        color: Colors.white,
                      ),
                      8.spaceW,
                      Flexible(
                        child:
                            AppLocale.tr(
                              sheetContext,
                              LocaleKeys.saveToFileManagerBtn,
                              "Save to File Manager",
                            ).appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              textAlign: TextAlign.center,
                            ),
                      ),
                    ],
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  cubit.exportData(saveToFileManager: true);
                },
              ),
              10.spaceH,
              AppButton(
                title: AppLocale.tr(
                  sheetContext,
                  LocaleKeys.shareOrSendExportTitle,
                  "Share or Send Export",
                ),
                backgroundColor: Colors.white,
                borderColor: greyColor.withValues(alpha: 0.25),
                widget: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.share_outlined,
                        size: 20.sp,
                        color: greyColor9,
                      ),
                      8.spaceW,
                      Flexible(
                        child:
                            AppLocale.tr(
                              sheetContext,
                              LocaleKeys.shareSendFileBtn,
                              "Share / Send File",
                            ).appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: greyColor9,
                              textAlign: TextAlign.center,
                            ),
                      ),
                    ],
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  cubit.exportData(saveToFileManager: false);
                },
              ),
              8.spaceH,
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: AppLocale.tr(sheetContext, LocaleKeys.cancel, "Cancel")
                      .appText(
                        fontSize: 14,
                        color: greyColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showImportConfirmationSheet(BuildContext context) {
    final PrivacyDataCubit cubit = context.read<PrivacyDataCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 24.h),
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
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              20.spaceH,
              Row(
                children: [
                  Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F2FE),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Icon(
                      Icons.file_upload_outlined,
                      color: const Color(0xFF665FCE),
                      size: 26.sp,
                    ),
                  ),
                  14.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.importBackupDataSheetTitle,
                          "Import backup data",
                        ).appText(
                          fontSize: 20,
                          color: greyColor9,
                          fraunces: true,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        AppLocale.tr(
                          sheetContext,
                          LocaleKeys.restoreFromLovingBrainJsonBadge,
                          "Restore from Loving Brain JSON",
                        ).appText(
                          fontSize: 12,
                          color: greyColor,
                          fontWeight: FontWeight.w600,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              18.spaceH,
              AppLocale.tr(
                sheetContext,
                LocaleKeys.selectExportedBackupToRestoreDesc,
                "Select a previously exported Loving Brain (.json) backup file from your device or cloud folder to restore child routines and logs.",
              ).appText(
                fontSize: 14,
                color: greyColor,
                height: 1.45,
                textAlign: TextAlign.start,
              ),
              16.spaceH,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBFBFD),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: const Color(0xFFECEBFA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _exportDetailRow(
                      icon: Icons.merge_type_rounded,
                      title: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.safeRecordMergingTitle,
                        "Safe Record Merging",
                      ),
                      value: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.safeRecordMergingDesc,
                        "Logs and child profile will be safely imported. Existing logs are preserved.",
                      ),
                    ),
                    12.spaceH,
                    _exportDetailRow(
                      icon: Icons.description_outlined,
                      title: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.expectedFormatTitle,
                        "Expected Format",
                      ),
                      value: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.expectedFormatJsonDesc,
                        "A valid .json export file produced by Loving Brain.",
                      ),
                    ),
                  ],
                ),
              ),
              22.spaceH,
              AppButton(
                title: AppLocale.tr(
                  sheetContext,
                  LocaleKeys.selectBackupFromFilesBtn,
                  "Select Backup from Files",
                ),
                backgroundColor: const Color(0xFF665FCE),
                widget: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.folder_open_rounded,
                        size: 20.sp,
                        color: Colors.white,
                      ),
                      8.spaceW,
                      Flexible(
                        child:
                            AppLocale.tr(
                              sheetContext,
                              LocaleKeys.selectBackupFileDialogTitle,
                              "Select Backup File",
                            ).appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              textAlign: TextAlign.center,
                            ),
                      ),
                    ],
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  cubit.importDataFromFile();
                },
              ),
              10.spaceH,
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: AppLocale.tr(sheetContext, LocaleKeys.cancel, "Cancel")
                      .appText(
                        fontSize: 14,
                        color: greyColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _exportDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.sp, color: darkBlue),
        10.spaceW,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title.appText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: greyColor9,
                textAlign: TextAlign.start,
              ),
              3.spaceH,
              value.appText(
                fontSize: 12,
                color: greyColor,
                height: 1.35,
                textAlign: TextAlign.start,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PrivacyDataCubit, PrivacyDataState>(
      listener: (BuildContext context, PrivacyDataState state) {
        state.syncStatus.whenOrNull(
          data: (dynamic data) {
            final int count = (data is int) ? data : 0;
            showSnackBar(
              message: count > 0
                  ? AppLocale.tr(
                      context,
                      LocaleKeys.syncedPendingUpdatesSuccessToast,
                      "Synced $count pending update(s) to cloud successfully.",
                      namedArgs: <String, String>{'count': '$count'},
                    )
                  : AppLocale.tr(
                      context,
                      LocaleKeys.allDataUpToDateCloudToast,
                      "All data is up to date. Cloud storage is synchronized.",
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

        final bool hasActiveScreenLoading =
            state.exportStatus is Loging ||
            state.importStatus is Loging ||
            state.deleteStatus is Loging;

        state.exportStatus.whenOrNull(
          initial: () {
            if (!hasActiveScreenLoading && EasyLoading.isShow) {
              EasyLoading.dismiss();
            }
          },
          loading: () => EasyLoading.show(
            status: AppLocale.tr(
              context,
              LocaleKeys.generatingExportLoading,
              'Generating export...',
            ),
          ),
          data: (_) {
            EasyLoading.dismiss();
            final String note = state.lastExportedPath != null
                ? AppLocale.tr(
                    context,
                    LocaleKeys.dataExportedSavedToToast,
                    "Data exported successfully! Saved to ${state.lastExportedPath!.split('/').last}",
                    namedArgs: <String, String>{
                      'file': state.lastExportedPath!.split('/').last,
                    },
                  )
                : AppLocale.tr(
                    context,
                    LocaleKeys.dataExportedSuccessToast,
                    "Your data has been exported successfully.",
                  );
            showSnackBar(message: note, type: SnackBarType.SUCCESS);
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            final String errorMsg = error.toString().replaceAll(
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

        state.importStatus.whenOrNull(
          initial: () {
            if (!hasActiveScreenLoading && EasyLoading.isShow) {
              EasyLoading.dismiss();
            }
          },
          loading: () => EasyLoading.show(
            status: AppLocale.tr(
              context,
              LocaleKeys.restoringBackupLoading,
              'Restoring backup data...',
            ),
          ),
          data: (dynamic data) {
            EasyLoading.dismiss();
            final int count = (data is int) ? data : state.importedCount;
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.backupRestoredCountToast,
                "Backup restored successfully! ($count records imported)",
                namedArgs: <String, String>{'count': '$count'},
              ),
              type: SnackBarType.SUCCESS,
            );
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            final String errorMsg = error.toString().replaceAll(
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

        state.deleteStatus.whenOrNull(
          loading: () => EasyLoading.show(
            status: AppLocale.tr(
              context,
              LocaleKeys.deletingAccountLoading,
              'Deleting account...',
            ),
          ),
          data: (_) {
            EasyLoading.dismiss();
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.accountDeletedSuccessToast,
                "Account deleted successfully.",
              ),
              type: SnackBarType.SUCCESS,
            );
            context.go(RoutePaths.welcome);
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            final String errorMsg = error.toString().replaceAll(
              'Exception: ',
              '',
            );
            showSnackBar(message: errorMsg, type: SnackBarType.ERROR);
            if (error is ReauthRequiredException ||
                errorMsg.toLowerCase().contains('sign out and sign in') ||
                errorMsg.toLowerCase().contains('sign in again') ||
                errorMsg.toLowerCase().contains('security') ||
                errorMsg.toLowerCase().contains('requires-recent-login')) {
              _showReauthPromptDialog(context, errorMsg);
            }
          },
        );
      },
      builder: (BuildContext context, PrivacyDataState state) {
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
                bottom: true,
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
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(
                          left: 20.w,
                          right: 20.w,
                          bottom: 80.h,
                        ),
                        children: [
                          16.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.privacyDataScreenTitle,
                            "Privacy & data",
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(20.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StatusPill(
                                  text: AppLocale.tr(
                                    context,
                                    LocaleKeys.inShortChip,
                                    "In short",
                                  ),
                                  textColor: yellowColor1,
                                  backgroundColor: lightYellowColor,
                                  leading: Icon(
                                    Icons.stars,
                                    color: yellowColor1,
                                    size: 14.sp,
                                  ),
                                ),
                                16.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.yourDataStaysProtectedTitle,
                                  "Your data stays protected",
                                ).appText(
                                  fontSize: 20,
                                  color: greyColor9,
                                  fraunces: true,
                                  textAlign: TextAlign.start,
                                ),
                                8.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.lovingBrainKeepsDataPrivateDesc,
                                  "Loving Brain keeps ${state.childName}'s reflections, health notes, and family logs private and secure.",
                                  namedArgs: <String, String>{
                                    'childName': state.childName,
                                  },
                                ).appText(
                                  fontSize: 14,
                                  color: greyColor,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          ),
                          12.spaceH,
                          SettingTile(
                            icon: Icon(
                              Icons.cloud_sync_outlined,
                              size: 24.sp,
                              color: const Color(0xFF665FCE),
                            ),
                            iconBackgroundColor: const Color(0xFFF3F2FE),
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.offlineSyncLabel,
                              "Offline sync",
                            ),
                            subtitle: state.isSyncing
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.syncingPendingUpdatesLabel,
                                    "Syncing pending updates...",
                                  )
                                : state.pendingOfflineUpdatesCount > 0
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.pendingOfflineUpdatesWaitingMsg,
                                    "${state.pendingOfflineUpdatesCount} ${state.pendingOfflineUpdatesCount == 1 ? 'update' : 'updates'} waiting to sync",
                                    namedArgs: <String, String>{
                                      'count':
                                          '${state.pendingOfflineUpdatesCount}',
                                      'unit':
                                          state.pendingOfflineUpdatesCount == 1
                                          ? AppLocale.tr(
                                              context,
                                              LocaleKeys.updateSingular,
                                              'update',
                                            )
                                          : AppLocale.tr(
                                              context,
                                              LocaleKeys.updatesPlural,
                                              'updates',
                                            ),
                                    },
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.allDataUpToDateLabel,
                                    "All data is up to date",
                                  ),
                            onTap: () => _showOfflineSyncSheet(context),
                          ),
                          12.spaceH,
                          SettingTile(
                            icon: Image.asset(
                              Assets.v2.icons.icLinkedCaregivers.path,
                              width: 24.sp,
                              height: 24.sp,
                            ),
                            iconBackgroundColor: const Color(0xFFFCF4FF),
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.linkedCaregiversTitle,
                              "Linked caregivers",
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.manageLinkedCaregiversPermsSub,
                              "Manage linked caregivers & permissions",
                            ),
                            onTap: () {
                              context.push(RoutePaths.familyMenu);
                            },
                          ),
                          12.spaceH,
                          SettingTile(
                            icon: Image.asset(
                              Assets.v2.icons.icPrivacyPolicy.path,
                              width: 24.sp,
                              height: 24.sp,
                            ),
                            iconBackgroundColor: const Color(0xFFF0F6FF),
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.readFullPrivacyPolicyTitle,
                              "Read the full privacy policy",
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.updatedOctober2026Sub,
                              "Updated October 2026",
                            ),
                            onTap: () {
                              context.push(RoutePaths.privacy);
                            },
                          ),
                          24.spaceH,
                          AppButton(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.exportMyDataBtn,
                              "Export my data",
                            ),
                            backgroundColor: Colors.white,
                            textColor: greyColor9,
                            borderColor: greyColor.withValues(alpha: 0.2),
                            widget: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 6.h,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.file_download_outlined,
                                    size: 20.sp,
                                    color: greyColor9,
                                  ),
                                  8.spaceW,
                                  Flexible(
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.exportMyDataBtn,
                                          "Export my data",
                                        ).appText(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: greyColor9,
                                          textAlign: TextAlign.center,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            onTap: () => _showExportConfirmationSheet(context),
                          ),
                          12.spaceH,
                          AppButton(
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.importDataBtn,
                              "Import data",
                            ),
                            backgroundColor: Colors.white,
                            textColor: greyColor9,
                            borderColor: greyColor.withValues(alpha: 0.2),
                            widget: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 6.h,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.file_upload_outlined,
                                    size: 20.sp,
                                    color: greyColor9,
                                  ),
                                  8.spaceW,
                                  Flexible(
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.importDataBtn,
                                          "Import data",
                                        ).appText(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: greyColor9,
                                          textAlign: TextAlign.center,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            onTap: () => _showImportConfirmationSheet(context),
                          ),
                          24.spaceH,
                          WarningBox(
                            label: AppLocale.tr(
                              context,
                              LocaleKeys.permanentBadge,
                              "Permanent",
                            ),
                            body: AppLocale.tr(
                              context,
                              LocaleKeys.deletingRemovesProfilePermanentDesc,
                              "Deleting removes ${state.childName}'s profile, every update and all guidance. Linked caregivers lose access immediately. This can't be undone.",
                              namedArgs: <String, String>{
                                'childName': state.childName,
                              },
                            ),
                          ),
                          24.spaceH,
                          AppButton(
                            title: state.isDeletingAccount
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.deletingBtn,
                                    "Deleting...",
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.deleteAccountTitle,
                                    "Delete account",
                                  ),
                            backgroundColor: Colors.white,
                            textColor: const Color(0xFFD84315), // Red
                            borderColor: const Color(0xFFD84315),
                            onTap: state.isDeletingAccount
                                ? null
                                : () => _confirmDeleteAccount(context),
                          ),
                          40.spaceH,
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
}
