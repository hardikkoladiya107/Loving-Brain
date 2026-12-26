import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/preferances.dart';

class AppLanguageOption {
  const AppLanguageOption({
    required this.code,
    required this.canonicalName,
    required this.nativeLabel,
    required this.englishSubtitle,
    required this.locale,
  });

  final String code;
  final String canonicalName;
  final String nativeLabel;
  final String englishSubtitle;
  final Locale locale;
}

/// Canonical multilingual support for English, Malayalam, Hindi, and Tamil.
class AppLocale {
  AppLocale._();

  static const String selectedLanguagePrefKey = 'selected_language_code_v2';

  static const List<AppLanguageOption> supportedOptions = <AppLanguageOption>[
    AppLanguageOption(
      code: 'en',
      canonicalName: 'English',
      nativeLabel: 'English',
      englishSubtitle: '',
      locale: Locale('en'),
    ),
    AppLanguageOption(
      code: 'ml',
      canonicalName: 'Malayalam',
      nativeLabel: 'മലയാളം',
      englishSubtitle: 'Malayalam',
      locale: Locale('ml'),
    ),
    AppLanguageOption(
      code: 'hi',
      canonicalName: 'Hindi',
      nativeLabel: 'हिन्दी',
      englishSubtitle: 'Hindi',
      locale: Locale('hi'),
    ),
    AppLanguageOption(
      code: 'ta',
      canonicalName: 'Tamil',
      nativeLabel: 'தமிழ்',
      englishSubtitle: 'Tamil',
      locale: Locale('ta'),
    ),
  ];

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ml'),
    Locale('hi'),
    Locale('ta'),
  ];

  static AppLanguageOption optionFor(String? rawLanguage) {
    final String clean = (rawLanguage ?? '').trim().toLowerCase();
    for (final AppLanguageOption option in supportedOptions) {
      if (clean == option.code ||
          clean == option.canonicalName.toLowerCase() ||
          clean == option.nativeLabel.toLowerCase()) {
        return option;
      }
    }
    return supportedOptions.first;
  }

  static bool isSupported(String? rawLanguage) {
    final String clean = (rawLanguage ?? '').trim().toLowerCase();
    if (clean.isEmpty) {
      return false;
    }
    for (final AppLanguageOption option in supportedOptions) {
      if (clean == option.code ||
          clean == option.canonicalName.toLowerCase() ||
          clean == option.nativeLabel.toLowerCase()) {
        return true;
      }
    }
    return false;
  }

  static String savedCanonicalLanguage() {
    final String savedCode =
        preferences.getString(selectedLanguagePrefKey) ?? '';
    if (isSupported(savedCode)) {
      return optionFor(savedCode).canonicalName;
    }
    final String userLang = preferences.getUserModel()?.preferredLanguage ?? '';
    if (isSupported(userLang)) {
      return optionFor(userLang).canonicalName;
    }
    return 'English';
  }

  static AppLanguageOption currentOption(BuildContext context) {
    final String savedCode =
        preferences.getString(selectedLanguagePrefKey) ?? '';
    if (isSupported(savedCode)) {
      return optionFor(savedCode);
    }
    try {
      final Locale current = context.locale;
      return optionFor(current.languageCode);
    } catch (_) {
      return optionFor(savedCanonicalLanguage());
    }
  }

  static Future<AppLanguageOption> apply(
    BuildContext context,
    String rawLanguage,
  ) async {
    final AppLanguageOption option = optionFor(rawLanguage);
    await preferences.putString(selectedLanguagePrefKey, option.code);
    await preferences.putString('locale', option.code);
    try {
      if (context.mounted && EasyLocalization.of(context) != null) {
        await context.setLocale(option.locale);
      }
    } catch (_) {
      // Safe no-op in isolated widget tests without EasyLocalization wrapper.
    }
    return option;
  }

  static Future<void> syncFromUserIfUnset(
    BuildContext context,
    String? userPreferredLanguage,
  ) async {
    final String savedCode =
        preferences.getString(selectedLanguagePrefKey) ?? '';
    if (isSupported(savedCode)) {
      return;
    }
    if (!isSupported(userPreferredLanguage)) {
      return;
    }
    await apply(context, userPreferredLanguage!);
  }

  static String normalizeLanguageCode(String? rawLanguage) {
    return optionFor(rawLanguage).code;
  }

  /// Resolves a localized string via EasyLocalization when mounted, falling
  /// back cleanly to [englishFallback] in isolated tests or missing keys.
  static String tr(
    BuildContext context,
    String key,
    String englishFallback, {
    Map<String, String>? namedArgs,
  }) {
    try {
      if (EasyLocalization.of(context) != null &&
          trExists(key, context: context)) {
        final String translated = key.tr(
          context: context,
          namedArgs: namedArgs,
        );
        if (translated != key) {
          return translated;
        }
      }
    } catch (_) {}
    return trStatic(key, englishFallback, namedArgs: namedArgs);
  }

  static String localizeLanguageName(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'english':
      case 'en':
        return tr(context, LocaleKeys.languageEnglish, 'English');
      case 'malayalam':
      case 'ml':
        return tr(context, LocaleKeys.languageMalayalam, 'Malayalam');
      case 'hindi':
      case 'hi':
        return tr(context, LocaleKeys.languageHindi, 'Hindi');
      case 'tamil':
      case 'ta':
        return tr(context, LocaleKeys.languageTamil, 'Tamil');
      case 'spanish':
      case 'es':
        return tr(context, LocaleKeys.languageSpanish, 'Spanish');
      default:
        return raw;
    }
  }

  /// Localizes canonical guide role titles using active locale keys.
  static String localizeGuideTitleText(String guideId, String rawTitle) {
    final String cleanTitle = rawTitle.trim();
    if (guideId == 'expert_lactation_ananya' ||
        cleanTitle == 'Certified Lactation & Newborn Feeding Specialist') {
      return trStatic(LocaleKeys.specialistTitleAnanya, rawTitle);
    }
    if (guideId == 'expert_sleep_elena' ||
        guideId == 'guide_elena_01' ||
        cleanTitle == 'Pediatric Sleep & Routine Specialist') {
      return trStatic(LocaleKeys.specialistTitleElena, rawTitle);
    }
    if (guideId == 'expert_coach_priya' ||
        cleanTitle == 'Certified Parent Coach & Co-Regulation Mentor') {
      return trStatic(LocaleKeys.specialistTitlePriya, rawTitle);
    }
    if (guideId == 'guide_marcus_02' ||
        cleanTitle == 'Toddler Behaviour & Emotional Regulation Specialist') {
      return trStatic(LocaleKeys.specialistTitleMarcus, rawTitle);
    }
    if (guideId == 'guide_priya_03' ||
        cleanTitle == 'Family Rhythms & Co-Parenting Mentor') {
      return trStatic(LocaleKeys.guideTitlePriyaCoParenting, rawTitle);
    }
    if (cleanTitle == 'Parenting Guide') {
      return trStatic(LocaleKeys.parentingGuideRole, rawTitle);
    }
    return rawTitle;
  }

  /// Localizes canonical guide biography text using active locale keys.
  static String localizeGuideBioText(String guideId, String rawBio) {
    final String cleanBio = rawBio.trim();
    if (guideId == 'expert_lactation_ananya') {
      return trStatic(LocaleKeys.specialistBioAnanya, rawBio);
    }
    if (guideId == 'expert_sleep_elena') {
      return trStatic(LocaleKeys.specialistBioElena, rawBio);
    }
    if (guideId == 'expert_coach_priya') {
      return trStatic(LocaleKeys.specialistBioPriya, rawBio);
    }
    if (cleanBio.contains('chronic sleep fragmentation')) {
      return trStatic(LocaleKeys.guideBioElenaDefault, rawBio);
    }
    if (guideId == 'guide_marcus_02' ||
        cleanBio.contains('root triggers behind big emotional meltdowns')) {
      return trStatic(LocaleKeys.specialistBioMarcus, rawBio);
    }
    if (guideId == 'guide_priya_03' ||
        cleanBio.contains('unified rhythm alignment')) {
      return trStatic(LocaleKeys.guideBioPriyaCoParenting, rawBio);
    }
    return rawBio;
  }

  static String localizeRelationship(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'mother':
      case 'mom':
        return tr(context, LocaleKeys.roleMother, 'Mother');
      case 'father':
      case 'dad':
        return tr(context, LocaleKeys.roleFather, 'Father');
      case 'partner':
        return tr(context, LocaleKeys.rolePartner, 'Partner');
      case 'co-parent':
      case 'coparent':
      case 'co parent':
        return tr(context, LocaleKeys.roleCoParent, 'Co-Parent');
      case 'grandparent':
        return tr(context, LocaleKeys.roleGrandparent, 'Grandparent');
      case 'nanny':
      case 'babysitter':
        return tr(context, LocaleKeys.roleNanny, 'Nanny');
      case 'caregiver':
        return tr(context, LocaleKeys.roleCaregiver, 'Caregiver');
      case 'other':
        return tr(context, LocaleKeys.otherLabel, 'Other');
      default:
        return raw;
    }
  }

  static String localizeGender(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'boy':
      case 'male':
        return tr(context, LocaleKeys.genderBoy, 'Boy');
      case 'girl':
      case 'female':
        return tr(context, LocaleKeys.genderGirl, 'Girl');
      case 'non-binary':
      case 'nonbinary':
        return tr(context, LocaleKeys.genderNonBinary, 'Non-binary');
      case 'prefer not to say':
        return tr(
          context,
          LocaleKeys.genderPreferNotToSay,
          'Prefer not to say',
        );
      case 'other':
        return tr(context, LocaleKeys.otherLabel, 'Other');
      default:
        return raw;
    }
  }

  static String localizeConcern(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'sleep':
        return tr(context, LocaleKeys.sleepTitle, 'Sleep');
      case 'tantrums':
        return tr(context, LocaleKeys.concernTantrumsTitle, 'Tantrums');
      case 'routine':
        return tr(context, LocaleKeys.concernRoutineLabel, 'Routine');
      case 'parenting stress':
        return tr(
          context,
          LocaleKeys.concernParentingStressLabel,
          'Parenting stress',
        );
      case 'feeding':
      case 'eating':
        return tr(context, LocaleKeys.feedingTitle, 'Feeding');
      case 'behaviour':
      case 'behavior':
        return tr(context, LocaleKeys.behaviourTitle, 'Behaviour');
      case 'co-parenting':
        return tr(context, LocaleKeys.supportAreaCoParenting, 'Co-parenting');
      case 'parental confidence':
        return tr(
          context,
          LocaleKeys.supportAreaParentalConfidence,
          'Parental confidence',
        );
      case 'parent wellbeing':
        return tr(
          context,
          LocaleKeys.supportAreaParentWellbeing,
          'Parent Wellbeing',
        );
      case 'general parenting':
        return tr(
          context,
          LocaleKeys.supportAreaGeneralParenting,
          'General Parenting',
        );
      case 'lactation':
        return tr(context, LocaleKeys.categoryLactation, 'Lactation');
      case 'sleep & routine':
        return tr(context, LocaleKeys.categorySleepRoutine, 'Sleep & Routine');
      case 'parent coach':
        return tr(context, LocaleKeys.parentCoachLabel, 'Parent Coach');
      default:
        return raw;
    }
  }

  static String localizeConcernsList(
    BuildContext context,
    Iterable<String> rawList,
  ) {
    return rawList
        .map((String item) => localizeConcern(context, item))
        .where((String s) => s.trim().isNotEmpty)
        .join(', ');
  }

  static String localizeSleepConfidence(BuildContext context, String raw) {
    final String lower = raw.trim().toLowerCase();
    if (lower == 'low' || lower == 'confidence: low') {
      return lower.startsWith('confidence')
          ? tr(context, LocaleKeys.confidenceLowBadge, 'Confidence: low')
          : tr(context, LocaleKeys.confidenceLowWord, 'Low');
    }
    if (lower == 'moderate' || lower == 'confidence: moderate') {
      return lower.startsWith('confidence')
          ? tr(
              context,
              LocaleKeys.confidenceModerateBadge,
              'Confidence: moderate',
            )
          : tr(context, LocaleKeys.confidenceModerateWord, 'Moderate');
    }
    if (lower == 'high' || lower == 'confidence: high') {
      return lower.startsWith('confidence')
          ? tr(context, LocaleKeys.confidenceHighBadge, 'Confidence: high')
          : tr(context, LocaleKeys.confidenceHighWord, 'High');
    }
    return raw;
  }

  static String localizeCohortStatus(BuildContext context, String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty || clean.toLowerCase() == 'schedule to be confirmed') {
      return tr(
        context,
        LocaleKeys.scheduleToBeConfirmed,
        'Schedule to be confirmed',
      );
    }
    return clean;
  }

  static String localizeReplyWindow(BuildContext context, String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty || clean.toLowerCase() == 'one working day') {
      return tr(context, LocaleKeys.oneWorkingDayLabel, 'One working day');
    }
    return clean;
  }

  static String localizeReviewerNote(BuildContext context, String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty ||
        clean.toLowerCase() == 'clinical review details · pending') {
      return tr(
        context,
        LocaleKeys.clinicalReviewDetailsPending,
        'Clinical review details · pending',
      );
    }
    return clean;
  }

  static String localizeDurationHoursMinutes(int hours, int mins) {
    return trStatic(
      LocaleKeys.hoursMinutesShort,
      '${hours}h ${mins}m',
      namedArgs: <String, String>{'hours': '$hours', 'mins': '$mins'},
    );
  }

  static String localizeDurationMinutes(int mins) {
    return trStatic(
      LocaleKeys.minutesShortValue,
      '$mins min',
      namedArgs: <String, String>{'mins': '$mins'},
    );
  }

  static String localizeDurationText(String raw) {
    final String trimmed = raw.trim();
    final RegExp hmRegex = RegExp(r'^(\d+)\s*h\s+(\d+)\s*m$');
    final RegExpMatch? hmMatch = hmRegex.firstMatch(trimmed);
    if (hmMatch != null) {
      final int hours = int.tryParse(hmMatch.group(1) ?? '') ?? 0;
      final int mins = int.tryParse(hmMatch.group(2) ?? '') ?? 0;
      return localizeDurationHoursMinutes(hours, mins);
    }
    final RegExp minRegex = RegExp(r'^(\d+)\s*min$');
    final RegExpMatch? minMatch = minRegex.firstMatch(trimmed);
    if (minMatch != null) {
      final int mins = int.tryParse(minMatch.group(1) ?? '') ?? 0;
      return localizeDurationMinutes(mins);
    }
    return trimmed;
  }

  static String localizeCareStageLabel(String stageId, String rawLabel) {
    final String cleanId = stageId.trim().toLowerCase();
    final String cleanLabel = rawLabel.trim();
    switch (cleanId) {
      case 'birth':
        if (cleanLabel.isEmpty ||
            cleanLabel == 'Birth Vaccination & Newborn Check') {
          return trStatic(
            LocaleKeys.vaccStageBirth,
            'Birth Vaccination & Newborn Check',
          );
        }
        break;
      case 'newborn_prep':
        if (cleanLabel.isEmpty ||
            cleanLabel == 'Newborn arrival & first clinic visit prep') {
          return trStatic(
            LocaleKeys.vaccStageNewbornPrep,
            'Newborn arrival & first clinic visit prep',
          );
        }
        break;
      case '6w':
        if (cleanLabel.isEmpty ||
            cleanLabel == '6-Week Vaccination & Check-up') {
          return trStatic(
            LocaleKeys.vaccStage6Weeks,
            '6-Week Vaccination & Check-up',
          );
        }
        break;
      case '10w':
        if (cleanLabel.isEmpty ||
            cleanLabel == '10-Week Vaccination & Check-up') {
          return trStatic(
            LocaleKeys.vaccStage10Weeks,
            '10-Week Vaccination & Check-up',
          );
        }
        break;
      case '14w':
        if (cleanLabel.isEmpty ||
            cleanLabel == '14-Week Vaccination & Check-up') {
          return trStatic(
            LocaleKeys.vaccStage14Weeks,
            '14-Week Vaccination & Check-up',
          );
        }
        break;
      case '9_12m':
        if (cleanLabel.isEmpty ||
            cleanLabel == '9–12 Month Vaccines & Vitamin A' ||
            cleanLabel == '9-12 Month Vaccines & Vitamin A') {
          return trStatic(
            LocaleKeys.vaccStage9to12Months,
            '9–12 Month Vaccines & Vitamin A',
          );
        }
        break;
      case '16_24m':
        if (cleanLabel.isEmpty ||
            cleanLabel == '16–24 Month Boosters & Vitamin A' ||
            cleanLabel == '16-24 Month Boosters & Vitamin A') {
          return trStatic(
            LocaleKeys.vaccStage16to24Months,
            '16–24 Month Boosters & Vitamin A',
          );
        }
        break;
      case 'vit_a_24m':
        if (cleanLabel.isEmpty ||
            cleanLabel == '24-Month Vitamin A (3rd Dose) & Review') {
          return trStatic(
            LocaleKeys.vaccStage24Months,
            '24-Month Vitamin A (3rd Dose) & Review',
          );
        }
        break;
      case 'vit_a_30m':
        if (cleanLabel.isEmpty ||
            cleanLabel == '30-Month Vitamin A (4th Dose) & Review') {
          return trStatic(
            LocaleKeys.vaccStage30Months,
            '30-Month Vitamin A (4th Dose) & Review',
          );
        }
        break;
      case 'vit_a_36m':
        if (cleanLabel.isEmpty ||
            cleanLabel == '36-Month Vitamin A (5th Dose) & Review') {
          return trStatic(
            LocaleKeys.vaccStage36Months,
            '36-Month Vitamin A (5th Dose) & Review',
          );
        }
        break;
    }
    switch (cleanLabel) {
      case 'Birth Vaccination & Newborn Check':
        return trStatic(
          LocaleKeys.vaccStageBirth,
          'Birth Vaccination & Newborn Check',
        );
      case 'Newborn arrival & first clinic visit prep':
        return trStatic(
          LocaleKeys.vaccStageNewbornPrep,
          'Newborn arrival & first clinic visit prep',
        );
      case '6-Week Vaccination & Check-up':
        return trStatic(
          LocaleKeys.vaccStage6Weeks,
          '6-Week Vaccination & Check-up',
        );
      case '10-Week Vaccination & Check-up':
        return trStatic(
          LocaleKeys.vaccStage10Weeks,
          '10-Week Vaccination & Check-up',
        );
      case '14-Week Vaccination & Check-up':
        return trStatic(
          LocaleKeys.vaccStage14Weeks,
          '14-Week Vaccination & Check-up',
        );
      case '9–12 Month Vaccines & Vitamin A':
      case '9-12 Month Vaccines & Vitamin A':
        return trStatic(
          LocaleKeys.vaccStage9to12Months,
          '9–12 Month Vaccines & Vitamin A',
        );
      case '16–24 Month Boosters & Vitamin A':
      case '16-24 Month Boosters & Vitamin A':
        return trStatic(
          LocaleKeys.vaccStage16to24Months,
          '16–24 Month Boosters & Vitamin A',
        );
      case '24-Month Vitamin A (3rd Dose) & Review':
        return trStatic(
          LocaleKeys.vaccStage24Months,
          '24-Month Vitamin A (3rd Dose) & Review',
        );
      case '30-Month Vitamin A (4th Dose) & Review':
        return trStatic(
          LocaleKeys.vaccStage30Months,
          '30-Month Vitamin A (4th Dose) & Review',
        );
      case '36-Month Vitamin A (5th Dose) & Review':
        return trStatic(
          LocaleKeys.vaccStage36Months,
          '36-Month Vitamin A (5th Dose) & Review',
        );
      default:
        return cleanLabel;
    }
  }

  static String localizeVaccineName(String doseId, String rawName) {
    final String cleanId = doseId.trim().toLowerCase();
    final String cleanName = rawName.trim();
    final Map<String, ({String key, String fallback})>
    byDoseId = <String, ({String key, String fallback})>{
      'bcg': (key: LocaleKeys.vaccDoseBcg, fallback: 'BCG'),
      'hep_b_birth': (
        key: LocaleKeys.vaccDoseHepBBirth,
        fallback: 'Hepatitis B birth dose',
      ),
      'opv_0': (key: LocaleKeys.vaccDoseOpv0, fallback: 'OPV-0'),
      'opv_1': (key: LocaleKeys.vaccDoseOpv1, fallback: 'OPV-1'),
      'penta_1': (key: LocaleKeys.vaccDosePenta1, fallback: 'Pentavalent-1'),
      'rvv_1': (key: LocaleKeys.vaccDoseRvv1, fallback: 'Rotavirus (RVV)-1'),
      'fipv_1': (key: LocaleKeys.vaccDoseFipv1, fallback: 'fIPV-1'),
      'pcv_1': (key: LocaleKeys.vaccDosePcv1, fallback: 'PCV-1'),
      'opv_2': (key: LocaleKeys.vaccDoseOpv2, fallback: 'OPV-2'),
      'penta_2': (key: LocaleKeys.vaccDosePenta2, fallback: 'Pentavalent-2'),
      'rvv_2': (key: LocaleKeys.vaccDoseRvv2, fallback: 'RVV-2'),
      'opv_3': (key: LocaleKeys.vaccDoseOpv3, fallback: 'OPV-3'),
      'penta_3': (key: LocaleKeys.vaccDosePenta3, fallback: 'Pentavalent-3'),
      'rvv_3': (key: LocaleKeys.vaccDoseRvv3, fallback: 'RVV-3'),
      'fipv_2': (key: LocaleKeys.vaccDoseFipv2, fallback: 'fIPV-2'),
      'pcv_2': (key: LocaleKeys.vaccDosePcv2, fallback: 'PCV-2'),
      'mr_1': (key: LocaleKeys.vaccDoseMr1, fallback: 'MR-1'),
      'pcv_booster': (
        key: LocaleKeys.vaccDosePcvBooster,
        fallback: 'PCV Booster',
      ),
      'fipv_3': (key: LocaleKeys.vaccDoseFipv3, fallback: 'fIPV-3'),
      'vit_a_1': (
        key: LocaleKeys.vaccDoseVitA1,
        fallback: 'Vitamin A — 1st dose',
      ),
      'je_1': (key: LocaleKeys.vaccDoseJe1, fallback: 'JE-1'),
      'mr_2': (key: LocaleKeys.vaccDoseMr2, fallback: 'MR-2'),
      'dpt_booster_1': (
        key: LocaleKeys.vaccDoseDptBooster1,
        fallback: 'DPT Booster-1',
      ),
      'opv_booster': (
        key: LocaleKeys.vaccDoseOpvBooster,
        fallback: 'OPV Booster',
      ),
      'vit_a_2': (
        key: LocaleKeys.vaccDoseVitA2,
        fallback: 'Vitamin A — 2nd dose',
      ),
      'je_2': (key: LocaleKeys.vaccDoseJe2, fallback: 'JE-2'),
      'vit_a_3': (
        key: LocaleKeys.vaccDoseVitA3,
        fallback: 'Vitamin A — 3rd dose',
      ),
      'vit_a_4': (
        key: LocaleKeys.vaccDoseVitA4,
        fallback: 'Vitamin A — 4th dose',
      ),
      'vit_a_5': (
        key: LocaleKeys.vaccDoseVitA5,
        fallback: 'Vitamin A — 5th dose',
      ),
      'influenza_annual': (
        key: LocaleKeys.vaccineInfluenza,
        fallback: 'Influenza (annual)',
      ),
      'typhoid_tcv': (
        key: LocaleKeys.vaccineTyphoidTcv,
        fallback: 'Typhoid Conjugate (TCV)',
      ),
      'hep_a': (key: LocaleKeys.vaccineHepatitisA, fallback: 'Hepatitis A'),
      'varicella': (
        key: LocaleKeys.vaccineVaricella,
        fallback: 'Varicella (Chickenpox)',
      ),
      'meningococcal': (
        key: LocaleKeys.vaccineMeningococcal,
        fallback: 'Meningococcal',
      ),
      'rotavirus_catchup': (
        key: LocaleKeys.vaccineRotavirusCatchup,
        fallback: 'Rotavirus catch-up',
      ),
    };
    final ({String key, String fallback})? mapped = byDoseId[cleanId];
    if (mapped != null &&
        (cleanName.isEmpty ||
            cleanName.toLowerCase() == mapped.fallback.toLowerCase())) {
      return trStatic(mapped.key, mapped.fallback);
    }
    for (final ({String key, String fallback}) entry in byDoseId.values) {
      if (cleanName.toLowerCase() == entry.fallback.toLowerCase()) {
        return trStatic(entry.key, entry.fallback);
      }
    }
    return cleanName;
  }

  /// Resolves a localized string without a [BuildContext] (for Cubits, repos,
  /// and content helpers), falling back cleanly to [englishFallback] when
  /// EasyLocalization is not initialized (such as headless unit tests).
  static String trStatic(
    String key,
    String englishFallback, {
    Map<String, String>? namedArgs,
  }) {
    try {
      if (trExists(key)) {
        final String translated = key.tr(namedArgs: namedArgs);
        if (translated != key) {
          return translated;
        }
      }
    } catch (_) {}
    return _applyNamedArgs(englishFallback, namedArgs);
  }

  static String _applyNamedArgs(
    String template,
    Map<String, String>? namedArgs,
  ) {
    String out = template;
    if (namedArgs != null) {
      namedArgs.forEach((String argKey, String value) {
        out = out.replaceAll('{$argKey}', value);
      });
    }
    return out;
  }

  /// Returns active response language label for Brainy AI prompts.
  static String activeLanguageLabelForAi() {
    final AppLanguageOption opt = optionFor(savedCanonicalLanguage());
    if (opt.code == 'en') {
      return 'English';
    }
    return '${opt.canonicalName} (${opt.nativeLabel})';
  }

  /// Returns active BCP-47 language code for UI display formatting.
  static String activeLanguageCode([BuildContext? context]) {
    if (context != null) {
      return currentOption(context).code;
    }
    return optionFor(savedCanonicalLanguage()).code;
  }

  static String get currentCode => activeLanguageCode();

  static String legalHtmlAssetPath(String baseName, {BuildContext? context}) {
    final String code = activeLanguageCode(context);
    if (code == 'hi' || code == 'ml' || code == 'ta') {
      return 'assets/html/${baseName}_$code.html';
    }
    return 'assets/html/$baseName.html';
  }

  /// Formats [dateTime] using the active locale with a safe fallback when
  /// intl locale tables have not been initialized in isolated tests.
  static String formatDate(
    DateTime dateTime,
    String pattern, {
    BuildContext? context,
  }) {
    final String code = activeLanguageCode(context);
    try {
      return DateFormat(pattern, code).format(dateTime);
    } catch (_) {
      return DateFormat(pattern).format(dateTime);
    }
  }
}
