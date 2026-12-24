import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';

/// Child age helpers used by Help flow, Smart Moment, and onboarding.
///
/// Prefer DOB via [ageInMonthsFromDob]; [resolvedAgeInMonths] falls back to
/// legacy `child_age` text bands for existing users.
class AgeUtils {
  AgeUtils._();

  static int? ageInMonthsFromDob(DateTime? dob) {
    if (dob == null) {
      return null;
    }
    final DateTime now = DateTime.now();
    if (dob.isAfter(now)) {
      return null;
    }
    int months = (now.year - dob.year) * 12 + (now.month - dob.month);
    if (now.day < dob.day) {
      months -= 1;
    }
    return months < 0 ? 0 : months;
  }

  static int ageInMonthsFromLegacyText(String legacyAgeText) {
    final String normalized = legacyAgeText.trim().toLowerCase();
    if (normalized.contains('0-3') || normalized.contains('0 - 3')) {
      return 18;
    }
    if (normalized.contains('3-6') || normalized.contains('3 - 6')) {
      return 54;
    }
    if (normalized.contains('6-9') || normalized.contains('6 - 9')) {
      return 90;
    }
    if (normalized.contains('9-12') || normalized.contains('9 - 12')) {
      return 10;
    }
    if (normalized.contains('infant') || normalized.contains('newborn')) {
      return 6;
    }
    if (normalized.contains('toddler')) {
      return 24;
    }
    return 0;
  }

  static int resolvedAgeInMonths({
    required DateTime? dob,
    required String legacyAgeText,
  }) {
    final int? fromDob = ageInMonthsFromDob(dob);
    if (fromDob != null) {
      return fromDob;
    }
    return ageInMonthsFromLegacyText(legacyAgeText);
  }

  static String ageLabelFromMonths(int ageInMonths) {
    if (ageInMonths <= 0) {
      return '';
    }
    if (ageInMonths < 24) {
      return AppLocale.trStatic(
        LocaleKeys.ageMonthsLabel,
        '$ageInMonths months',
        namedArgs: <String, String>{'months': '$ageInMonths'},
      );
    }
    final int years = ageInMonths ~/ 12;
    final int remainingMonths = ageInMonths % 12;
    if (remainingMonths == 0) {
      return AppLocale.trStatic(
        LocaleKeys.ageYearsLabel,
        '$years years',
        namedArgs: <String, String>{'years': '$years'},
      );
    }
    return AppLocale.trStatic(
      LocaleKeys.ageYearsMonthsLabel,
      '$years years $remainingMonths months',
      namedArgs: <String, String>{
        'years': '$years',
        'months': '$remainingMonths',
      },
    );
  }

  /// Human-readable child age subtitle for Phase B hubs (e.g. "8 months old", "2 years old").
  static String childAgeSubtitle(ChildModel? child) {
    if (child == null) {
      return '';
    }
    final int months = resolvedAgeInMonths(
      dob: child.childDob ?? child.expectedDueDate,
      legacyAgeText: child.childAge ?? '',
    );
    if (months <= 0) {
      return '';
    }
    if (months == 1) {
      return AppLocale.trStatic(LocaleKeys.ageOneMonthOld, '1 month old');
    }
    if (months < 24) {
      return AppLocale.trStatic(
        LocaleKeys.ageMonthsOld,
        '$months months old',
        namedArgs: <String, String>{'months': '$months'},
      );
    }
    final int years = months ~/ 12;
    return years == 1
        ? AppLocale.trStatic(LocaleKeys.ageOneYearOld, '1 year old')
        : AppLocale.trStatic(
            LocaleKeys.ageYearsOld,
            '$years years old',
            namedArgs: <String, String>{'years': '$years'},
          );
  }
}
