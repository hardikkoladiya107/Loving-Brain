import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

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
      name:
          map['name']?.toString() ??
          AppLocale.trStatic(LocaleKeys.partnerClinicDefault, 'Partner Clinic'),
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

enum StageVisitStatus { notBooked, booked, attended, notYet, rescheduled }

enum StageCompletionStatus { open, partiallyComplete, complete }

enum VaccineDoseStatus { given, deferred, notGiven, unknown }

class RoutineVaccineItemModel {
  const RoutineVaccineItemModel({
    required this.doseId,
    required this.displayName,
    this.timingRule = '',
    this.applicability = 'all',
    this.active = true,
  });

  final String doseId;
  final String displayName;
  final String timingRule;
  final String applicability;
  final bool active;

  factory RoutineVaccineItemModel.fromMap(Map<String, dynamic> map) {
    return RoutineVaccineItemModel(
      doseId: map['dose_id']?.toString() ?? '',
      displayName: map['display_name']?.toString() ?? '',
      timingRule: map['timing_rule']?.toString() ?? '',
      applicability: map['applicability']?.toString() ?? 'all',
      active: map['active'] != false,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'dose_id': doseId,
      'display_name': displayName,
      'timing_rule': timingRule,
      'applicability': applicability,
      'active': active,
    };
  }
}

class OptionalChildVaccineModel {
  const OptionalChildVaccineModel({
    required this.optionalVaccineId,
    required this.childId,
    required this.familyId,
    required this.vaccineName,
    this.doctorNote = '',
    this.remindMe = false,
    this.reminderDate,
    this.addedToPreOpd = false,
    this.createdAt,
    this.updatedAt,
  });

  static const List<String> commonSuggestions = <String>[
    'Influenza (Flu)',
    'Typhoid Conjugate (TCV)',
    'Hepatitis A',
    'Varicella (Chickenpox)',
    'Meningococcal',
    'Rotavirus catch-up',
  ];

  static String localizeSuggestion(String raw) {
    switch (raw.trim()) {
      case 'Influenza (Flu)':
        return AppLocale.trStatic(
          LocaleKeys.vaccineInfluenza,
          'Influenza (Flu)',
        );
      case 'Typhoid Conjugate (TCV)':
        return AppLocale.trStatic(
          LocaleKeys.vaccineTyphoidTcv,
          'Typhoid Conjugate (TCV)',
        );
      case 'Hepatitis A':
        return AppLocale.trStatic(LocaleKeys.vaccineHepatitisA, 'Hepatitis A');
      case 'Varicella (Chickenpox)':
        return AppLocale.trStatic(
          LocaleKeys.vaccineVaricella,
          'Varicella (Chickenpox)',
        );
      case 'Meningococcal':
        return AppLocale.trStatic(
          LocaleKeys.vaccineMeningococcal,
          'Meningococcal',
        );
      case 'Rotavirus catch-up':
        return AppLocale.trStatic(
          LocaleKeys.vaccineRotavirusCatchup,
          'Rotavirus catch-up',
        );
      default:
        return raw;
    }
  }

  final String optionalVaccineId;
  final String childId;
  final String familyId;
  final String vaccineName;
  final String doctorNote;
  final bool remindMe;
  final DateTime? reminderDate;
  final bool addedToPreOpd;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory OptionalChildVaccineModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
  }) {
    return OptionalChildVaccineModel(
      optionalVaccineId: id ?? map['optional_vaccine_id']?.toString() ?? '',
      childId: map['child_id']?.toString() ?? '',
      familyId: map['family_id']?.toString() ?? '',
      vaccineName: map['vaccine_name']?.toString() ?? '',
      doctorNote: map['doctor_note']?.toString() ?? '',
      remindMe: map['remind_me'] == true,
      reminderDate: _parseDate(map['reminder_date']),
      addedToPreOpd: map['added_to_pre_opd'] == true,
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'optional_vaccine_id': optionalVaccineId,
      'child_id': childId,
      'family_id': familyId,
      'vaccine_name': vaccineName,
      'doctor_note': doctorNote,
      'remind_me': remindMe,
      'reminder_date': reminderDate != null
          ? Timestamp.fromDate(reminderDate!)
          : null,
      'added_to_pre_opd': addedToPreOpd,
      'created_at': Timestamp.fromDate(createdAt ?? DateTime.now()),
      'updated_at': Timestamp.fromDate(updatedAt ?? DateTime.now()),
    };
  }
}

class ChildCareEventModel {
  const ChildCareEventModel({
    required this.childId,
    required this.familyId,
    required this.careEventId,
    required this.careEventType,
    required this.displayLabel,
    this.stageId = '',
    this.description = '',
    this.dobOrEdd,
    this.scheduleRegion = 'DEFAULT',
    this.scheduleVersion = 'IN-UIP-2025-26',
    this.sourceReference = '',
    this.jeEnabled = false,
    this.dueSoonDaysBefore = 14,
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
    this.items = const <RoutineVaccineItemModel>[],
    this.visitStatus = StageVisitStatus.notBooked,
    this.visitAttendedAt,
    this.confirmedAppointmentAt,
    this.doseStatusMap = const <String, VaccineDoseStatus>{},
    this.doseGivenAt = const <String, DateTime>{},
    this.doseFollowupDates = const <String, DateTime>{},
    this.deferredDoseIds = const <String>[],
    this.clinicConfirmedFollowupAt,
    this.stageStatus = StageCompletionStatus.open,
  });

  final String childId;
  final String familyId;
  final String careEventId;
  final String stageId;
  final String careEventType;
  final String displayLabel;
  final String description;
  final DateTime? dobOrEdd;
  final String scheduleRegion;
  final String scheduleVersion;
  final String sourceReference;
  final bool jeEnabled;
  final int dueSoonDaysBefore;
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
  final List<RoutineVaccineItemModel> items;
  final StageVisitStatus visitStatus;
  final DateTime? visitAttendedAt;
  final DateTime? confirmedAppointmentAt;
  final Map<String, VaccineDoseStatus> doseStatusMap;
  final Map<String, DateTime> doseGivenAt;
  final Map<String, DateTime> doseFollowupDates;
  final List<String> deferredDoseIds;
  final DateTime? clinicConfirmedFollowupAt;
  final StageCompletionStatus stageStatus;

  String get resolvedStageId => stageId.isNotEmpty ? stageId : careEventId;

  DateTime? get effectiveConfirmedAppointment =>
      confirmedAppointmentAt ??
      (visitStatus == StageVisitStatus.booked ? confirmedDate : null);

  bool get isFullyDone {
    if (stageStatus == StageCompletionStatus.complete) {
      return true;
    }
    if (items.isNotEmpty) {
      return items.every(
        (RoutineVaccineItemModel item) =>
            doseStatusFor(item.doseId) == VaccineDoseStatus.given,
      );
    }
    return status == CareEventStatus.completed;
  }

  bool get isPartiallyComplete =>
      !isFullyDone &&
      (stageStatus == StageCompletionStatus.partiallyComplete ||
          visitStatus == StageVisitStatus.attended ||
          deferredDoseIds.isNotEmpty);

  VaccineDoseStatus doseStatusFor(String doseId) =>
      doseStatusMap[doseId] ?? VaccineDoseStatus.unknown;

  List<RoutineVaccineItemModel> get openDoses => items
      .where(
        (RoutineVaccineItemModel item) =>
            doseStatusFor(item.doseId) != VaccineDoseStatus.given,
      )
      .toList();

  List<RoutineVaccineItemModel> get givenDoses => items
      .where(
        (RoutineVaccineItemModel item) =>
            doseStatusFor(item.doseId) == VaccineDoseStatus.given,
      )
      .toList();

  bool needsPostVisitPrompt({DateTime? now}) {
    if (isFullyDone ||
        visitStatus == StageVisitStatus.attended ||
        visitStatus == StageVisitStatus.rescheduled) {
      return false;
    }
    final DateTime reference = now ?? DateTime.now();
    final DateTime? appt = effectiveConfirmedAppointment;
    if (visitStatus == StageVisitStatus.booked &&
        appt != null &&
        appt.isBefore(reference)) {
      return true;
    }
    if (status == CareEventStatus.unknown ||
        visitStatus == StageVisitStatus.notYet) {
      return true;
    }
    if (recommendedWindowEnd != null &&
        recommendedWindowEnd!.isBefore(reference)) {
      return true;
    }
    return false;
  }

  bool shouldShowTodayReminder({DateTime? now}) {
    if (isFullyDone) {
      return false;
    }
    if (isPartiallyComplete ||
        status == CareEventStatus.dueSoon ||
        status == CareEventStatus.booked ||
        status == CareEventStatus.unknown ||
        status == CareEventStatus.postponed) {
      return true;
    }
    if (recommendedWindowStart == null) {
      return true;
    }
    final DateTime reference = now ?? DateTime.now();
    final int daysUntil = recommendedWindowStart!.difference(reference).inDays;
    return daysUntil <= dueSoonDaysBefore;
  }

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

  static String visitStatusToWire(StageVisitStatus value) {
    switch (value) {
      case StageVisitStatus.notBooked:
        return 'not_booked';
      case StageVisitStatus.booked:
        return 'booked';
      case StageVisitStatus.attended:
        return 'attended';
      case StageVisitStatus.notYet:
        return 'not_yet';
      case StageVisitStatus.rescheduled:
        return 'rescheduled';
    }
  }

  static StageVisitStatus parseVisitStatus(
    String? raw, {
    CareEventStatus? fallbackStatus,
  }) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'booked':
        return StageVisitStatus.booked;
      case 'attended':
        return StageVisitStatus.attended;
      case 'not_yet':
        return StageVisitStatus.notYet;
      case 'rescheduled':
        return StageVisitStatus.rescheduled;
      case 'not_booked':
        return StageVisitStatus.notBooked;
      default:
        if (fallbackStatus == CareEventStatus.booked) {
          return StageVisitStatus.booked;
        }
        if (fallbackStatus == CareEventStatus.completed) {
          return StageVisitStatus.attended;
        }
        if (fallbackStatus == CareEventStatus.postponed) {
          return StageVisitStatus.rescheduled;
        }
        if (fallbackStatus == CareEventStatus.unknown) {
          return StageVisitStatus.notYet;
        }
        return StageVisitStatus.notBooked;
    }
  }

  static StageCompletionStatus parseStageStatus(
    String? raw, {
    CareEventStatus? fallbackStatus,
  }) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'complete':
      case 'completed':
        return StageCompletionStatus.complete;
      case 'partially_complete':
        return StageCompletionStatus.partiallyComplete;
      case 'open':
        return StageCompletionStatus.open;
      default:
        if (fallbackStatus == CareEventStatus.completed) {
          return StageCompletionStatus.complete;
        }
        return StageCompletionStatus.open;
    }
  }

  static String doseStatusToWire(VaccineDoseStatus value) {
    switch (value) {
      case VaccineDoseStatus.given:
        return 'given';
      case VaccineDoseStatus.deferred:
        return 'deferred';
      case VaccineDoseStatus.notGiven:
        return 'not_given';
      case VaccineDoseStatus.unknown:
        return 'unknown';
    }
  }

  static VaccineDoseStatus parseDoseStatus(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'given':
        return VaccineDoseStatus.given;
      case 'deferred':
        return VaccineDoseStatus.deferred;
      case 'not_given':
        return VaccineDoseStatus.notGiven;
      default:
        return VaccineDoseStatus.unknown;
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
    final CareEventStatus parsedStatus = parseStatus(map['status']?.toString());
    final StageVisitStatus parsedVisit = parseVisitStatus(
      map['visit_status']?.toString(),
      fallbackStatus: parsedStatus,
    );
    final StageCompletionStatus parsedStage = parseStageStatus(
      map['stage_status']?.toString(),
      fallbackStatus: parsedStatus,
    );

    final List<RoutineVaccineItemModel> parsedItems =
        (map['items'] as List<dynamic>?)
            ?.whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> raw) => RoutineVaccineItemModel.fromMap(
                Map<String, dynamic>.from(raw),
              ),
            )
            .where((RoutineVaccineItemModel item) => item.doseId.isNotEmpty)
            .toList() ??
        const <RoutineVaccineItemModel>[];

    final Map<String, VaccineDoseStatus> parsedDoseMap =
        <String, VaccineDoseStatus>{};
    final dynamic rawDoseMap = map['dose_status_map'];
    if (rawDoseMap is Map) {
      rawDoseMap.forEach((dynamic k, dynamic v) {
        parsedDoseMap[k.toString()] = parseDoseStatus(v?.toString());
      });
    }

    final Map<String, DateTime> parsedDoseGivenAt = <String, DateTime>{};
    final dynamic rawDoseGiven = map['dose_given_at'];
    if (rawDoseGiven is Map) {
      rawDoseGiven.forEach((dynamic k, dynamic v) {
        final DateTime? dt = _parseDate(v);
        if (dt != null) {
          parsedDoseGivenAt[k.toString()] = dt;
        }
      });
    }

    final Map<String, DateTime> parsedDoseFollowup = <String, DateTime>{};
    final dynamic rawDoseFollowup = map['dose_followup_dates'];
    if (rawDoseFollowup is Map) {
      rawDoseFollowup.forEach((dynamic k, dynamic v) {
        final DateTime? dt = _parseDate(v);
        if (dt != null) {
          parsedDoseFollowup[k.toString()] = dt;
        }
      });
    }

    final List<String> parsedDeferred =
        (map['deferred_dose_ids'] as List<dynamic>?)
            ?.map((dynamic e) => e.toString())
            .where((String id) => id.isNotEmpty)
            .toList() ??
        const <String>[];

    final String rawEventId = map['care_event_id']?.toString() ?? '';
    final String rawStageId = map['stage_id']?.toString() ?? rawEventId;

    return ChildCareEventModel(
      childId: map['child_id']?.toString() ?? '',
      familyId: map['family_id']?.toString() ?? '',
      careEventId: rawEventId.isNotEmpty ? rawEventId : rawStageId,
      stageId: rawStageId,
      careEventType: map['care_event_type']?.toString() ?? 'vaccination',
      displayLabel:
          map['display_label']?.toString() ??
          AppLocale.trStatic(LocaleKeys.routineCareLabel, 'Routine Care'),
      description: map['description']?.toString() ?? '',
      dobOrEdd: _parseDate(map['dob_or_edd']),
      scheduleRegion: map['schedule_region']?.toString() ?? 'DEFAULT',
      scheduleVersion: map['schedule_version']?.toString() ?? 'IN-UIP-2025-26',
      sourceReference: map['source_reference']?.toString() ?? '',
      jeEnabled: map['je_enabled'] == true,
      dueSoonDaysBefore: (map['due_soon_days_before'] as num?)?.toInt() ?? 14,
      recommendedWindowStart: _parseDate(map['recommended_window_start']),
      recommendedWindowEnd: _parseDate(map['recommended_window_end']),
      status: parsedStatus,
      confirmedDate: _parseDate(map['confirmed_date']),
      confirmationSource: map['confirmation_source']?.toString() ?? 'parent',
      partnerClinicId: map['partner_clinic_id']?.toString(),
      bookingUrl: map['booking_url']?.toString(),
      lastReminderSentAt: _parseDate(map['last_reminder_sent_at']),
      nextReminderAt: _parseDate(map['next_reminder_at']),
      notes: map['notes']?.toString() ?? '',
      items: parsedItems,
      visitStatus: parsedVisit,
      visitAttendedAt: _parseDate(map['visit_attended_at']),
      confirmedAppointmentAt: _parseDate(map['confirmed_appointment_at']),
      doseStatusMap: parsedDoseMap,
      doseGivenAt: parsedDoseGivenAt,
      doseFollowupDates: parsedDoseFollowup,
      deferredDoseIds: parsedDeferred,
      clinicConfirmedFollowupAt: _parseDate(
        map['clinic_confirmed_followup_at'],
      ),
      stageStatus: parsedStage,
    );
  }

  ChildCareEventModel copyWith({
    CareEventStatus? status,
    DateTime? confirmedDate,
    bool clearConfirmedDate = false,
    String? notes,
    String? partnerClinicId,
    String? bookingUrl,
    List<RoutineVaccineItemModel>? items,
    StageVisitStatus? visitStatus,
    DateTime? visitAttendedAt,
    DateTime? confirmedAppointmentAt,
    Map<String, VaccineDoseStatus>? doseStatusMap,
    Map<String, DateTime>? doseGivenAt,
    Map<String, DateTime>? doseFollowupDates,
    List<String>? deferredDoseIds,
    DateTime? clinicConfirmedFollowupAt,
    bool clearClinicFollowup = false,
    StageCompletionStatus? stageStatus,
  }) {
    return ChildCareEventModel(
      childId: childId,
      familyId: familyId,
      careEventId: careEventId,
      stageId: stageId,
      careEventType: careEventType,
      displayLabel: displayLabel,
      description: description,
      dobOrEdd: dobOrEdd,
      scheduleRegion: scheduleRegion,
      scheduleVersion: scheduleVersion,
      sourceReference: sourceReference,
      jeEnabled: jeEnabled,
      dueSoonDaysBefore: dueSoonDaysBefore,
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
      items: items ?? this.items,
      visitStatus: visitStatus ?? this.visitStatus,
      visitAttendedAt: visitAttendedAt ?? this.visitAttendedAt,
      confirmedAppointmentAt:
          confirmedAppointmentAt ?? this.confirmedAppointmentAt,
      doseStatusMap: doseStatusMap ?? this.doseStatusMap,
      doseGivenAt: doseGivenAt ?? this.doseGivenAt,
      doseFollowupDates: doseFollowupDates ?? this.doseFollowupDates,
      deferredDoseIds: deferredDoseIds ?? this.deferredDoseIds,
      clinicConfirmedFollowupAt: clearClinicFollowup
          ? null
          : (clinicConfirmedFollowupAt ?? this.clinicConfirmedFollowupAt),
      stageStatus: stageStatus ?? this.stageStatus,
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
    this.suggestedNextVisitAt,
    this.status = 'upcoming',
    this.source = 'parent',
    this.notes = '',
    this.doctorAdvice = '',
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
  final DateTime? suggestedNextVisitAt;
  final String status;
  final String source;
  final String notes;
  final String doctorAdvice;

  bool get isClinicVerified => source.trim().toLowerCase() == 'clinic';

  ClinicVisitModel copyWith({
    String? visitId,
    String? familyId,
    String? childId,
    String? clinicPartnerId,
    String? visitType,
    String? title,
    DateTime? dueAt,
    DateTime? bookedAt,
    DateTime? completedAt,
    DateTime? suggestedNextVisitAt,
    bool clearSuggestedNextVisitAt = false,
    String? status,
    String? source,
    String? notes,
    String? doctorAdvice,
  }) {
    return ClinicVisitModel(
      visitId: visitId ?? this.visitId,
      familyId: familyId ?? this.familyId,
      childId: childId ?? this.childId,
      clinicPartnerId: clinicPartnerId ?? this.clinicPartnerId,
      visitType: visitType ?? this.visitType,
      title: title ?? this.title,
      dueAt: dueAt ?? this.dueAt,
      bookedAt: bookedAt ?? this.bookedAt,
      completedAt: completedAt ?? this.completedAt,
      suggestedNextVisitAt: clearSuggestedNextVisitAt
          ? null
          : (suggestedNextVisitAt ?? this.suggestedNextVisitAt),
      status: status ?? this.status,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      doctorAdvice: doctorAdvice ?? this.doctorAdvice,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'visit_id': visitId,
      'family_id': familyId,
      'child_id': childId,
      'clinic_partner_id': clinicPartnerId,
      'visit_type': visitType,
      'title': title,
      if (dueAt != null) 'due_at': Timestamp.fromDate(dueAt!),
      if (bookedAt != null) 'booked_at': Timestamp.fromDate(bookedAt!),
      if (completedAt != null) 'completed_at': Timestamp.fromDate(completedAt!),
      if (suggestedNextVisitAt != null)
        'suggested_next_visit_at': Timestamp.fromDate(suggestedNextVisitAt!),
      'status': status,
      'source': source,
      'notes': notes,
      'doctor_advice': doctorAdvice,
    };
  }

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
      suggestedNextVisitAt: _parseDate(map['suggested_next_visit_at']),
      status: map['status']?.toString() ?? 'upcoming',
      source: map['source']?.toString() ?? 'parent',
      notes: map['notes']?.toString() ?? '',
      doctorAdvice: map['doctor_advice']?.toString() ?? '',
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
          map['specialist_name']?.toString() ??
          AppLocale.trStatic(
            LocaleKeys.lovingBrainSpecialist,
            'LovingBrain Specialist',
          ),
      category:
          map['category']?.toString() ??
          AppLocale.trStatic(LocaleKeys.parentCoachLabel, 'Parent Coach'),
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
    this.optionalVaccines = const <OptionalChildVaccineModel>[],
  });

  final CarePassModel carePass;
  final ClinicPartnerModel? clinicPartner;
  final List<ChildCareEventModel> careEvents;
  final List<ClinicVisitModel> visits;
  final Map<String, ProgramEntitlementModel> entitlements;
  final Map<String, ProgramProgressModel> programProgress;
  final List<PreOpdBriefModel> preOpdBriefs;
  final List<ExpertBookingModel> expertBookings;
  final List<OptionalChildVaccineModel> optionalVaccines;

  bool get isLinkedToClinic =>
      carePass.isLinkedToClinic && clinicPartner != null;

  List<ChildCareEventModel> get nextUpEvents {
    final List<ChildCareEventModel> list = careEvents
        .where((ChildCareEventModel ev) => !ev.isFullyDone)
        .toList();
    list.sort((ChildCareEventModel a, ChildCareEventModel b) {
      final int pa = _priorityRank(a);
      final int pb = _priorityRank(b);
      if (pa != pb) {
        return pa.compareTo(pb);
      }
      final DateTime da = a.recommendedWindowStart ?? DateTime(2100);
      final DateTime db = b.recommendedWindowStart ?? DateTime(2100);
      return da.compareTo(db);
    });
    return list;
  }

  List<ChildCareEventModel> get doneEvents =>
      careEvents.where((ChildCareEventModel ev) => ev.isFullyDone).toList();

  static int _priorityRank(ChildCareEventModel ev) {
    if (ev.isPartiallyComplete) {
      return 0;
    }
    if (ev.status == CareEventStatus.dueSoon ||
        ev.status == CareEventStatus.booked) {
      return 1;
    }
    if (ev.status == CareEventStatus.unknown) {
      return 2;
    }
    if (ev.status == CareEventStatus.postponed ||
        ev.status == CareEventStatus.upcoming) {
      return 3;
    }
    return 4;
  }

  ChildCareEventModel? get primaryCareEvent {
    final List<ChildCareEventModel> openList = nextUpEvents;
    if (openList.isEmpty) {
      return null;
    }
    return openList.first;
  }

  ChildCareEventModel? get postVisitPromptEvent {
    final DateTime now = DateTime.now();
    for (final ChildCareEventModel ev in careEvents) {
      if (ev.needsPostVisitPrompt(now: now)) {
        return ev;
      }
    }
    return null;
  }

  CarePartnerSnapshot copyWith({
    CarePassModel? carePass,
    ClinicPartnerModel? clinicPartner,
    List<ChildCareEventModel>? careEvents,
    List<ClinicVisitModel>? visits,
    Map<String, ProgramEntitlementModel>? entitlements,
    Map<String, ProgramProgressModel>? programProgress,
    List<PreOpdBriefModel>? preOpdBriefs,
    List<ExpertBookingModel>? expertBookings,
    List<OptionalChildVaccineModel>? optionalVaccines,
  }) {
    return CarePartnerSnapshot(
      carePass: carePass ?? this.carePass,
      clinicPartner: clinicPartner ?? this.clinicPartner,
      careEvents: careEvents ?? this.careEvents,
      visits: visits ?? this.visits,
      entitlements: entitlements ?? this.entitlements,
      programProgress: programProgress ?? this.programProgress,
      preOpdBriefs: preOpdBriefs ?? this.preOpdBriefs,
      expertBookings: expertBookings ?? this.expertBookings,
      optionalVaccines: optionalVaccines ?? this.optionalVaccines,
    );
  }
}
