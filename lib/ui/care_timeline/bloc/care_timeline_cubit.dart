import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/ui/care_timeline/sheets/dose_confirmation_sheet.dart';
import 'package:loving_brain/ui/care_timeline/sheets/optional_vaccine_sheet.dart';

import 'care_timeline_state.dart';

class CareTimelineCubit extends Cubit<CareTimelineState> {
  CareTimelineCubit() : super(const CareTimelineState());

  bool get canViewVaccination =>
      TodayLogRepo.instance.canCurrentCaregiverViewVaccination();

  bool get canViewPlans => TodayLogRepo.instance.canCurrentCaregiverViewPlans();

  Future<void> init({bool syncSchedule = true}) async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    final String childName =
        child?.childName?.trim() ??
        AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
    CarePartnerSnapshot? cached =
        state.snapshot ??
        CarePartnerRepo.instance.cachedSnapshotFor(childId: childId);
    if (cached != null && !canViewVaccination) {
      cached = cached.copyWith(
        careEvents: const <ChildCareEventModel>[],
        optionalVaccines: const <OptionalChildVaccineModel>[],
      );
    }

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
      final CarePartnerSnapshot effectiveSnap = canViewVaccination
          ? res.data
          : res.data.copyWith(
              careEvents: const <ChildCareEventModel>[],
              optionalVaccines: const <OptionalChildVaccineModel>[],
            );
      changeProps(snapshot: effectiveSnap, loadStatus: res);
      unawaited(
        CarePartnerAnalytics.instance.trackFirstMeaningfulActionIfEligible(
          actionType: 'care_plan_viewed',
        ),
      );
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
    if (isClosed) return;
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
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.careTimelineUpdatedToast,
            'Care timeline updated.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(actionStatus: res);
    }
  }

  /// Records clinic visit attendance only (Visit Attended).
  /// Never auto-marks any vaccine dose as given.
  Future<void> recordVisitAttendedOnly({
    required String careEventId,
    DateTime? attendedAt,
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareVisitAndDoses(
          childId: state.childId,
          stageId: careEventId,
          visitStatus: StageVisitStatus.attended,
          visitAttendedAt: attendedAt ?? DateTime.now(),
        );
    if (res is Data<bool>) {
      unawaited(
        CarePartnerAnalytics.instance.trackFollowUpVisitCompleted(
          source: 'parent_reported',
        ),
      );
      changeProps(snapshot: CarePartnerRepo.instance.cachedSnapshot);
    } else if (res is Error<bool>) {
      changeProps(actionStatus: res);
    }
  }

  /// Saves confirmed clinic visit attendance alongside per-dose statuses.
  Future<void> saveDoseOutcomes({
    required String stageId,
    required DoseConfirmationResult result,
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareVisitAndDoses(
          childId: state.childId,
          stageId: stageId,
          visitStatus: StageVisitStatus.attended,
          visitAttendedAt: result.visitAttendedAt,
          doseUpdates: result.doseStatusMap,
          doseGivenDates: result.doseGivenDates,
          clinicConfirmedFollowupAt: result.clinicConfirmedFollowupAt,
          clearFollowupDate: result.clearFollowupDate,
        );
    if (res is Data<bool>) {
      unawaited(
        CarePartnerAnalytics.instance.trackFollowUpVisitCompleted(
          source: 'parent_reported',
        ),
      );
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.visitDoseOutcomesSavedToast,
            'Visit & dose outcomes saved.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(actionStatus: res);
    }
  }

  /// Reschedules a visit, keeping clinic-confirmed follow-up date null unless entered.
  Future<void> rescheduleStage({
    required String careEventId,
    DateTime? confirmedFollowupDate,
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareVisitAndDoses(
          childId: state.childId,
          stageId: careEventId,
          visitStatus: StageVisitStatus.rescheduled,
          clinicConfirmedFollowupAt: confirmedFollowupDate,
          clearFollowupDate: confirmedFollowupDate == null,
        );
    if (res is Data<bool>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.visitRescheduledWithoutGuessworkToast,
            'Visit rescheduled without guesswork.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> addOptionalVaccine(OptionalVaccineDraft draft) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<OptionalChildVaccineModel> res = await CarePartnerRepo
        .instance
        .addOptionalVaccine(
          childId: state.childId,
          vaccineName: draft.vaccineName,
          doctorNote: draft.doctorNote,
          remindMe: draft.remindMe,
          reminderDate: draft.reminderDate,
        );
    if (res is Data<OptionalChildVaccineModel>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.optionalVaccineSavedSeparatelyToast,
            'Optional vaccine saved separately.',
          ),
        ),
      );
    } else if (res is Error<OptionalChildVaccineModel>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> toggleOptionalVaccineReminder({
    required String optionalVaccineId,
    required bool remindMe,
    DateTime? reminderDate,
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateOptionalVaccineReminder(
          childId: state.childId,
          optionalVaccineId: optionalVaccineId,
          remindMe: remindMe,
          reminderDate: reminderDate,
        );
    if (res is Data<bool>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: remindMe
              ? AppLocale.trStatic(
                  LocaleKeys.reminderTurnedOnToast,
                  'Reminder turned on.',
                )
              : AppLocale.trStatic(
                  LocaleKeys.reminderTurnedOffToast,
                  'Reminder turned off.',
                ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> markOptionalAddedToPreOpd(String optionalVaccineId) async {
    if (state.childId.isEmpty) {
      return;
    }
    await CarePartnerRepo.instance.markOptionalVaccineAddedToPreOpd(
      childId: state.childId,
      optionalVaccineId: optionalVaccineId,
    );
    changeProps(snapshot: CarePartnerRepo.instance.cachedSnapshot);
  }

  Future<void> deleteOptionalVaccine(String optionalVaccineId) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .deleteOptionalVaccine(
          childId: state.childId,
          optionalVaccineId: optionalVaccineId,
        );
    if (res is Data<bool>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.optionalVaccineRemovedToast,
            'Optional vaccine removed.',
          ),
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
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.personalCarePassActivatedToast,
            'Personal Care Pass activated.',
          ),
        ),
      );
    } else if (res is Error<CarePassModel>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> saveParentClinicVisit({
    String visitId = '',
    required String title,
    String visitType = 'opd',
    DateTime? dueAt,
    DateTime? bookedAt,
    DateTime? completedAt,
    DateTime? suggestedNextVisitAt,
    bool clearSuggestedNextVisitAt = false,
    String status = 'completed',
    String doctorAdvice = '',
    String notes = '',
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<ClinicVisitModel> res = await CarePartnerRepo.instance
        .saveParentClinicVisit(
          childId: state.childId,
          visitId: visitId,
          title: title,
          visitType: visitType,
          dueAt: dueAt,
          bookedAt: bookedAt,
          completedAt: completedAt,
          suggestedNextVisitAt: suggestedNextVisitAt,
          clearSuggestedNextVisitAt: clearSuggestedNextVisitAt,
          status: status,
          doctorAdvice: doctorAdvice,
          notes: notes,
        );
    if (res is Data<ClinicVisitModel>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.visitRecordSavedToast,
            'Visit record saved.',
          ),
        ),
      );
    } else if (res is Error<ClinicVisitModel>) {
      changeProps(actionStatus: res);
    }
  }

  Future<void> recordSingleDose({
    required String stageId,
    required String doseId,
    required VaccineDoseStatus status,
    DateTime? givenAt,
    DateTime? appointmentDate,
    String clinicName = '',
  }) async {
    if (state.childId.isEmpty) {
      return;
    }
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareVisitAndDoses(
          childId: state.childId,
          stageId: stageId,
          visitStatus: appointmentDate != null
              ? StageVisitStatus.booked
              : (status == VaccineDoseStatus.given
                    ? StageVisitStatus.attended
                    : null),
          visitAttendedAt: status == VaccineDoseStatus.given ? givenAt : null,
          confirmedAppointmentAt: appointmentDate,
          doseUpdates: <String, VaccineDoseStatus>{doseId: status},
          doseGivenDates: status == VaccineDoseStatus.given && givenAt != null
              ? <String, DateTime>{doseId: givenAt}
              : null,
          notes: clinicName.trim().isNotEmpty
              ? AppLocale.trStatic(
                  LocaleKeys.clinicNameColon,
                  'Clinic: ${clinicName.trim()}',
                  namedArgs: <String, String>{'clinicName': clinicName.trim()},
                )
              : '',
        );
    if (res is Data<bool>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        actionStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.vaccinationRecordUpdatedToast,
            'Vaccination record updated.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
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
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.couldNotOpenClinicBookingLink,
              'Could not open clinic booking link right now.',
            ),
          ),
        ),
      );
    }
  }
}
