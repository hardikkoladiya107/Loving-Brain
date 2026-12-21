import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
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

  void init() {
    final MembershipStateData data = MembershipRepo.instance.loadState();
    final CarePartnerSnapshot? snap = CarePartnerRepo.instance.cachedSnapshot;
    changeProps(
      membership: data,
      carePartnerSnapshot: snap,
      config: PilotConfigRepo.instance.activeConfig,
      loadStatus: const ApiResultStatus.data(data: true),
    );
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
    return sponsorName.isEmpty ? 'Partner Clinic' : sponsorName;
  }

  Future<bool> completeCheckout(CheckoutItemKind kind) async {
    changeProps(checkoutStatus: const ApiResultStatus.loading());
    final ApiResultStatus<MembershipStateData> result = await MembershipRepo
        .instance
        .completePurchase(kind: kind, config: state.config);
    if (result is Data<MembershipStateData>) {
      changeProps(
        membership: result.data,
        checkoutStatus: const ApiResultStatus.data(data: 'Payment confirmed.'),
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
      manageStatus: const ApiResultStatus.data(
        data: 'Auto-renewal turned off. Plus stays active until period end.',
      ),
    );
  }
}
