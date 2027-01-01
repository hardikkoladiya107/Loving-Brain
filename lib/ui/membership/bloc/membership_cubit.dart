import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/membership/bloc/membership_state.dart';

/// Cubit managing LovingBrain Plus membership status, one-time Rest Together
/// checkout, renewal cancellation, and Care Pass coexistence checks.
class MembershipCubit extends Cubit<MembershipState> {
  MembershipCubit() : super(const MembershipState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const MembershipState());
  }

  Future<void> init() async {
    final MembershipStateData data = MembershipRepo.instance.loadState();
    final String? childId = preferences.getChildModel()?.reference?.id;
    final CarePartnerSnapshot? cached =
        CarePartnerRepo.instance.cachedSnapshotFor(childId: childId) ??
        CarePartnerRepo.instance.cachedSnapshot ??
        state.carePartnerSnapshot;
    changeProps(
      membership: data,
      carePartnerSnapshot: cached,
      config: PilotConfigRepo.instance.activeConfig,
      loadStatus: const ApiResultStatus.data(data: true),
    );
    if (cached == null) {
      final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
          .instance
          .loadSnapshot(childId: childId, syncCareSchedule: false);
      if (!isClosed && res is Data<CarePartnerSnapshot>) {
        changeProps(carePartnerSnapshot: res.data);
      }
    }
    unawaited(_syncRemoteEntitlements());
  }

  Future<void> _syncRemoteEntitlements() async {
    final MembershipStateData refreshed = await MembershipRepo.instance
        .syncEntitlementsFromRemote();
    if (!isClosed) {
      changeProps(
        membership: refreshed,
        config: PilotConfigRepo.instance.activeConfig,
      );
    }
  }

  void changeProps({
    MembershipStateData? membership,
    MembershipConfig? config,
    CarePartnerSnapshot? carePartnerSnapshot,
    ApiResultStatus? loadStatus,
    ApiResultStatus? checkoutStatus,
    ApiResultStatus? manageStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        membership: membership ?? state.membership,
        config: config ?? state.config,
        carePartnerSnapshot: carePartnerSnapshot ?? state.carePartnerSnapshot,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        checkoutStatus: checkoutStatus ?? const ApiResultStatus.initial(),
        manageStatus: manageStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  bool get hasCarePassAccess =>
      state.carePartnerSnapshot?.carePass.hasFullProgramAccess() ?? false;

  String get clinicName {
    final String partnerName =
        state.carePartnerSnapshot?.clinicPartner?.name.trim() ?? '';
    if (partnerName.isNotEmpty) {
      return partnerName;
    }
    final String sponsorName =
        state.carePartnerSnapshot?.carePass.clinicSponsorName.trim() ?? '';
    return sponsorName.isEmpty
        ? AppLocale.trStatic(LocaleKeys.partnerClinicDefault, 'Partner Clinic')
        : sponsorName;
  }

  Future<bool> completeCheckout(CheckoutItemKind kind) async {
    changeProps(checkoutStatus: const ApiResultStatus.loading());
    final ApiResultStatus<MembershipStateData> result = await MembershipRepo
        .instance
        .completePurchase(kind: kind, config: state.config);
    if (result is Data<MembershipStateData>) {
      changeProps(
        membership: result.data,
        checkoutStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.paymentConfirmedToast,
            'Payment confirmed.',
          ),
        ),
      );
      return true;
    }
    if (result is Error<MembershipStateData>) {
      changeProps(checkoutStatus: result);
    }
    return false;
  }

  Future<void> cancelFuturePlusRenewal() async {
    changeProps(manageStatus: const ApiResultStatus.loading());
    final MembershipStateData updated = await MembershipRepo.instance
        .cancelFuturePlusRenewal();
    changeProps(
      membership: updated,
      manageStatus: ApiResultStatus.data(
        data: AppLocale.trStatic(
          LocaleKeys.autoRenewalTurnedOffToast,
          'Auto-renewal turned off. Plus stays active until period end.',
        ),
      ),
    );
  }

  Future<void> resumePlusRenewal() async {
    changeProps(manageStatus: const ApiResultStatus.loading());
    final MembershipStateData updated = await MembershipRepo.instance
        .resumePlusRenewal();
    changeProps(
      membership: updated,
      manageStatus: ApiResultStatus.data(
        data: AppLocale.trStatic(
          LocaleKeys.autoRenewalTurnedOnToast,
          'Auto-renewal turned back on for your LovingBrain Plus plan.',
        ),
      ),
    );
  }

  Future<void> restorePurchases() async {
    changeProps(manageStatus: const ApiResultStatus.loading());
    final ApiResultStatus<MembershipStateData> res = await MembershipRepo
        .instance
        .restorePurchases();
    if (res is Data<MembershipStateData>) {
      final bool hasEntitlement =
          res.data.isPlusActive || res.data.restTogetherEnrolled;
      changeProps(
        membership: res.data,
        config: PilotConfigRepo.instance.activeConfig,
        manageStatus: ApiResultStatus.data(
          data: hasEntitlement
              ? AppLocale.trStatic(
                  LocaleKeys.restorePurchasesSuccessToast,
                  'Purchases restored from your account.',
                )
              : AppLocale.trStatic(
                  LocaleKeys.noPreviousPurchasesFoundToast,
                  'No active purchases found on this account.',
                ),
        ),
      );
    } else if (res is Error<MembershipStateData>) {
      changeProps(manageStatus: res);
    }
  }
}
