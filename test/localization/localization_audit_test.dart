import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/content/brain_ai_system_prompt.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/faq/faq_screen.dart';
import 'package:loving_brain/ui/widget/status_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, String> _loadTranslations(String code) {
  final String raw = File('assets/translations/$code.json').readAsStringSync();
  final Map<String, dynamic> decoded = jsonDecode(raw) as Map<String, dynamic>;
  return decoded.map(
    (String key, dynamic value) => MapEntry<String, String>(key, '$value'),
  );
}

Set<String> _extractPlaceholders(String value) {
  final RegExp regExp = RegExp(r'\{([a-zA-Z0-9_]+)\}');
  return regExp.allMatches(value).map((RegExpMatch m) => m.group(1)!).toSet();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Translation Asset Parity & Integrity', () {
    test(
      'all 4 locale JSON files share exact keys, placeholders, and non-empty copy',
      () {
        final List<String> codes = <String>['en', 'hi', 'ml', 'ta'];
        final Map<String, Map<String, String>> locales =
            <String, Map<String, String>>{
              for (final String code in codes) code: _loadTranslations(code),
            };

        final Set<String> enKeys = locales['en']!.keys.toSet();
        expect(enKeys.length, greaterThanOrEqualTo(3380));

        for (final String code in codes) {
          final Map<String, String> table = locales[code]!;
          expect(
            table.keys.toSet(),
            equals(enKeys),
            reason: '$code.json keys must match en.json identically',
          );

          for (final MapEntry<String, String> entry in table.entries) {
            expect(
              entry.value.trim().isNotEmpty,
              isTrue,
              reason: '$code.json key ${entry.key} must not be empty',
            );
            final Set<String> expectedArgs = _extractPlaceholders(
              locales['en']![entry.key]!,
            );
            final Set<String> actualArgs = _extractPlaceholders(entry.value);
            expect(
              actualArgs,
              equals(expectedArgs),
              reason: '$code.json key ${entry.key} placeholders mismatch',
            );
          }
        }
      },
    );

    test(
      'newly audited keys are natively translated across hi, ml, and ta',
      () {
        final List<String> sampleKeys = <String>[
          LocaleKeys.checkInCompleteTitle,
          LocaleKeys.offlineHelpedSuffix,
          LocaleKeys.checkoutRecordedCleanlyToast,
          LocaleKeys.carePassValidUntil,
          LocaleKeys.expertStatusConfirmed,
          LocaleKeys.save,
          LocaleKeys.savedShortLabel,
          LocaleKeys.brainyNoAudioRecorded,
          LocaleKeys.profileSavedSuccessfully,
          LocaleKeys.yourCarePassIsActive,
          LocaleKeys.faqHeading,
          LocaleKeys.privacyPolicy,
        ];

        final Map<String, String> en = _loadTranslations('en');
        for (final String code in <String>['hi', 'ml', 'ta']) {
          final Map<String, String> target = _loadTranslations(code);
          for (final String key in sampleKeys) {
            expect(target.containsKey(key), isTrue);
            expect(
              target[key],
              isNot(equals(en[key])),
              reason: '$code.json key $key should not be left in English',
            );
          }
        }
      },
    );
  });

  group('AppLocale & Brain AI Prompt Localization', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await SharedPreference.init(forceRefresh: true);
    });

    test('normalizes language codes, names, and native script labels', () {
      expect(AppLocale.supportedLocales.length, equals(4));
      expect(AppLocale.normalizeLanguageCode('en'), equals('en'));
      expect(AppLocale.normalizeLanguageCode('Malayalam'), equals('ml'));
      expect(AppLocale.normalizeLanguageCode('മലയാളം'), equals('ml'));
      expect(AppLocale.normalizeLanguageCode('Hindi'), equals('hi'));
      expect(AppLocale.normalizeLanguageCode('हिन्दी'), equals('hi'));
      expect(AppLocale.normalizeLanguageCode('Tamil'), equals('ta'));
      expect(AppLocale.normalizeLanguageCode('தமிழ்'), equals('ta'));
      expect(AppLocale.normalizeLanguageCode('unknown'), equals('en'));
    });

    test(
      'trStatic substitutes named placeholders reliably in headless tests',
      () {
        final String out = AppLocale.trStatic(
          LocaleKeys.carePassValidUntil,
          'Valid until {date}',
          namedArgs: <String, String>{'date': '28 Feb 2027'},
        );
        expect(out, equals('Valid until 28 Feb 2027'));
      },
    );

    test(
      'BrainAiSystemPrompt injects active native language directive',
      () async {
        final ChildModel child = ChildModel(
          childName: 'Aarav',
          childAge: '2 years',
        );

        final Map<String, String> expectedLabels = <String, String>{
          'en': 'English',
          'ml': 'Malayalam (മലയാളം)',
          'hi': 'Hindi (हिन्दी)',
          'ta': 'Tamil (தமிழ்)',
        };

        for (final MapEntry<String, String> pair in expectedLabels.entries) {
          await preferences.putString(
            AppLocale.selectedLanguagePrefKey,
            pair.key,
          );
          expect(AppLocale.activeLanguageLabelForAi(), equals(pair.value));
          final String prompt = BrainAiSystemPrompt.build(
            childModel: child,
            parentName: 'Meera',
            topic: 'Sleep',
          );
          expect(
            prompt.contains('Respond in ${pair.value}'),
            isTrue,
            reason: 'System prompt must request responses in ${pair.value}',
          );
        }
      },
    );

    test(
      'formatDate formats safely without throwing across all supported locales',
      () async {
        final DateTime sample = DateTime(2027, 2, 28, 19, 30);
        for (final String code in <String>['en', 'ml', 'hi', 'ta']) {
          await preferences.putString(AppLocale.selectedLanguagePrefKey, code);
          final String formatted = AppLocale.formatDate(sample, 'd MMM yyyy');
          expect(formatted.trim().isNotEmpty, isTrue);
        }
      },
    );
  });

  group('EasyLocalization Widget Rendering Across Non-English Locales', () {
    for (final String code in <String>['ml', 'hi', 'ta']) {
      testWidgets(
        'renders FaqScreen and StatusPill with translated copy in locale $code',
        (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{
            AppLocale.selectedLanguagePrefKey: code,
          });
          await SharedPreference.init(forceRefresh: true);
          await tester.runAsync(() async {
            await EasyLocalization.ensureInitialized();
          });

          final Map<String, String> translations = _loadTranslations(code);

          await tester.pumpWidget(
            EasyLocalization(
              supportedLocales: AppLocale.supportedLocales,
              path: 'assets/translations',
              fallbackLocale: const Locale('en'),
              startLocale: Locale(code),
              saveLocale: false,
              useOnlyLangCode: true,
              child: ScreenUtilInit(
                designSize: const Size(389, 780),
                minTextAdapt: true,
                builder: (BuildContext context, Widget? _) {
                  return MaterialApp(
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    locale: context.locale,
                    home: Scaffold(
                      body: Column(
                        children: <Widget>[
                          StatusPill.linked(),
                          const Expanded(child: FaqScreen()),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          });
          await tester.pumpAndSettle();

          expect(
            find.text(translations[LocaleKeys.faqHeading]!),
            findsOneWidget,
          );
          expect(
            find.text(translations[LocaleKeys.linkedStatusLabel]!),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
