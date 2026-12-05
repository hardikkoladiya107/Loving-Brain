import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _parseDate(dynamic raw) {
  if (raw == null) {
    return null;
  }
  if (raw is Timestamp) {
    return raw.toDate();
  }
  if (raw is DateTime) {
    return raw;
  }
  if (raw is String && raw.trim().isNotEmpty) {
    return DateTime.tryParse(raw.trim());
  }
  return null;
}

class ClinicPartnerModel {
  const ClinicPartnerModel({
    required this.clinicPartnerId,
    required this.name,
    this.doctorName = '',
    this.location = '',
    this.badgeUrl = '',
    this.photoUrl = '',
    this.bookingUrl = '',
    this.whatsappUrl = '',
    this.phone = '',
    this.scheduleRegion = 'DEFAULT',
    this.contractActive = true,
    this.active = true,
  });

  final String clinicPartnerId;
  final String name;
  final String doctorName;
  final String location;
  final String badgeUrl;
  final String photoUrl;
  final String bookingUrl;
  final String whatsappUrl;
  final String phone;
  final String scheduleRegion;
  final bool contractActive;
  final bool active;

  String get effectiveBookingUrl {
    String raw = '';
    if (bookingUrl.trim().isNotEmpty) {
      raw = bookingUrl.trim();
    } else if (whatsappUrl.trim().isNotEmpty) {
      raw = whatsappUrl.trim();
    } else if (phone.trim().isNotEmpty) {
      return 'tel:${phone.trim()}';
    }
    if (raw.isEmpty) {
      return '';
    }
    if (!raw.contains('://') && !raw.startsWith('tel:')) {
      return 'https://$raw';
    }
    return raw;
  }

  bool get isWhatsAppRoute =>
      effectiveBookingUrl.toLowerCase().contains('wa.me') ||
      effectiveBookingUrl.toLowerCase().contains('whatsapp');

  factory ClinicPartnerModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ClinicPartnerModel(
      clinicPartnerId: id ?? map['clinic_partner_id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Partner Clinic',
      doctorName: map['doctor_name']?.toString() ?? '',
      location: map['location']?.toString() ?? '',
      badgeUrl: map['badge_url']?.toString() ?? '',
      photoUrl: map['photo_url']?.toString() ?? '',
      bookingUrl: map['booking_url']?.toString() ?? '',
      whatsappUrl: map['whatsapp_url']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      scheduleRegion: map['schedule_region']?.toString() ?? 'DEFAULT',
      contractActive: map['contract_active'] != false,
      active: map['active'] != false,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'clinic_partner_id': clinicPartnerId,
      'name': name,
      'doctor_name': doctorName,
      'location': location,
      'badge_url': badgeUrl,
      'photo_url': photoUrl,
      'booking_url': bookingUrl,
      'whatsapp_url': whatsappUrl,
      'phone': phone,
      'schedule_region': scheduleRegion,
      'contract_active': contractActive,
      'active': active,
    };
  }
}

enum CarePassType { clinicSponsored, personalPass, directFree }

enum CarePassStatus { active, expiringSoon, expired, unlinked, directFree }

class CarePassModel {
  const CarePassModel({
    required this.familyId,
    this.clinicPartnerId,
    this.partnerCode,
    this.passType = CarePassType.directFree,
    this.payerType = 'none',
    this.clinicSponsorName = '',
    this.sponsoredDurationDays = 180,
    this.startAt,
    this.expiresAt,
    this.status = CarePassStatus.directFree,
  });

  final String familyId;
  final String? clinicPartnerId;
  final String? partnerCode;
  final CarePassType passType;
  final String payerType;
  final String clinicSponsorName;
  final int sponsoredDurationDays;
  final DateTime? startAt;
  final DateTime? expiresAt;
  final CarePassStatus status;

  bool get isLinkedToClinic =>
      clinicPartnerId != null &&
      clinicPartnerId!.trim().isNotEmpty &&
      status != CarePassStatus.unlinked;

  int? get daysRemaining {
    if (expiresAt == null) {
      return null;
    }
    final Duration diff = expiresAt!.difference(DateTime.now());
    if (diff.inMilliseconds <= 0) {
      return 0;
    }
    return (diff.inMilliseconds / Duration.millisecondsPerDay).ceil();
  }

  CarePassStatus effectiveStatus({DateTime? now}) {
    if (status == CarePassStatus.unlinked) {
      return CarePassStatus.unlinked;
    }
    if (passType == CarePassType.directFree) {
      return CarePassStatus.directFree;
    }
    if (expiresAt == null) {
      return CarePassStatus.active;
    }
    final DateTime reference = now ?? DateTime.now();
    final Duration diff = expiresAt!.difference(reference);
    if (diff.inMilliseconds <= 0) {
      return CarePassStatus.expired;
    }
    final int days = (diff.inMilliseconds / Duration.millisecondsPerDay).ceil();
    if (days <= 15) {
      return CarePassStatus.expiringSoon;
    }
    return CarePassStatus.active;
  }

  bool hasFullProgramAccess({DateTime? now}) {
    final CarePassStatus eff = effectiveStatus(now: now);
    return eff == CarePassStatus.active || eff == CarePassStatus.expiringSoon;
  }

  factory CarePassModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final String rawType = map['pass_type']?.toString() ?? 'direct_free';
    CarePassType parsedType = CarePassType.directFree;
    if (rawType == 'clinic_sponsored') {
      parsedType = CarePassType.clinicSponsored;
    } else if (rawType == 'personal_pass') {
      parsedType = CarePassType.personalPass;
    }

    final String rawStatus = map['status']?.toString() ?? 'direct_free';
    CarePassStatus parsedStatus = CarePassStatus.directFree;
    if (rawStatus == 'active') {
      parsedStatus = CarePassStatus.active;
    } else if (rawStatus == 'expiring_soon') {
      parsedStatus = CarePassStatus.expiringSoon;
    } else if (rawStatus == 'expired') {
      parsedStatus = CarePassStatus.expired;
    } else if (rawStatus == 'unlinked') {
      parsedStatus = CarePassStatus.unlinked;
    }

    return CarePassModel(
      familyId: id ?? map['family_id']?.toString() ?? '',
      clinicPartnerId: map['clinic_partner_id']?.toString(),
      partnerCode: map['partner_code']?.toString(),
      passType: parsedType,
      payerType: map['payer_type']?.toString() ?? 'none',
      clinicSponsorName: map['clinic_sponsor_name']?.toString() ?? '',
      sponsoredDurationDays:
          (map['sponsored_duration_days'] as num?)?.toInt() ?? 180,
      startAt: _parseDate(map['start_at']),
      expiresAt: _parseDate(map['expires_at']),
      status: parsedStatus,
    );
  }
}

enum CareEventStatus {
  upcoming,
  dueSoon,
  booked,
  completed,
  postponed,
  unknown,
}

class ChildCareEventModel {
  const ChildCareEventModel({
    required this.childId,
    required this.familyId,
    required this.careEventId,
    required this.careEventType,
    required this.displayLabel,
    this.description = '',
    this.dobOrEdd,
    this.scheduleRegion = 'DEFAULT',
    this.recommendedWindowStart,
    this.recommendedWindowEnd,
    this.status = CareEventStatus.upcoming,
    this.confirmedDate,
    this.confirmationSource = 'parent',
    this.partnerClinicId,
    this.bookingUrl,
    this.lastReminderSentAt,
    this.nextReminderAt,
    this.notes = '',
  });

  final String childId;
  final String familyId;
  final String careEventId;
  final String careEventType;
  final String displayLabel;
  final String description;
  final DateTime? dobOrEdd;
  final String scheduleRegion;
  final DateTime? recommendedWindowStart;
  final DateTime? recommendedWindowEnd;
  final CareEventStatus status;
  final DateTime? confirmedDate;
  final String confirmationSource;
  final String? partnerClinicId;
  final String? bookingUrl;
  final DateTime? lastReminderSentAt;
  final DateTime? nextReminderAt;
  final String notes;

  String get statusWireName {
    switch (status) {
      case CareEventStatus.upcoming:
        return 'upcoming';
      case CareEventStatus.dueSoon:
        return 'due_soon';
      case CareEventStatus.booked:
        return 'booked';
      case CareEventStatus.completed:
        return 'completed';
      case CareEventStatus.postponed:
        return 'postponed';
      case CareEventStatus.unknown:
        return 'unknown';
    }
  }

  static CareEventStatus parseStatus(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'due_soon':
        return CareEventStatus.dueSoon;
      case 'booked':
        return CareEventStatus.booked;
      case 'completed':
        return CareEventStatus.completed;
      case 'postponed':
        return CareEventStatus.postponed;
      case 'unknown':
        return CareEventStatus.unknown;
      default:
        return CareEventStatus.upcoming;
    }
  }

  factory ChildCareEventModel.fromMap(Map<String, dynamic> map) {
    return ChildCareEventModel(
      childId: map['child_id']?.toString() ?? '',
      familyId: map['family_id']?.toString() ?? '',
      careEventId: map['care_event_id']?.toString() ?? '',
      careEventType: map['care_event_type']?.toString() ?? 'vaccination',
      displayLabel: map['display_label']?.toString() ?? 'Routine Care',
      description: map['description']?.toString() ?? '',
      dobOrEdd: _parseDate(map['dob_or_edd']),
      scheduleRegion: map['schedule_region']?.toString() ?? 'DEFAULT',
      recommendedWindowStart: _parseDate(map['recommended_window_start']),
      recommendedWindowEnd: _parseDate(map['recommended_window_end']),
      status: parseStatus(map['status']?.toString()),
      confirmedDate: _parseDate(map['confirmed_date']),
      confirmationSource: map['confirmation_source']?.toString() ?? 'parent',
      partnerClinicId: map['partner_clinic_id']?.toString(),
      bookingUrl: map['booking_url']?.toString(),
      lastReminderSentAt: _parseDate(map['last_reminder_sent_at']),
      nextReminderAt: _parseDate(map['next_reminder_at']),
      notes: map['notes']?.toString() ?? '',
    );
  }

  ChildCareEventModel copyWith({
    CareEventStatus? status,
    DateTime? confirmedDate,
    bool clearConfirmedDate = false,
    String? notes,
    String? partnerClinicId,
    String? bookingUrl,
  }) {
    return ChildCareEventModel(
      childId: childId,
      familyId: familyId,
      careEventId: careEventId,
      careEventType: careEventType,
      displayLabel: displayLabel,
      description: description,
      dobOrEdd: dobOrEdd,
      scheduleRegion: scheduleRegion,
      recommendedWindowStart: recommendedWindowStart,
      recommendedWindowEnd: recommendedWindowEnd,
      status: status ?? this.status,
      confirmedDate: clearConfirmedDate
          ? null
          : (confirmedDate ?? this.confirmedDate),
      confirmationSource: confirmationSource,
      partnerClinicId: partnerClinicId ?? this.partnerClinicId,
      bookingUrl: bookingUrl ?? this.bookingUrl,
      lastReminderSentAt: lastReminderSentAt,
      nextReminderAt: nextReminderAt,
      notes: notes ?? this.notes,
    );
  }
}

class ClinicVisitModel {
  const ClinicVisitModel({
    required this.visitId,
    required this.familyId,
    required this.childId,
    this.clinicPartnerId,
    this.visitType = 'opd',
    this.title = 'Clinic visit',
    this.dueAt,
    this.bookedAt,
    this.completedAt,
    this.status = 'upcoming',
    this.source = 'parent',
    this.notes = '',
  });

  final String visitId;
  final String familyId;
  final String childId;
  final String? clinicPartnerId;
  final String visitType;
  final String title;
  final DateTime? dueAt;
  final DateTime? bookedAt;
  final DateTime? completedAt;
  final String status;
  final String source;
  final String notes;

  factory ClinicVisitModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ClinicVisitModel(
      visitId: id ?? map['visit_id']?.toString() ?? '',
      familyId: map['family_id']?.toString() ?? '',
      childId: map['child_id']?.toString() ?? '',
      clinicPartnerId: map['clinic_partner_id']?.toString(),
      visitType: map['visit_type']?.toString() ?? 'opd',
      title: map['title']?.toString() ?? 'Clinic visit',
      dueAt: _parseDate(map['due_at']),
      bookedAt: _parseDate(map['booked_at']),
      completedAt: _parseDate(map['completed_at']),
      status: map['status']?.toString() ?? 'upcoming',
      source: map['source']?.toString() ?? 'parent',
      notes: map['notes']?.toString() ?? '',
    );
  }
}

class PreOpdBriefModel {
  const PreOpdBriefModel({
    required this.briefId,
    required this.familyId,
    required this.childId,
    this.clinicPartnerId,
    required this.sleepObservation,
    required this.feedingRoutineObservation,
    required this.topQuestion,
    required this.bullets,
    required this.summaryText,
    this.visitId,
    required this.createdAt,
  });

  final String briefId;
  final String familyId;
  final String childId;
  final String? clinicPartnerId;
  final String sleepObservation;
  final String feedingRoutineObservation;
  final String topQuestion;
  final List<String> bullets;
  final String summaryText;
  final String? visitId;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'brief_id': briefId,
      'family_id': familyId,
      'child_id': childId,
      'clinic_partner_id': clinicPartnerId,
      'sleep_observation': sleepObservation,
      'feeding_routine_observation': feedingRoutineObservation,
      'top_question': topQuestion,
      'bullets': bullets,
      'summary_text': summaryText,
      'visit_id': visitId,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  factory PreOpdBriefModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final List<String> parsedBullets =
        (map['bullets'] as List<dynamic>?)
            ?.map((dynamic e) => e.toString())
            .where((String s) => s.trim().isNotEmpty)
            .toList() ??
        <String>[];
    return PreOpdBriefModel(
      briefId: id ?? map['brief_id']?.toString() ?? '',
      familyId: map['family_id']?.toString() ?? '',
      childId: map['child_id']?.toString() ?? '',
      clinicPartnerId: map['clinic_partner_id']?.toString(),
      sleepObservation: map['sleep_observation']?.toString() ?? '',
      feedingRoutineObservation:
          map['feeding_routine_observation']?.toString() ?? '',
      topQuestion: map['top_question']?.toString() ?? '',
      bullets: parsedBullets,
      summaryText: map['summary_text']?.toString() ?? '',
      visitId: map['visit_id']?.toString(),
      createdAt: _parseDate(map['created_at']) ?? DateTime.now(),
    );
  }
}

class ProgramModuleItem {
  const ProgramModuleItem({
    required this.moduleId,
    required this.title,
    required this.durationLabel,
    required this.summary,
    required this.keyTakeaways,
    required this.isFreePreview,
  });

  final String moduleId;
  final String title;
  final String durationLabel;
  final String summary;
  final List<String> keyTakeaways;
  final bool isFreePreview;
}

class ProgramCatalogItem {
  const ProgramCatalogItem({
    required this.programId,
    required this.title,
    required this.subtitle,
    required this.ageBand,
    required this.freePreviewCount,
    required this.modules,
  });

  final String programId;
  final String title;
  final String subtitle;
  final String ageBand;
  final int freePreviewCount;
  final List<ProgramModuleItem> modules;
}

class ProgramEntitlementModel {
  const ProgramEntitlementModel({
    required this.familyId,
    required this.programId,
    required this.source,
    required this.fullAccess,
    this.unlockedUntil,
  });

  final String familyId;
  final String programId;
  final String source;
  final bool fullAccess;
  final DateTime? unlockedUntil;

  factory ProgramEntitlementModel.fromMap(Map<String, dynamic> map) {
    return ProgramEntitlementModel(
      familyId: map['family_id']?.toString() ?? '',
      programId: map['program_id']?.toString() ?? '',
      source: map['source']?.toString() ?? 'free_preview',
      fullAccess: map['full_access'] == true,
      unlockedUntil: _parseDate(map['unlocked_until']),
    );
  }
}

class ProgramProgressModel {
  const ProgramProgressModel({
    required this.familyId,
    required this.programId,
    this.lastModuleId = '',
    this.completedModuleIds = const <String>[],
    this.completion = 0.0,
    this.updatedAt,
  });

  final String familyId;
  final String programId;
  final String lastModuleId;
  final List<String> completedModuleIds;
  final double completion;
  final DateTime? updatedAt;

  factory ProgramProgressModel.fromMap(Map<String, dynamic> map) {
    return ProgramProgressModel(
      familyId: map['family_id']?.toString() ?? '',
      programId: map['program_id']?.toString() ?? '',
      lastModuleId: map['module_id']?.toString() ?? '',
      completedModuleIds:
          (map['completed_module_ids'] as List<dynamic>?)
              ?.map((dynamic e) => e.toString())
              .toList() ??
          <String>[],
      completion: (map['completion'] as num?)?.toDouble() ?? 0.0,
      updatedAt: _parseDate(map['updated_at']),
    );
  }
}

class ExpertBookingModel {
  const ExpertBookingModel({
    required this.bookingId,
    required this.familyId,
    required this.childId,
    required this.specialistId,
    required this.specialistName,
    required this.category,
    required this.language,
    required this.durationMinutes,
    required this.slotLabel,
    this.slotAt,
    this.bookingUrl = '',
    required this.amount,
    this.currency = 'INR',
    required this.commissionRate,
    required this.commissionAmount,
    required this.paymentStatus,
    required this.status,
    this.agreedNonMedicalPlan = '',
    required this.createdAt,
    this.completedAt,
  });

  final String bookingId;
  final String familyId;
  final String childId;
  final String specialistId;
  final String specialistName;
  final String category;
  final String language;
  final int durationMinutes;
  final String slotLabel;
  final DateTime? slotAt;
  final String bookingUrl;
  final double amount;
  final String currency;
  final double commissionRate;
  final double commissionAmount;
  final String paymentStatus;
  final String status;
  final String agreedNonMedicalPlan;
  final DateTime createdAt;
  final DateTime? completedAt;

  factory ExpertBookingModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ExpertBookingModel(
      bookingId: id ?? map['booking_id']?.toString() ?? '',
      familyId: map['family_id']?.toString() ?? '',
      childId: map['child_id']?.toString() ?? '',
      specialistId: map['specialist_id']?.toString() ?? '',
      specialistName:
          map['specialist_name']?.toString() ?? 'LovingBrain Specialist',
      category: map['category']?.toString() ?? 'Parent Coach',
      language: map['language']?.toString() ?? 'English',
      durationMinutes: (map['session_duration_minutes'] as num?)?.toInt() ?? 45,
      slotLabel: map['slot_label']?.toString() ?? '',
      slotAt: _parseDate(map['slot_at']),
      bookingUrl: map['booking_url']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currency: map['currency']?.toString() ?? 'INR',
      commissionRate: (map['commission_rate'] as num?)?.toDouble() ?? 0.2,
      commissionAmount: (map['commission_amount'] as num?)?.toDouble() ?? 0,
      paymentStatus: map['payment_status']?.toString() ?? 'external_checkout',
      status: map['status']?.toString() ?? 'requested',
      agreedNonMedicalPlan: map['agreed_non_medical_plan']?.toString() ?? '',
      createdAt: _parseDate(map['created_at']) ?? DateTime.now(),
      completedAt: _parseDate(map['completed_at']),
    );
  }
}

class CarePartnerSnapshot {
  const CarePartnerSnapshot({
    required this.carePass,
    this.clinicPartner,
    this.careEvents = const <ChildCareEventModel>[],
    this.visits = const <ClinicVisitModel>[],
    this.entitlements = const <String, ProgramEntitlementModel>{},
    this.programProgress = const <String, ProgramProgressModel>{},
    this.preOpdBriefs = const <PreOpdBriefModel>[],
    this.expertBookings = const <ExpertBookingModel>[],
  });

  final CarePassModel carePass;
  final ClinicPartnerModel? clinicPartner;
  final List<ChildCareEventModel> careEvents;
  final List<ClinicVisitModel> visits;
  final Map<String, ProgramEntitlementModel> entitlements;
  final Map<String, ProgramProgressModel> programProgress;
  final List<PreOpdBriefModel> preOpdBriefs;
  final List<ExpertBookingModel> expertBookings;

  bool get isLinkedToClinic =>
      carePass.isLinkedToClinic && clinicPartner != null;

  ChildCareEventModel? get primaryCareEvent {
    for (final ChildCareEventModel ev in careEvents) {
      if (ev.status == CareEventStatus.dueSoon ||
          ev.status == CareEventStatus.booked) {
        return ev;
      }
    }
    for (final ChildCareEventModel ev in careEvents) {
      if (ev.status == CareEventStatus.upcoming ||
          ev.status == CareEventStatus.postponed) {
        return ev;
      }
    }
    for (final ChildCareEventModel ev in careEvents) {
      if (ev.status == CareEventStatus.unknown) {
        return ev;
      }
    }
    return null;
  }

  ChildCareEventModel? get postVisitPromptEvent {
    final DateTime now = DateTime.now();
    for (final ChildCareEventModel ev in careEvents) {
      if (ev.status == CareEventStatus.booked &&
          ev.confirmedDate != null &&
          ev.confirmedDate!.isBefore(now)) {
        return ev;
      }
      if (ev.status == CareEventStatus.unknown) {
        return ev;
      }
    }
    return null;
  }
}
