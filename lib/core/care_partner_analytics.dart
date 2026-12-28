import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:loving_brain/other/preferances.dart';

/// Centralized pilot & ARR analytics tracker sending scrubbed metadata-only
/// events to Firebase Analytics and Firestore `analytics_events`, while keeping
/// safety/privacy incidents isolated in `safety_privacy_incidents`.
///
/// Privacy rule: NEVER store private chat content, symptom details, raw notes,
/// child identifiers, or health records inside analytics events.
class CarePartnerAnalytics {
  CarePartnerAnalytics._();

  static final CarePartnerAnalytics instance = CarePartnerAnalytics._();

  static const String partnerCodeViewed = 'partner_code_viewed';
  static const String partnerCodeSubmitted = 'partner_code_submitted';
  static const String partnerCodeActivated = 'partner_code_activated';
  static const String partnerCodeFailed = 'partner_code_failed';
  static const String carePartnerCardViewed = 'care_partner_card_viewed';
  static const String carePartnerCardOpened = 'care_partner_card_opened';
  static const String bookNextOpdClicked = 'book_next_opd_clicked';
  static const String clinicWhatsappOpened = 'clinic_whatsapp_opened';
  static const String clinicBookingOpened = 'clinic_booking_opened';
  static const String preOpdStarted = 'pre_opd_started';
  static const String preOpdCompleted = 'pre_opd_completed';
  static const String preOpdViewedBeforeVisit = 'pre_opd_viewed_before_visit';
  static const String programStarted = 'program_started';
  static const String moduleCompleted = 'module_completed';
  static const String programResumed = 'program_resumed';
  static const String expertProfileViewed = 'expert_profile_viewed';
  static const String expertBookingStarted = 'expert_booking_started';
  static const String expertBookingPaid = 'expert_booking_paid';
  static const String expertBookingCompleted = 'expert_booking_completed';
  static const String passExpiryBannerViewed = 'pass_expiry_banner_viewed';
  static const String clinicRenewalClicked = 'clinic_renewal_clicked';
  static const String personalPassClicked = 'personal_pass_clicked';
  static const String passRenewed = 'pass_renewed';
  static const String clinicLinkedAfterDirectSignup =
      'clinic_linked_after_direct_signup';

  // Phase D Pilot Measurement Constants
  static const String accountActivated = 'account_activated';
  static const String firstMeaningfulAction24h = 'first_meaningful_action_24h';
  static const String activeRetentionCheckpoint = 'active_retention_checkpoint';
  static const String followupVisitCompleted = 'followup_visit_completed';
  static const String paidProgramOffered = 'paid_program_offered';
  static const String paidProgramEnrolled = 'paid_program_enrolled';
  static const String parentSatisfactionSubmitted =
      'parent_satisfaction_submitted';
  static const String safetyOrPrivacyIncident = 'safety_or_privacy_incident';

  static const String _activatedAtPrefKey = 'lb_pilot_activated_at_v1';
  static const String _firstActionDonePrefKey = 'lb_pilot_first_action_v1';
  static const String _retentionBucketsPrefKey = 'lb_pilot_retention_v1';
  static const String _satisfactionSumPrefKey = 'lb_pilot_sat_sum_v1';
  static const String _satisfactionCountPrefKey = 'lb_pilot_sat_cnt_v1';

  static String _scopedKey(String base) {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    return uid.isEmpty ? '${base}_guest' : '${base}_$uid';
  }

  static const Set<String> _forbiddenTokens = <String>{
    'message',
    'messages',
    'chat',
    'prompt',
    'symptom',
    'symptoms',
    'temperature',
    'temp',
    'note',
    'notes',
    'medication',
    'medications',
    'allergy',
    'allergies',
    'question',
    'questiontext',
    'email',
    'phone',
    'childname',
    'parentname',
    'dob',
    'diagnosis',
    'rawtext',
    'feedbacktext',
    'summary',
    'body',
    'content',
    'advice',
    'answer',
    'comment',
    'childid',
    'userid',
    'familyid',
  };

  static final RegExp _inlineEmailRegex = RegExp(
    r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}',
  );
  static final RegExp _inlineUrlRegex = RegExp(
    r'(?:https?:\/\/|www\.|wa\.me\/|bit\.ly\/|t\.me\/)\S+',
    caseSensitive: false,
  );
  static final RegExp _inlinePhoneRegex = RegExp(
    r'(?<!\d)(?:\+?\d[\s\-().]?){8,}(?!\d)',
  );

  @visibleForTesting
  final List<String> recordedEventNames = <String>[];

  @visibleForTesting
  final List<Map<String, Object>> recordedParameters = <Map<String, Object>>[];

  @visibleForTesting
  final List<Map<String, String>> recordedIncidents = <Map<String, String>>[];

  static bool _isForbiddenKey(String rawKey) {
    final String normalized = rawKey
        .trim()
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (Match m) => '${m.group(1)}_${m.group(2)}',
        )
        .toLowerCase();
    final List<String> tokens = normalized
        .split(RegExp(r'[^a-z0-9]+'))
        .where((String t) => t.isNotEmpty)
        .toList();
    final String compact = tokens.join('');
    if (_forbiddenTokens.contains(compact)) {
      return true;
    }
    return tokens.any(_forbiddenTokens.contains);
  }

  static Object? _sanitizeValue(Object? value, {int depth = 0}) {
    if (value == null || depth > 3) {
      return null;
    }
    if (value is bool) {
      return value;
    }
    if (value is num) {
      if (value is double && (!value.isFinite)) {
        return null;
      }
      return value;
    }
    if (value is String) {
      if (value.length > 64) {
        return null;
      }
      return value
          .replaceAll(_inlineEmailRegex, '[redacted]')
          .replaceAll(_inlineUrlRegex, '[redacted]')
          .replaceAll(_inlinePhoneRegex, '[redacted]');
    }
    if (value is Map) {
      final Map<String, Object> nested = <String, Object>{};
      value.forEach((dynamic k, dynamic v) {
        final String keyStr = k?.toString() ?? '';
        if (keyStr.isEmpty || _isForbiddenKey(keyStr)) {
          return;
        }
        final Object? scrubbed = _sanitizeValue(v, depth: depth + 1);
        if (scrubbed != null) {
          nested[keyStr] = scrubbed;
        }
      });
      return nested;
    }
    if (value is List) {
      final List<Object> items = <Object>[];
      for (final dynamic item in value) {
        if (items.length >= 16) break;
        final Object? scrubbed = _sanitizeValue(item, depth: depth + 1);
        if (scrubbed != null) {
          items.add(scrubbed);
        }
      }
      return items;
    }
    return null;
  }

  /// Strips sensitive child/health/chat fields so analytics holds statuses &
  /// counts only.
  static Map<String, Object> sanitizeParameters(Map<String, Object>? raw) {
    if (raw == null || raw.isEmpty) {
      return <String, Object>{};
    }
    final Map<String, Object> clean = <String, Object>{};
    for (final MapEntry<String, Object> entry in raw.entries) {
      if (_isForbiddenKey(entry.key)) {
        continue;
      }
      final Object? scrubbed = _sanitizeValue(entry.value, depth: 0);
      if (scrubbed != null) {
        clean[entry.key] = scrubbed;
      }
    }
    return clean;
  }

  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
    bool mirrorToFirestore = true,
  }) async {
    final Map<String, Object> safeParams = sanitizeParameters(parameters);
    recordedEventNames.add(name);
    recordedParameters.add(safeParams);
    unawaited(
      _recordRemoteEvent(
        name,
        parameters: safeParams,
        mirrorToFirestore: mirrorToFirestore,
      ),
    );
  }

  Future<void> markAccountActivated({required String entrySource}) async {
    try {
      final String key = _scopedKey(_activatedAtPrefKey);
      final String existing = preferences.getString(key) ?? '';
      if (existing.isEmpty) {
        await preferences.putString(key, DateTime.now().toIso8601String());
      }
    } catch (_) {}
    await logEvent(
      accountActivated,
      parameters: <String, Object>{'entry_source': entrySource},
    );
  }

  Future<void> trackFirstMeaningfulActionIfEligible({
    required String actionType,
  }) async {
    try {
      final String firstActionKey = _scopedKey(_firstActionDonePrefKey);
      if (preferences.getBool(firstActionKey) == true) {
        return;
      }
      await preferences.putBool(firstActionKey, true);
      final String rawActivated =
          preferences.getString(_scopedKey(_activatedAtPrefKey)) ?? '';
      final DateTime? activatedAt = DateTime.tryParse(rawActivated);
      int hoursSince = 0;
      bool within24h = true;
      if (activatedAt != null) {
        hoursSince = DateTime.now().difference(activatedAt).inHours;
        if (hoursSince < 0) {
          hoursSince = 0;
        }
        within24h = hoursSince <= 24;
      }
      await logEvent(
        firstMeaningfulAction24h,
        parameters: <String, Object>{
          'action_type': actionType,
          'within_24h': within24h,
          'hours_since_activation': hoursSince,
        },
      );
    } catch (_) {}
  }

  Future<void> trackRetentionCheckpoint({DateTime? now}) async {
    try {
      final String rawActivated =
          preferences.getString(_scopedKey(_activatedAtPrefKey)) ?? '';
      final DateTime? activatedAt = DateTime.tryParse(rawActivated);
      if (activatedAt == null) {
        return;
      }
      final DateTime ref = now ?? DateTime.now();
      final int days = ref.difference(activatedAt).inDays;
      String? bucket;
      if (days >= 30) {
        bucket = 'd30';
      } else if (days >= 7) {
        bucket = 'd7';
      } else if (days >= 1) {
        bucket = 'd1';
      }
      if (bucket == null) {
        return;
      }
      final String retentionKey = _scopedKey(_retentionBucketsPrefKey);
      final List<String> recorded =
          preferences.getStringList(retentionKey) ?? <String>[];
      if (recorded.contains(bucket)) {
        return;
      }
      await preferences.putStringList(retentionKey, <String>[
        ...recorded,
        bucket,
      ]);
      await logEvent(
        activeRetentionCheckpoint,
        parameters: <String, Object>{'bucket': bucket, 'days_elapsed': days},
      );
    } catch (_) {}
  }

  Future<void> trackFollowUpVisitCompleted({required String source}) async {
    final String normalizedSource = source == 'clinic_confirmed'
        ? 'clinic_confirmed'
        : 'parent_reported';
    await logEvent(
      followupVisitCompleted,
      parameters: <String, Object>{'visit_source': normalizedSource},
    );
  }

  Future<void> trackPaidProgramOffered({required String programId}) async {
    await logEvent(
      paidProgramOffered,
      parameters: <String, Object>{'program_id': programId},
    );
  }

  Future<void> trackPaidProgramEnrolled({required String programId}) async {
    await logEvent(
      paidProgramEnrolled,
      parameters: <String, Object>{'program_id': programId},
    );
  }

  Future<bool> submitParentSatisfaction({required int rating}) async {
    final int clamped = rating.clamp(1, 5);
    try {
      final String sumKey = _scopedKey(_satisfactionSumPrefKey);
      final String cntKey = _scopedKey(_satisfactionCountPrefKey);
      final int prevSum = preferences.getInt(sumKey) ?? 0;
      final int prevCnt = preferences.getInt(cntKey) ?? 0;
      await preferences.putInt(sumKey, prevSum + clamped);
      await preferences.putInt(cntKey, prevCnt + 1);
    } catch (_) {}

    await logEvent(
      parentSatisfactionSubmitted,
      parameters: <String, Object>{'rating': clamped},
    );

    if (Firebase.apps.isNotEmpty) {
      try {
        final String? uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('pilot_satisfaction_responses')
              .add(<String, dynamic>{
                'family_id': uid,
                'rating': clamped,
                'created_at': FieldValue.serverTimestamp(),
              });
        }
      } catch (_) {}
    }
    return true;
  }

  ({int count, double average}) loadLocalSatisfactionStats() {
    final int cnt =
        preferences.getInt(_scopedKey(_satisfactionCountPrefKey)) ?? 0;
    final int sum =
        preferences.getInt(_scopedKey(_satisfactionSumPrefKey)) ?? 0;
    final double avg = cnt > 0 ? sum / cnt : 0.0;
    return (count: cnt, average: avg);
  }

  /// Logs metadata-only safety or privacy incident records separately from
  /// analytics without persisting raw symptom or chat text.
  Future<void> logSafetyOrPrivacyIncident({
    required String category,
    required String surface,
  }) async {
    final String cleanCat = category.trim().toLowerCase();
    final String cleanSurface = surface.trim().toLowerCase();
    recordedIncidents.add(<String, String>{
      'category': cleanCat,
      'surface': cleanSurface,
    });
    await logEvent(
      safetyOrPrivacyIncident,
      parameters: <String, Object>{
        'category': cleanCat,
        'surface': cleanSurface,
      },
      mirrorToFirestore: false,
    );

    if (Firebase.apps.isEmpty) {
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('safety_privacy_incidents')
          .add(<String, dynamic>{
            'category': cleanCat,
            'surface': cleanSurface,
            'status': 'logged',
            'created_at': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }

  @visibleForTesting
  void clearRecordedForTest() {
    recordedEventNames.clear();
    recordedParameters.clear();
    recordedIncidents.clear();
  }

  Future<void> _recordRemoteEvent(
    String name, {
    Map<String, Object>? parameters,
    bool mirrorToFirestore = true,
  }) async {
    if (Firebase.apps.isEmpty) {
      return;
    }
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (_) {
      // Safe no-op in unit tests or uninitialized environments.
    }

    if (!mirrorToFirestore) {
      return;
    }
    try {
      final String? uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || uid.isEmpty) {
        return;
      }
      await FirebaseFirestore.instance
          .collection('analytics_events')
          .add(<String, dynamic>{
            'event_name': name,
            'user_id': uid,
            'family_id': uid,
            'params': parameters ?? <String, Object>{},
            'created_at': FieldValue.serverTimestamp(),
          });
    } catch (_) {
      // Never block user flows on analytics write failure.
    }
  }
}
