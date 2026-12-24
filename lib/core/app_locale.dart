import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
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
    return _applyNamedArgs(englishFallback, namedArgs);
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
