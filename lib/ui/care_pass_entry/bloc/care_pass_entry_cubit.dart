import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/child_repo.dart';

import 'care_pass_entry_state.dart';

class CarePassEntryCubit extends Cubit<CarePassEntryState> {
  CarePassEntryCubit() : super(const CarePassEntryState());

  Future<void> init({
    bool fromOnboarding = false,
    String initialCode = '',
  }) async {
    final String pendingCode =
        (preferences.getString(SharedPreference.pendingPartnerCode) ?? '')
            .trim();
    String resolvedInitial = initialCode.trim();
    if (resolvedInitial.isEmpty && pendingCode.isNotEmpty) {
      resolvedInitial = pendingCode;
    }

    final ChildModel? activeChild = preferences.getChildModel();
    final String? childId = activeChild?.reference?.id;
    final String childName = activeChild?.childName?.trim() ?? '';

    ClinicPartnerModel? cachedPreviewClinic;
    DateTime? cachedPreviewExpiry;
    if (resolvedInitial.isNotEmpty &&
        resolvedInitial.toUpperCase() == pendingCode.toUpperCase()) {
      final String cachedClinicName =
          (preferences.getString(SharedPreference.pendingPartnerClinicName) ??
                  '')
              .trim();
      final String cachedClinicLocation =
          (preferences.getString(
                    SharedPreference.pendingPartnerClinicLocation,
                  ) ??
                  '')
              .trim();
      final String cachedExpiryRaw =
          (preferences.getString(SharedPreference.pendingPartnerExpiresAt) ??
                  '')
              .trim();
      if (cachedClinicName.isNotEmpty) {
        cachedPreviewClinic = ClinicPartnerModel(
          clinicPartnerId: '',
          name: cachedClinicName,
          location: cachedClinicLocation,
        );
      }
      if (cachedExpiryRaw.isNotEmpty) {
        cachedPreviewExpiry = DateTime.tryParse(cachedExpiryRaw);
      }
      if (cachedPreviewExpiry != null &&
          cachedPreviewExpiry.isBefore(DateTime.now())) {
        cachedPreviewClinic = null;
        cachedPreviewExpiry = null;
      }
    }

    final CarePartnerSnapshot? cached = CarePartnerRepo.instance
        .cachedSnapshotFor(childId: childId);

    if (isClosed) return;
    emit(
      CarePassEntryState(
        fromOnboarding: fromOnboarding,
        codeInput: resolvedInitial,
        snapshot: cached,
        previewClinic: cachedPreviewClinic,
        previewExpiresAt: cachedPreviewExpiry,
        selectedChildId: childId ?? '',
        selectedChildName: childName,
        children: activeChild != null
            ? <ChildModel>[activeChild]
            : const <ChildModel>[],
      ),
    );

    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.partnerCodeViewed,
      parameters: <String, Object>{'from_onboarding': fromOnboarding},
    );

    changeProps(loadStatus: const ApiResultStatus.loading());
    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    if (res is Data<CarePartnerSnapshot>) {
      changeProps(snapshot: res.data, loadStatus: res);
    } else if (res is Error<CarePartnerSnapshot>) {
      changeProps(loadStatus: res);
    }

    await _loadChildrenList(activeChild);

    if (resolvedInitial.isNotEmpty &&
        !(state.snapshot?.isLinkedToClinic ?? false)) {
      await previewCode(resolvedInitial, isInitialInvite: true);
    }
  }

  Future<void> _loadChildrenList(ChildModel? activeChild) async {
    final UserModel? user = preferences.getUserModel();
    if (user == null || Firebase.apps.isEmpty) {
      return;
    }
    try {
      final ApiResultStatus<List<ChildModel>> childrenRes = await ChildRepo
          .instance
          .getAllChildren(user);
      if (childrenRes is Data<List<ChildModel>> &&
          childrenRes.data.isNotEmpty) {
        final ChildModel preferred = childrenRes.data.firstWhere(
          (ChildModel c) =>
              c.reference?.id == state.selectedChildId &&
              state.selectedChildId.isNotEmpty,
          orElse: () => activeChild ?? childrenRes.data.first,
        );
        changeProps(
          children: childrenRes.data,
          selectedChildId: preferred.reference?.id ?? state.selectedChildId,
          selectedChildName:
              preferred.childName?.trim() ?? state.selectedChildName,
        );
      }
    } catch (_) {}
  }

  /// Refreshes the care pass snapshot silently without resetting banner or input state.
  Future<void> refreshSnapshot() async {
    final String? childId = state.selectedChildId.isNotEmpty
        ? state.selectedChildId
        : preferences.getChildModel()?.reference?.id;
    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    if (res is Data<CarePartnerSnapshot>) {
      changeProps(snapshot: res.data, loadStatus: res);
    }
  }

  void reset() {
    if (isClosed) return;
    emit(const CarePassEntryState());
  }

  void changeProps({
    bool? fromOnboarding,
    String? codeInput,
    String? codeError,
    bool? isActivatedBannerVisible,
    CarePartnerSnapshot? snapshot,
    ClinicPartnerModel? activatedClinic,
    bool clearActivatedClinic = false,
    ClinicPartnerModel? previewClinic,
    DateTime? previewExpiresAt,
    bool clearPreview = false,
    String? selectedChildId,
    String? selectedChildName,
    List<ChildModel>? children,
    ApiResultStatus? loadStatus,
    ApiResultStatus? previewStatus,
    ApiResultStatus? submitStatus,
    ApiResultStatus? personalPassStatus,
    ApiResultStatus? unlinkStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        fromOnboarding: fromOnboarding ?? state.fromOnboarding,
        codeInput: codeInput ?? state.codeInput,
        codeError: codeError ?? state.codeError,
        isActivatedBannerVisible:
            isActivatedBannerVisible ?? state.isActivatedBannerVisible,
        snapshot: snapshot ?? state.snapshot,
        activatedClinic: clearActivatedClinic
            ? null
            : (activatedClinic ?? state.activatedClinic),
        previewClinic: clearPreview
            ? null
            : (previewClinic ?? state.previewClinic),
        previewExpiresAt: clearPreview
            ? null
            : (previewExpiresAt ?? state.previewExpiresAt),
        selectedChildId: selectedChildId ?? state.selectedChildId,
        selectedChildName: selectedChildName ?? state.selectedChildName,
        children: children ?? state.children,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        previewStatus: previewStatus ?? const ApiResultStatus.initial(),
        submitStatus: submitStatus ?? const ApiResultStatus.initial(),
        personalPassStatus:
            personalPassStatus ?? const ApiResultStatus.initial(),
        unlinkStatus: unlinkStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void selectChild(ChildModel child) {
    final String id = child.reference?.id ?? '';
    final String name = child.childName?.trim() ?? '';
    changeProps(selectedChildId: id, selectedChildName: name);
  }

  void updateCodeInput(String raw) {
    final String normalized = CarePartnerRepo.instance.normalizeCode(raw);
    changeProps(
      codeInput: normalized.isNotEmpty ? normalized : raw.trim().toUpperCase(),
      codeError: '',
      clearPreview: true,
    );
  }

  Future<void> previewCode(String raw, {bool isInitialInvite = false}) async {
    final String clean = CarePartnerRepo.instance.normalizeCode(raw);
    if (clean.isEmpty) {
      changeProps(
        codeError: AppLocale.trStatic(
          LocaleKeys.pleaseEnterOrScanClinicCode,
          'Please enter or scan a clinic partner code.',
        ),
        clearPreview: true,
      );
      return;
    }

    changeProps(
      codeInput: clean,
      codeError: '',
      previewStatus: const ApiResultStatus.loading(),
    );

    final ApiResultStatus<PartnerCodePreviewResult> res = await CarePartnerRepo
        .instance
        .previewPartnerCode(code: clean, cachePendingPreview: isInitialInvite);

    if (res is Data<PartnerCodePreviewResult>) {
      final PartnerCodePreviewResult data = res.data;
      if (data.ok && data.clinicPartner != null) {
        changeProps(
          previewClinic: data.clinicPartner,
          previewExpiresAt: data.previewExpiresAt,
          previewStatus: ApiResultStatus.data(data: data),
        );
        return;
      }
      if (data.reason == 'unavailable') {
        changeProps(previewStatus: const ApiResultStatus.initial());
        return;
      }
      await CarePartnerRepo.instance.clearPendingPartnerInvite();
      changeProps(
        clearPreview: true,
        codeError: data.message,
        previewStatus: ApiResultStatus.error(error: Exception(data.message)),
      );
    } else if (res is Error<PartnerCodePreviewResult>) {
      final String msg = res.error.toString().replaceAll('Exception: ', '');
      changeProps(clearPreview: true, codeError: msg, previewStatus: res);
    }
  }

  Future<void> declinePendingInvite() async {
    await CarePartnerRepo.instance.clearPendingPartnerInvite();
    changeProps(clearPreview: true, codeInput: '', codeError: '');
  }

  Future<void> redeemCode() async {
    final String clean = CarePartnerRepo.instance.normalizeCode(
      state.codeInput,
    );
    if (clean.isEmpty) {
      changeProps(
        codeError: AppLocale.trStatic(
          LocaleKeys.pleaseEnterOrScanClinicCode,
          'Please enter or scan a clinic partner code.',
        ),
      );
      return;
    }

    changeProps(
      codeInput: clean,
      codeError: '',
      submitStatus: const ApiResultStatus.loading(),
    );

    final String? childId = state.selectedChildId.isNotEmpty
        ? state.selectedChildId
        : preferences.getChildModel()?.reference?.id;
    final bool linkedAfterDirect =
        !state.fromOnboarding && !(state.snapshot?.isLinkedToClinic ?? false);

    final ApiResultStatus<RedeemPartnerCodeResult> result =
        await CarePartnerRepo.instance.redeemPartnerCode(
          code: clean,
          childId: childId,
          linkedAfterDirectSignup: linkedAfterDirect,
        );

    if (result is Data<RedeemPartnerCodeResult>) {
      final RedeemPartnerCodeResult data = result.data;
      if (!data.ok) {
        await CarePartnerRepo.instance.clearPendingPartnerInvite();
        changeProps(
          codeError: data.message,
          clearPreview: true,
          submitStatus: ApiResultStatus.error(error: Exception(data.message)),
        );
        return;
      }
      changeProps(
        isActivatedBannerVisible: true,
        activatedClinic: data.clinicPartner,
        clearPreview: true,
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        submitStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.yourCarePassIsActive,
            'Your Care Pass is active',
          ),
        ),
      );
    } else if (result is Error<RedeemPartnerCodeResult>) {
      final String msg = result.error.toString().replaceAll('Exception: ', '');
      changeProps(codeError: msg, submitStatus: result);
    }
  }

  Future<void> activatePersonalPass() async {
    changeProps(personalPassStatus: const ApiResultStatus.loading());
    final ApiResultStatus<CarePassModel> res = await CarePartnerRepo.instance
        .activatePersonalCarePass();
    if (res is Data<CarePassModel>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        personalPassStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.personalCarePassActiveStatus,
            'Personal Care Pass is active',
          ),
        ),
      );
    } else if (res is Error<CarePassModel>) {
      changeProps(personalPassStatus: res);
    }
  }

  Future<void> unlinkClinic() async {
    changeProps(unlinkStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .unlinkClinicPartner();
    if (res is Data<bool>) {
      changeProps(
        isActivatedBannerVisible: false,
        clearActivatedClinic: true,
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        unlinkStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.clinicLinkRemovedHistoryIntact,
            'Clinic link removed. Your family history remains intact.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(unlinkStatus: res);
    }
  }
}
