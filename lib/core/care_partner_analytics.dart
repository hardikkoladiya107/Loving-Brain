import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Centralized ARR analytics tracker sending events to Firebase Analytics
/// and mirroring into Firestore `analytics_events` for clinic reporting.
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

  @visibleForTesting
  final List<String> recordedEventNames = <String>[];

  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
    bool mirrorToFirestore = true,
  }) async {
    recordedEventNames.add(name);
    unawaited(
      _recordRemoteEvent(
        name,
        parameters: parameters,
        mirrorToFirestore: mirrorToFirestore,
      ),
    );
  }

  Future<void> _recordRemoteEvent(
    String name, {
    Map<String, Object>? parameters,
    bool mirrorToFirestore = true,
  }) async {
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
