import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';

/// Safe, non-guilt UI copy for Visit + Dose states in the Vaccination Engine v3.
/// Rules:
/// - Never auto-mark a dose as given just because a clinic visit occurred.
/// - Never invent an exact appointment or catch-up date from age alone.
/// - Never use fear or guilt wording (e.g., "You missed your child's vaccine").
class VaccinationReminderCopy {
  VaccinationReminderCopy._();

  static String _stageLabel(ChildCareEventModel event) {
    return AppLocale.localizeCareStageLabel(
      event.resolvedStageId,
      event.displayLabel,
    );
  }

  static String _doseLabel(RoutineVaccineItemModel item) {
    return AppLocale.localizeVaccineName(item.doseId, item.displayName);
  }

  static String titleForEvent({
    required ChildCareEventModel event,
    required String childName,
  }) {
    final String safeName = childName.trim().isNotEmpty
        ? childName.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
    final String stageLabel = _stageLabel(event);

    if (event.isFullyDone) {
      return AppLocale.trStatic(
        LocaleKeys.vaccEventCompleted,
        '$stageLabel completed',
        namedArgs: <String, String>{'label': stageLabel},
      );
    }

    if (event.isPartiallyComplete) {
      final int openCount = event.openDoses.length;
      if (openCount == 1) {
        final String dose = _doseLabel(event.openDoses.first);
        return AppLocale.trStatic(
          LocaleKeys.vaccVisitAttendedOneOpen,
          'Visit attended · $dose open',
          namedArgs: <String, String>{'dose': dose},
        );
      }
      if (openCount > 1) {
        return AppLocale.trStatic(
          LocaleKeys.vaccVisitAttendedManyOpen,
          'Visit attended · $openCount doses still open',
          namedArgs: <String, String>{'count': '$openCount'},
        );
      }
      return AppLocale.trStatic(
        LocaleKeys.vaccVisitAttendedConfirm,
        'Visit attended · Confirm doses received',
      );
    }

    if (event.visitStatus == StageVisitStatus.booked) {
      final DateTime? appt = event.effectiveConfirmedAppointment;
      if (appt != null) {
        final String formatted = AppLocale.formatDate(appt, 'd MMM yyyy');
        return AppLocale.trStatic(
          LocaleKeys.vaccBookedForDate,
          'Booked for $formatted',
          namedArgs: <String, String>{'date': formatted},
        );
      }
      return AppLocale.trStatic(
        LocaleKeys.vaccVisitBookedForChild,
        'Visit booked for $safeName',
        namedArgs: <String, String>{'childName': safeName},
      );
    }

    if (event.visitStatus == StageVisitStatus.rescheduled ||
        event.status == CareEventStatus.postponed) {
      return AppLocale.trStatic(
        LocaleKeys.vaccRescheduledTitle,
        'Care visit rescheduled — ready when you are',
      );
    }

    if (event.needsPostVisitPrompt()) {
      return AppLocale.trStatic(
        LocaleKeys.vaccDidYouAttendQuestion,
        'Did you attend this clinic visit?',
      );
    }

    switch (event.status) {
      case CareEventStatus.upcoming:
        return AppLocale.trStatic(
          LocaleKeys.vaccRoutineCareComingUp,
          'Routine care is coming up around this stage',
        );
      case CareEventStatus.dueSoon:
        return AppLocale.trStatic(
          LocaleKeys.vaccNextVisitDueSoon,
          'Your next care visit may be due soon',
        );
      case CareEventStatus.booked:
        if (event.confirmedDate != null) {
          final String formatted = AppLocale.formatDate(
            event.confirmedDate!,
            'd MMM yyyy',
          );
          return AppLocale.trStatic(
            LocaleKeys.vaccBookedForDate,
            'Booked for $formatted',
            namedArgs: <String, String>{'date': formatted},
          );
        }
        return AppLocale.trStatic(
          LocaleKeys.vaccVisitBookedForChild,
          'Visit booked for $safeName',
          namedArgs: <String, String>{'childName': safeName},
        );
      case CareEventStatus.postponed:
        return AppLocale.trStatic(
          LocaleKeys.vaccRescheduledTitle,
          'Care visit rescheduled — ready when you are',
        );
      case CareEventStatus.unknown:
        return AppLocale.trStatic(
          LocaleKeys.vaccDidYouAttendQuestion,
          'Did you attend this clinic visit?',
        );
      case CareEventStatus.completed:
        final String stageLabel = _stageLabel(event);
        return AppLocale.trStatic(
          LocaleKeys.vaccEventCompleted,
          '$stageLabel completed',
          namedArgs: <String, String>{'label': stageLabel},
        );
    }
  }

  static String subtitleForEvent({
    required ChildCareEventModel event,
    ClinicPartnerModel? clinic,
  }) {
    final String stageLabel = _stageLabel(event);
    final String clinicLine = clinic != null
        ? AppLocale.trStatic(
            LocaleKeys.vaccWithClinic,
            ' with ${clinic.name}',
            namedArgs: <String, String>{'clinic': clinic.name},
          )
        : '';

    if (event.isFullyDone) {
      final DateTime? doneDate = event.visitAttendedAt ?? event.confirmedDate;
      if (doneDate != null) {
        final String formatted = AppLocale.formatDate(doneDate, 'd MMM yyyy');
        return AppLocale.trStatic(
          LocaleKeys.vaccAllDosesRecordedDate,
          'All expected doses recorded on $formatted$clinicLine.',
          namedArgs: <String, String>{'date': formatted, 'clinic': clinicLine},
        );
      }
      return AppLocale.trStatic(
        LocaleKeys.vaccAllDosesRecordedTimeline,
        'All routine doses recorded in Care Timeline$clinicLine.',
        namedArgs: <String, String>{'clinic': clinicLine},
      );
    }

    if (event.isPartiallyComplete) {
      final List<String> openNames = event.openDoses.map(_doseLabel).toList();
      final String doseList = openNames.isNotEmpty
          ? AppLocale.trStatic(
              LocaleKeys.vaccOpenDeferredList,
              'Open / deferred: ${openNames.join(', ')}.',
              namedArgs: <String, String>{'doses': openNames.join(', ')},
            )
          : AppLocale.trStatic(
              LocaleKeys.vaccConfirmEachRoutineDose,
              'Confirm each routine dose given during your clinic visit.',
            );
      if (event.clinicConfirmedFollowupAt != null) {
        final String followup = AppLocale.formatDate(
          event.clinicConfirmedFollowupAt!,
          'd MMM yyyy',
        );
        return AppLocale.trStatic(
          LocaleKeys.vaccFollowUpWithClinic,
          '$doseList Clinic-confirmed follow-up: $followup.',
          namedArgs: <String, String>{
            'doseList': doseList,
            'followup': followup,
          },
        );
      }
      return AppLocale.trStatic(
        LocaleKeys.vaccConfirmTimingWithPeds,
        '$doseList Confirm next timing with your pediatrician$clinicLine.',
        namedArgs: <String, String>{'doseList': doseList, 'clinic': clinicLine},
      );
    }

    if (event.visitStatus == StageVisitStatus.booked) {
      final DateTime? appt = event.effectiveConfirmedAppointment;
      if (appt != null) {
        final String formatted = AppLocale.formatDate(appt, 'EEE, d MMM yyyy');
        return AppLocale.trStatic(
          LocaleKeys.vaccBookedConfirmedSub,
          '$stageLabel$clinicLine · Confirmed for $formatted.',
          namedArgs: <String, String>{
            'label': stageLabel,
            'clinic': clinicLine,
            'date': formatted,
          },
        );
      }
      return AppLocale.trStatic(
        LocaleKeys.vaccBookedAddDateSub,
        '$stageLabel$clinicLine. Add an exact date if you have one.',
        namedArgs: <String, String>{'label': stageLabel, 'clinic': clinicLine},
      );
    }

    if (event.visitStatus == StageVisitStatus.rescheduled ||
        event.status == CareEventStatus.postponed) {
      if (event.clinicConfirmedFollowupAt != null) {
        final String followup = AppLocale.formatDate(
          event.clinicConfirmedFollowupAt!,
          'd MMM yyyy',
        );
        return AppLocale.trStatic(
          LocaleKeys.vaccRescheduledFollowupSub,
          '$stageLabel follow-up confirmed for $followup$clinicLine.',
          namedArgs: <String, String>{
            'label': stageLabel,
            'followup': followup,
            'clinic': clinicLine,
          },
        );
      }
      return AppLocale.trStatic(
        LocaleKeys.vaccSavedForLaterSub,
        '$stageLabel is saved for later$clinicLine. Enter a follow-up date once confirmed by your clinic.',
        namedArgs: <String, String>{'label': stageLabel, 'clinic': clinicLine},
      );
    }

    if (event.needsPostVisitPrompt()) {
      return AppLocale.trStatic(
        LocaleKeys.vaccWindowPassedSub,
        '$stageLabel window has passed. Let us know if you attended so you can record which doses were given or deferred.',
        namedArgs: <String, String>{'label': stageLabel},
      );
    }

    switch (event.status) {
      case CareEventStatus.upcoming:
        return AppLocale.trStatic(
          LocaleKeys.vaccMayBeDueSub,
          '$stageLabel may be due around this stage$clinicLine.',
          namedArgs: <String, String>{
            'label': stageLabel,
            'clinic': clinicLine,
          },
        );
      case CareEventStatus.dueSoon:
        return AppLocale.trStatic(
          LocaleKeys.vaccMayBeDueCheckSub,
          '$stageLabel may be due around this stage$clinicLine. Check your schedule or confirm when convenient.',
          namedArgs: <String, String>{
            'label': stageLabel,
            'clinic': clinicLine,
          },
        );
      case CareEventStatus.booked:
      case CareEventStatus.postponed:
      case CareEventStatus.unknown:
      case CareEventStatus.completed:
        return '$stageLabel$clinicLine.';
    }
  }
}
