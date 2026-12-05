import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/pre_opd_formatter.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';

import 'pre_opd_brief_state.dart';

class PreOpdBriefCubit extends Cubit<PreOpdBriefState> {
  PreOpdBriefCubit() : super(const PreOpdBriefState());

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId = child?.reference?.id ?? '';
    final String childName = child?.childName?.trim() ?? 'your child';

    changeProps(
      childId: childId,
      childName: childName,
      loadStatus: const ApiResultStatus.loading(),
    );

    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.preOpdStarted,
      parameters: <String, Object>{'child_id': childId},
    );

    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    final CarePartnerSnapshot? snap = res is Data<CarePartnerSnapshot>
        ? res.data
        : CarePartnerRepo.instance.cachedSnapshot;

    final PreOpdBriefModel? latest =
        (snap != null && snap.preOpdBriefs.isNotEmpty)
        ? snap.preOpdBriefs.first
        : null;

    changeProps(
      childId: childId,
      childName: childName,
      sleepObservation: latest?.sleepObservation ?? '',
      feedingObservation: latest?.feedingRoutineObservation ?? '',
      topQuestion: latest?.topQuestion ?? '',
      savedBrief: latest,
      snapshot: snap,
      loadStatus: res is Error<CarePartnerSnapshot> && snap == null
          ? res
          : const ApiResultStatus.data(data: true),
    );
  }

  void reset() {
    emit(const PreOpdBriefState());
  }

  void changeProps({
    String? childId,
    String? childName,
    String? sleepObservation,
    String? feedingObservation,
    String? topQuestion,
    String? formError,
    PreOpdBriefModel? savedBrief,
    CarePartnerSnapshot? snapshot,
    ApiResultStatus? loadStatus,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        childId: childId ?? state.childId,
        childName: childName ?? state.childName,
        sleepObservation: sleepObservation ?? state.sleepObservation,
        feedingObservation: feedingObservation ?? state.feedingObservation,
        topQuestion: topQuestion ?? state.topQuestion,
        formError: formError ?? state.formError,
        savedBrief: savedBrief ?? state.savedBrief,
        snapshot: snapshot ?? state.snapshot,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void updateSleep(String value) =>
      changeProps(sleepObservation: value, formError: '');

  void updateFeeding(String value) =>
      changeProps(feedingObservation: value, formError: '');

  void updateTopQuestion(String value) =>
      changeProps(topQuestion: value, formError: '');

  Future<void> generateAndSaveBrief() async {
    if (state.sleepObservation.trim().isEmpty &&
        state.feedingObservation.trim().isEmpty &&
        state.topQuestion.trim().isEmpty) {
      changeProps(
        formError: 'Add at least one short observation or question first.',
      );
      return;
    }

    changeProps(formError: '', saveStatus: const ApiResultStatus.loading());

    final PreOpdSummaryOutput formatted = PreOpdFormatter.build(
      childName: state.childName,
      sleepObservation: state.sleepObservation,
      feedingRoutineObservation: state.feedingObservation,
      topQuestion: state.topQuestion,
    );

    String uid = preferences.getUserModel()?.uid ?? '';
    if (uid.isEmpty && Firebase.apps.isNotEmpty) {
      uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    }
    final PreOpdBriefModel draft = PreOpdBriefModel(
      briefId: state.savedBrief?.briefId ?? '',
      familyId: uid,
      childId: state.childId,
      clinicPartnerId: state.snapshot?.clinicPartner?.clinicPartnerId,
      sleepObservation: state.sleepObservation.trim(),
      feedingRoutineObservation: state.feedingObservation.trim(),
      topQuestion: state.topQuestion.trim(),
      bullets: formatted.bullets,
      summaryText: formatted.summaryText,
      createdAt: DateTime.now(),
    );

    final ApiResultStatus<PreOpdBriefModel> res = await CarePartnerRepo.instance
        .savePreOpdBrief(draft);
    if (res is Data<PreOpdBriefModel>) {
      changeProps(
        savedBrief: res.data,
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        saveStatus: const ApiResultStatus.data(
          data: 'Pre-OPD summary saved for your visit.',
        ),
      );
    } else if (res is Error<PreOpdBriefModel>) {
      changeProps(saveStatus: res);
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
        saveStatus: ApiResultStatus.error(
          error: Exception('Could not open clinic booking link right now.'),
        ),
      );
    }
  }
}
