import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';

import 'care_pass_entry_state.dart';

class CarePassEntryCubit extends Cubit<CarePassEntryState> {
  CarePassEntryCubit() : super(const CarePassEntryState());

  Future<void> init({
    bool fromOnboarding = false,
    String initialCode = '',
  }) async {
    String resolvedInitial = initialCode.trim();
    if (resolvedInitial.isEmpty) {
      final String pending =
          preferences.getString(SharedPreference.pendingPartnerCode) ?? '';
      if (pending.trim().isNotEmpty) {
        resolvedInitial = pending.trim();
        await preferences.putString(SharedPreference.pendingPartnerCode, '');
      }
    }
    final String? childId = preferences.getChildModel()?.reference?.id;
    final CarePartnerSnapshot? cached = CarePartnerRepo.instance
        .cachedSnapshotFor(childId: childId);
    emit(
      CarePassEntryState(
        fromOnboarding: fromOnboarding,
        codeInput: resolvedInitial,
        snapshot: cached,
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
  }

  /// Refreshes the care pass snapshot silently without resetting banner or input state.
  Future<void> refreshSnapshot() async {
    final String? childId = preferences.getChildModel()?.reference?.id;
    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    if (res is Data<CarePartnerSnapshot>) {
      changeProps(snapshot: res.data, loadStatus: res);
    }
  }

  void reset() {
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
    ApiResultStatus? loadStatus,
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
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        submitStatus: submitStatus ?? const ApiResultStatus.initial(),
        personalPassStatus:
            personalPassStatus ?? const ApiResultStatus.initial(),
        unlinkStatus: unlinkStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void updateCodeInput(String raw) {
    final String normalized = CarePartnerRepo.instance.normalizeCode(raw);
    changeProps(
      codeInput: normalized.isNotEmpty ? normalized : raw.trim().toUpperCase(),
      codeError: '',
    );
  }

  Future<void> redeemCode() async {
    final String clean = CarePartnerRepo.instance.normalizeCode(
      state.codeInput,
    );
    if (clean.isEmpty) {
      changeProps(codeError: 'Please enter or scan a clinic partner code.');
      return;
    }

    changeProps(
      codeInput: clean,
      codeError: '',
      submitStatus: const ApiResultStatus.loading(),
    );

    final String? childId = preferences.getChildModel()?.reference?.id;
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
        changeProps(
          codeError: data.message,
          submitStatus: ApiResultStatus.error(error: Exception(data.message)),
        );
        return;
      }
      changeProps(
        isActivatedBannerVisible: true,
        activatedClinic: data.clinicPartner,
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        submitStatus: const ApiResultStatus.data(
          data: 'Your Care Pass is active',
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
        personalPassStatus: const ApiResultStatus.data(
          data: 'Personal Care Pass is active',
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
        unlinkStatus: const ApiResultStatus.data(
          data: 'Clinic link removed. Your family history remains intact.',
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(unlinkStatus: res);
    }
  }
}
