import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';

import 'care_timeline_state.dart';

class CareTimelineCubit extends Cubit<CareTimelineState> {
  CareTimelineCubit() : super(const CareTimelineState());

  Future<void> init({bool syncSchedule = true}) async {
    final ChildModel? child = preferences.getChildModel();
    final String childId = child?.reference?.id ?? '';
    final String childName = child?.childName?.trim() ?? 'your child';
    final CarePartnerSnapshot? cached =
        state.snapshot ??
        CarePartnerRepo.instance.cachedSnapshotFor(childId: childId);

    changeProps(
      childId: childId,
      childName: childName,
      snapshot: cached,
      loadStatus: const ApiResultStatus.loading(),
    );

    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: syncSchedule);
    if (res is Data<CarePartnerSnapshot>) {
      changeProps(snapshot: res.data, loadStatus: res);
      if (res.data.isLinkedToClinic) {
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.carePartnerCardOpened,
          parameters: <String, Object>{
            'clinic_partner_id': res.data.clinicPartner!.clinicPartnerId,
          },
        );
      }
      if (res.data.carePass.effectiveStatus() == CarePassStatus.expiringSoon) {
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.passExpiryBannerViewed,
        );
      }
    } else if (res is Error<CarePartnerSnapshot>) {
      changeProps(loadStatus: res);
    }
  }

  void reset() {
    emit(const CareTimelineState());
  }

  void changeProps({
    String? childId,
    String? childName,
    CarePartnerSnapshot? snapshot,
    ApiResultStatus? loadStatus,
    ApiResultStatus? actionStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        childId: childId ?? state.childId,
        childName: childName ?? state.childName,
        snapshot: snapshot ?? state.snapshot,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        actionStatus: actionStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> updateEventStatus({
    required String careEventId,
    required CareEventStatus status,
    DateTime? confirmedDate,
    String notes = '',
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareEventStatus(
          childId: state.childId,
          careEventId: careEventId,
          status: status,
          confirmedDate: confirmedDate,
          notes: notes,
        );
    if (res is Data<bool>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: const ApiResultStatus.data(
          data: 'Care timeline updated.',
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> renewWithPersonalPass() async {
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<CarePassModel> res = await CarePartnerRepo.instance
        .activatePersonalCarePass();
    if (res is Data<CarePassModel>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: const ApiResultStatus.data(
          data: 'Personal Care Pass activated.',
        ),
      );
    } else if (res is Error<CarePassModel>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> openClinicBooking() async {
    final ClinicPartnerModel? clinic = state.snapshot?.clinicPartner;
    if (clinic == null) {
      return;
    }
    final bool launched = await CarePartnerRepo.instance.launchClinicBooking(
      clinic,
    );
    if (!launched) {
      changeProps(
        actionStatus: ApiResultStatus.error(
          error: Exception('Could not open clinic booking link right now.'),
        ),
      );
    }
  }
}
