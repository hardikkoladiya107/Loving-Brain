import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

class MilestoneDefinition {
  MilestoneDefinition({
    required this.key,
    required this.chapter,
    required this.title,
    required this.ageRangeMonths,
    required this.whatThisMeans,
    required this.storyPrompt,
    String? domain,
    String? domainKey,
    this.promptQuestion = '',
  }) : domain =
           domain ??
           AppLocale.trStatic(LocaleKeys.msDefaultDomain, 'Everyday moment'),
       domainKey = (domainKey != null && domainKey.trim().isNotEmpty)
           ? domainKey.trim()
           : (domain ?? 'Everyday moment');

  final String key;
  final int chapter;
  final String title;
  final String ageRangeMonths;
  final String whatThisMeans;
  final String storyPrompt;
  final String domain;
  final String domainKey;
  final String promptQuestion;

  String resolvedQuestion(String childName) {
    if (promptQuestion.trim().isNotEmpty) {
      return promptQuestion;
    }
    return AppLocale.trStatic(
      LocaleKeys.msFallbackPrompt,
      'Have you noticed $childName ${title.toLowerCase()}?',
      namedArgs: <String, String>{
        'childName': childName,
        'action': title.toLowerCase(),
      },
    );
  }
}

class MilestoneContent {
  MilestoneContent._();

  static Map<String, dynamic>? _cachedRoot;

  static Future<void> _ensureLoaded() async {
    if (_cachedRoot != null) {
      return;
    }
    final String raw = await rootBundle.loadString(
      'assets/content/milestones.json',
    );
    _cachedRoot = jsonDecode(raw) as Map<String, dynamic>;
  }

  static Future<MilestoneDefinition> resolveForAge({
    required String childName,
    required String parentName,
    required int ageInMonths,
  }) async {
    await _ensureLoaded();
    final List<Map<String, dynamic>> items = _allItems();
    for (final Map<String, dynamic> item in items) {
      final String range = item['ageRangeMonths'] as String;
      if (_ageInRange(ageInMonths, range)) {
        return _fromJson(
          item,
          childName: childName,
          parentName: parentName,
          ageInMonths: ageInMonths,
        );
      }
    }
    return resolveDefault(
      childName: childName,
      parentName: parentName,
      ageInMonths: ageInMonths,
    );
  }

  static Future<MilestoneDefinition?> resolveByKey({
    required String milestoneKey,
    required String childName,
    required String parentName,
    required int ageInMonths,
  }) async {
    await _ensureLoaded();
    Map<String, dynamic>? item;
    for (final Map<String, dynamic> entry in _allItems()) {
      if (entry['key'] == milestoneKey) {
        item = entry;
        break;
      }
    }
    if (item == null) {
      return null;
    }
    return _fromJson(
      item,
      childName: childName,
      parentName: parentName,
      ageInMonths: ageInMonths,
    );
  }

  static Future<List<MilestoneDefinition>> catalogForAge({
    required String childName,
    required String parentName,
    required int ageInMonths,
  }) async {
    final List<MilestoneDefinition> all = await catalog(
      childName: childName,
      parentName: parentName,
      ageInMonths: ageInMonths,
    );
    final List<MilestoneDefinition> filtered = all.where((
      MilestoneDefinition m,
    ) {
      return _ageInRange(ageInMonths, m.ageRangeMonths) ||
          (ageInMonths - _parseRangeMidpoint(m.ageRangeMonths)).abs() <= 6;
    }).toList();
    if (filtered.isNotEmpty) {
      return filtered;
    }
    final List<MilestoneDefinition> closest =
        List<MilestoneDefinition>.from(all)..sort(
          (MilestoneDefinition a, MilestoneDefinition b) =>
              (ageInMonths - _parseRangeMidpoint(a.ageRangeMonths))
                  .abs()
                  .compareTo(
                    (ageInMonths - _parseRangeMidpoint(b.ageRangeMonths)).abs(),
                  ),
        );
    return closest.take(4).toList();
  }

  /// Returns exact age-band milestone prompts first, falling back to closest
  /// developmental prompts within 6 months when exact band has <2 items.
  /// When [ageInMonths] is null or negative (DOB unset or future due date),
  /// presents gentle early starter prompts without fabricating an age.
  static Future<List<MilestoneDefinition>> promptsForAgeMonths({
    required String childName,
    String parentName = 'Parent',
    required int? ageInMonths,
  }) async {
    final bool hasValidAge = ageInMonths != null && ageInMonths >= 0;
    final int resolvedMonths = hasValidAge ? ageInMonths : 0;
    final List<MilestoneDefinition> all = await catalog(
      childName: childName,
      parentName: parentName,
      ageInMonths: resolvedMonths,
    );
    if (!hasValidAge) {
      return all.take(4).toList();
    }
    final List<MilestoneDefinition> exact = all
        .where(
          (MilestoneDefinition m) =>
              _ageInRange(resolvedMonths, m.ageRangeMonths),
        )
        .toList();
    if (exact.length >= 2) {
      return exact;
    }
    final List<MilestoneDefinition> near = all
        .where(
          (MilestoneDefinition m) =>
              _ageInRange(resolvedMonths, m.ageRangeMonths) ||
              (resolvedMonths - _parseRangeMidpoint(m.ageRangeMonths)).abs() <=
                  6,
        )
        .toList();
    if (near.isNotEmpty) {
      return near;
    }
    final List<MilestoneDefinition> sorted = List<MilestoneDefinition>.from(all)
      ..sort(
        (MilestoneDefinition a, MilestoneDefinition b) =>
            (resolvedMonths - _parseRangeMidpoint(a.ageRangeMonths))
                .abs()
                .compareTo(
                  (resolvedMonths - _parseRangeMidpoint(b.ageRangeMonths))
                      .abs(),
                ),
      );
    return sorted.take(4).toList();
  }

  static int _parseRangeMidpoint(String range) {
    if (range.contains('-')) {
      final List<String> parts = range.split('-');
      return ((int.parse(parts[0]) + int.parse(parts[1])) / 2).round();
    }
    return int.parse(range.trim());
  }

  static Future<MilestoneDefinition> resolveDefault({
    required String childName,
    required String parentName,
    required int ageInMonths,
  }) async {
    await _ensureLoaded();
    final Map<String, dynamic> root = _cachedRoot!;
    final String defaultKey = root['defaultKey'] as String;
    final Map<String, dynamic> item = _allItems().firstWhere(
      (Map<String, dynamic> m) => m['key'] == defaultKey,
      orElse: () => _allItems().first,
    );
    return _fromJson(
      item,
      childName: childName,
      parentName: parentName,
      ageInMonths: ageInMonths,
    );
  }

  static Future<List<MilestoneDefinition>> catalog({
    required String childName,
    required String parentName,
    required int ageInMonths,
  }) async {
    await _ensureLoaded();
    return _allItems()
        .map(
          (Map<String, dynamic> item) => _fromJson(
            item,
            childName: childName,
            parentName: parentName,
            ageInMonths: ageInMonths,
          ),
        )
        .toList();
  }

  static List<Map<String, dynamic>> _allItems() {
    final List<dynamic> milestones =
        _cachedRoot!['milestones'] as List<dynamic>;
    return milestones.cast<Map<String, dynamic>>();
  }

  static bool _ageInRange(int ageInMonths, String range) {
    final String trimmed = range.trim();
    if (trimmed.contains('-')) {
      final List<String> parts = trimmed.split('-');
      final int minMonths = int.parse(parts[0].trim());
      final int maxMonths = int.parse(parts[1].trim());
      return ageInMonths >= minMonths && ageInMonths <= maxMonths;
    }
    final int target = int.parse(trimmed);
    return (ageInMonths - target).abs() <= 2;
  }

  static MilestoneDefinition _fromJson(
    Map<String, dynamic> item, {
    required String childName,
    required String parentName,
    required int ageInMonths,
  }) {
    String interpolate(String text) {
      return text
          .replaceAll('{childName}', childName)
          .replaceAll('{parentName}', parentName)
          .replaceAll('{ageMonths}', '$ageInMonths');
    }

    final String key = item['key'] as String;
    final String rawTitle = item['title'] as String;
    final String rawMeans = item['whatThisMeans'] as String;
    final String rawPrompt = (item['promptQuestion'] as String?) ?? '';
    final String rawDomain = (item['domain'] as String?) ?? 'Everyday moment';

    final String localizedTitle = AppLocale.trStatic(
      'ms_${key}_title',
      rawTitle,
    );
    final String localizedMeans = interpolate(
      AppLocale.trStatic('ms_${key}_means', rawMeans),
    );
    final String localizedPrompt = rawPrompt.trim().isEmpty
        ? ''
        : interpolate(AppLocale.trStatic('ms_${key}_prompt', rawPrompt));

    final String localizedStory = AppLocale.trStatic(
      'ms_${key}_story',
      item['storyPrompt'] as String,
    );

    return MilestoneDefinition(
      key: key,
      chapter: (item['chapter'] as int?) ?? 1,
      title: localizedTitle,
      ageRangeMonths: item['ageRangeMonths'] as String,
      whatThisMeans: localizedMeans,
      storyPrompt: interpolate(localizedStory),
      domain: _localizeDomain(rawDomain),
      domainKey: rawDomain,
      promptQuestion: localizedPrompt,
    );
  }

  static String _localizeDomain(String rawDomain) {
    switch (rawDomain.trim()) {
      case 'Social & bonding':
        return AppLocale.trStatic(
          LocaleKeys.msDomainSocialBonding,
          'Social & bonding',
        );
      case 'Movement':
        return AppLocale.trStatic(LocaleKeys.msDomainMovement, 'Movement');
      case 'Communication':
        return AppLocale.trStatic(
          LocaleKeys.msDomainCommunication,
          'Communication',
        );
      case 'Daily skills':
        return AppLocale.trStatic(
          LocaleKeys.msDomainDailySkills,
          'Daily skills',
        );
      default:
        return AppLocale.trStatic(LocaleKeys.msDefaultDomain, rawDomain);
    }
  }
}
