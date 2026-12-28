import 'package:cloud_firestore/cloud_firestore.dart';

/// SleepLogModel stores a sleep session under `children/{childId}/sleep_logs`.
class SleepLogModel {
  final String? id;
  final DocumentReference? ref;
  final DateTime date; // date only (midnight)
  final DateTime bedTime; // full DateTime (can be before/after midnight)
  final DateTime wakeTime; // full DateTime (can be next day)
  final String? notes;
  final String? fellAsleepTime; // display time string, e.g. "01:30 PM"
  final String? wokeUpTime; // display time string, e.g. "03:00 PM"
  final bool isNightWaking;
  final bool isStillSleeping;
  final bool isExplicitNap;
  final int sleepQualityIndex; // 0..4 (1 to 5 stars)
  final int? durationMinutes;
  final String? userId;
  final String caregiverName;
  final String? childId;
  final DateTime? createdAt;

  SleepLogModel({
    required this.id,
    this.ref,
    required this.date,
    required this.bedTime,
    required this.wakeTime,
    this.notes,
    this.fellAsleepTime,
    this.wokeUpTime,
    this.isNightWaking = false,
    this.isStillSleeping = false,
    this.isExplicitNap = false,
    this.sleepQualityIndex = -1,
    this.durationMinutes,
    this.userId,
    this.caregiverName = '',
    this.childId,
    this.createdAt,
  });

  bool get isNap {
    if (isExplicitNap) {
      return true;
    }
    if (isStillSleeping) {
      return false;
    }
    final int dur = durationMinutes ?? wakeTime.difference(bedTime).inMinutes;
    return wakeTime.hour >= 9 && wakeTime.hour <= 18 && dur <= 240;
  }

  SleepLogModel copyWith({
    String? id,
    DocumentReference? ref,
    DateTime? date,
    DateTime? bedTime,
    DateTime? wakeTime,
    String? notes,
    String? fellAsleepTime,
    String? wokeUpTime,
    bool? isNightWaking,
    bool? isStillSleeping,
    bool? isExplicitNap,
    int? sleepQualityIndex,
    int? durationMinutes,
    String? userId,
    String? caregiverName,
    String? childId,
    DateTime? createdAt,
  }) {
    return SleepLogModel(
      id: id ?? this.id,
      ref: ref ?? this.ref,
      date: date ?? this.date,
      bedTime: bedTime ?? this.bedTime,
      wakeTime: wakeTime ?? this.wakeTime,
      notes: notes ?? this.notes,
      fellAsleepTime: fellAsleepTime ?? this.fellAsleepTime,
      wokeUpTime: wokeUpTime ?? this.wokeUpTime,
      isNightWaking: isNightWaking ?? this.isNightWaking,
      isStillSleeping: isStillSleeping ?? this.isStillSleeping,
      isExplicitNap: isExplicitNap ?? this.isExplicitNap,
      sleepQualityIndex: sleepQualityIndex ?? this.sleepQualityIndex,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      userId: userId ?? this.userId,
      caregiverName: caregiverName ?? this.caregiverName,
      childId: childId ?? this.childId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
    'bedTime': Timestamp.fromDate(bedTime.toUtc()),
    'wakeTime': Timestamp.fromDate(wakeTime.toUtc()),
    'notes': notes,
    'fellAsleepTime': fellAsleepTime,
    'wokeUpTime': wokeUpTime,
    'isNightWaking': isNightWaking,
    'isStillSleeping': isStillSleeping,
    'isExplicitNap': isExplicitNap,
    'sleepQualityIndex': sleepQualityIndex,
    'durationMinutes': isStillSleeping
        ? 0
        : (durationMinutes ?? wakeTime.difference(bedTime).inMinutes),
    'userId': userId,
    'caregiverName': caregiverName,
    'childId': childId,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  static DateTime? _parseDateTime(dynamic raw) {
    if (raw is Timestamp) return raw.toDate().toLocal();
    if (raw is DateTime) return raw.toLocal();
    if (raw is String) return DateTime.tryParse(raw)?.toLocal();
    return null;
  }

  static int? _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static bool _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final String normalized = raw.trim().toLowerCase();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }

  factory SleepLogModel.fromMap(
    Map<String, dynamic> data, {
    String? id,
    DocumentReference? ref,
  }) {
    final DateTime parsedDate = _parseDateTime(data['date']) ?? DateTime.now();
    final DateTime parsedBed =
        _parseDateTime(data['bedTime']) ?? DateTime.now();
    final DateTime parsedWake =
        _parseDateTime(data['wakeTime']) ?? DateTime.now();

    return SleepLogModel(
      id: id,
      ref: ref,
      date: parsedDate,
      bedTime: parsedBed,
      wakeTime: parsedWake,
      notes: data['notes']?.toString(),
      fellAsleepTime: data['fellAsleepTime']?.toString(),
      wokeUpTime: data['wokeUpTime']?.toString(),
      isNightWaking: _parseBool(data['isNightWaking']),
      isStillSleeping: _parseBool(data['isStillSleeping']),
      isExplicitNap: _parseBool(data['isExplicitNap']),
      sleepQualityIndex: _parseInt(data['sleepQualityIndex']) ?? -1,
      durationMinutes: _parseInt(data['durationMinutes']),
      userId: data['userId']?.toString(),
      caregiverName: data['caregiverName']?.toString() ?? '',
      childId: data['childId']?.toString(),
      createdAt: _parseDateTime(data['createdAt']),
    );
  }

  factory SleepLogModel.fromDoc(DocumentSnapshot doc) {
    final Map<String, dynamic> data = (doc.data() is Map<String, dynamic>)
        ? doc.data() as Map<String, dynamic>
        : (doc.data() is Map
              ? Map<String, dynamic>.from(doc.data() as Map)
              : <String, dynamic>{});
    return SleepLogModel.fromMap(data, id: doc.id, ref: doc.reference);
  }
}
