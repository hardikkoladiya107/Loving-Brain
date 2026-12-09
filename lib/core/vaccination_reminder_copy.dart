import 'package:intl/intl.dart';
import 'package:loving_brain/model/care_partner_models.dart';

/// Safe, non-guilt UI copy for Visit + Dose states in the Vaccination Engine v3.
/// Rules:
/// - Never auto-mark a dose as given just because a clinic visit occurred.
/// - Never invent an exact appointment or catch-up date from age alone.
/// - Never use fear or guilt wording (e.g., "You missed your child's vaccine").
class VaccinationReminderCopy {
  VaccinationReminderCopy._();

  static String titleForEvent({
    required ChildCareEventModel event,
    required String childName,
  }) {
    final String safeName = childName.trim().isNotEmpty
        ? childName.trim()
        : 'your child';

    if (event.isFullyDone) {
      return '${event.displayLabel} completed';
    }

    if (event.isPartiallyComplete) {
      final int openCount = event.openDoses.length;
      if (openCount == 1) {
        return 'Visit attended · ${event.openDoses.first.displayName} open';
      }
      if (openCount > 1) {
        return 'Visit attended · $openCount doses still open';
      }
      return 'Visit attended · Confirm doses received';
    }

    if (event.visitStatus == StageVisitStatus.booked) {
      final DateTime? appt = event.effectiveConfirmedAppointment;
      if (appt != null) {
        final String formatted = DateFormat('d MMM yyyy').format(appt);
        return 'Booked for $formatted';
      }
      return 'Visit booked for $safeName';
    }

    if (event.visitStatus == StageVisitStatus.rescheduled ||
        event.status == CareEventStatus.postponed) {
      return 'Care visit rescheduled — ready when you are';
    }

    if (event.needsPostVisitPrompt()) {
      return 'Did you attend this clinic visit?';
    }

    switch (event.status) {
      case CareEventStatus.upcoming:
        return 'Routine care is coming up around this stage';
      case CareEventStatus.dueSoon:
        return 'Your next care visit may be due soon';
      case CareEventStatus.booked:
        if (event.confirmedDate != null) {
          final String formatted = DateFormat(
            'd MMM yyyy',
          ).format(event.confirmedDate!);
          return 'Booked for $formatted';
        }
        return 'Visit booked for $safeName';
      case CareEventStatus.postponed:
        return 'Care visit rescheduled — ready when you are';
      case CareEventStatus.unknown:
        return 'Did you attend this clinic visit?';
      case CareEventStatus.completed:
        return '${event.displayLabel} completed';
    }
  }

  static String subtitleForEvent({
    required ChildCareEventModel event,
    ClinicPartnerModel? clinic,
  }) {
    final String clinicLine = clinic != null ? ' with ${clinic.name}' : '';

    if (event.isFullyDone) {
      final DateTime? doneDate = event.visitAttendedAt ?? event.confirmedDate;
      if (doneDate != null) {
        final String formatted = DateFormat('d MMM yyyy').format(doneDate);
        return 'All expected doses recorded on $formatted$clinicLine.';
      }
      return 'All routine doses recorded in Care Timeline$clinicLine.';
    }

    if (event.isPartiallyComplete) {
      final List<String> openNames = event.openDoses
          .map((RoutineVaccineItemModel item) => item.displayName)
          .toList();
      final String doseList = openNames.isNotEmpty
          ? 'Open / deferred: ${openNames.join(', ')}.'
          : 'Confirm each routine dose given during your clinic visit.';
      if (event.clinicConfirmedFollowupAt != null) {
        final String followup = DateFormat(
          'd MMM yyyy',
        ).format(event.clinicConfirmedFollowupAt!);
        return '$doseList Clinic-confirmed follow-up: $followup.';
      }
      return '$doseList Confirm next timing with your pediatrician$clinicLine.';
    }

    if (event.visitStatus == StageVisitStatus.booked) {
      final DateTime? appt = event.effectiveConfirmedAppointment;
      if (appt != null) {
        final String formatted = DateFormat('EEE, d MMM yyyy').format(appt);
        return '${event.displayLabel}$clinicLine · Confirmed for $formatted.';
      }
      return '${event.displayLabel}$clinicLine. Add an exact date if you have one.';
    }

    if (event.visitStatus == StageVisitStatus.rescheduled ||
        event.status == CareEventStatus.postponed) {
      if (event.clinicConfirmedFollowupAt != null) {
        final String followup = DateFormat(
          'd MMM yyyy',
        ).format(event.clinicConfirmedFollowupAt!);
        return '${event.displayLabel} follow-up confirmed for $followup$clinicLine.';
      }
      return '${event.displayLabel} is saved for later$clinicLine. Enter a follow-up date once confirmed by your clinic.';
    }

    if (event.needsPostVisitPrompt()) {
      return '${event.displayLabel} window has passed. Let us know if you attended so you can record which doses were given or deferred.';
    }

    switch (event.status) {
      case CareEventStatus.upcoming:
        return '${event.displayLabel} may be due around this stage$clinicLine.';
      case CareEventStatus.dueSoon:
        return '${event.displayLabel} may be due around this stage$clinicLine. '
            'Check your schedule or confirm when convenient.';
      case CareEventStatus.booked:
      case CareEventStatus.postponed:
      case CareEventStatus.unknown:
      case CareEventStatus.completed:
        return '${event.displayLabel}$clinicLine.';
    }
  }
}
