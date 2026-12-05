import 'package:intl/intl.dart';
import 'package:loving_brain/model/care_partner_models.dart';

/// Safe, non-guilt UI copy for the 6 Vaccination & Routine Care states.
/// Rules:
/// - Never invent an exact appointment date when only an age window is known.
/// - Show an exact date ONLY when confirmedDate is explicitly set.
/// - Never use guilt-based wording (e.g., "You missed your child's vaccine").
class VaccinationReminderCopy {
  VaccinationReminderCopy._();

  static String titleForEvent({
    required ChildCareEventModel event,
    required String childName,
  }) {
    final String safeName = childName.trim().isNotEmpty
        ? childName.trim()
        : 'your child';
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
        return 'Care visit postponed — ready when you are';
      case CareEventStatus.unknown:
        return 'Did you complete this visit?';
      case CareEventStatus.completed:
        return '${event.displayLabel} completed';
    }
  }

  static String subtitleForEvent({
    required ChildCareEventModel event,
    ClinicPartnerModel? clinic,
  }) {
    final String clinicLine = clinic != null
        ? ' with ${clinic.name}'
        : '';
    switch (event.status) {
      case CareEventStatus.upcoming:
        return '${event.displayLabel} may be due around this stage$clinicLine.';
      case CareEventStatus.dueSoon:
        return '${event.displayLabel} may be due around this stage$clinicLine. '
            'Check your schedule or confirm when convenient.';
      case CareEventStatus.booked:
        if (event.confirmedDate != null) {
          final String formatted = DateFormat(
            'EEE, d MMM yyyy',
          ).format(event.confirmedDate!);
          return '${event.displayLabel}$clinicLine · Confirmed for $formatted.';
        }
        return '${event.displayLabel}$clinicLine. Add an exact date if you have one.';
      case CareEventStatus.postponed:
        return '${event.displayLabel} is saved for later$clinicLine so you will not lose track.';
      case CareEventStatus.unknown:
        return '${event.displayLabel} window has passed. Let us know if this visit happened, is postponed, or is not yet booked.';
      case CareEventStatus.completed:
        if (event.confirmedDate != null) {
          final String formatted = DateFormat(
            'd MMM yyyy',
          ).format(event.confirmedDate!);
          return 'Confirmed on $formatted$clinicLine.';
        }
        return 'Recorded in Care Timeline$clinicLine.';
    }
  }
}
