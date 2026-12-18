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

  factory SleepLogModel.fromDoc(DocumentSnapshot doc) {
    final Map<String, dynamic> data =
        (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    final Timestamp? dateTs = data['date'] as Timestamp?;
    final Timestamp? bedTs = data['bedTime'] as Timestamp?;
    final Timestamp? wakeTs = data['wakeTime'] as Timestamp?;
    final Timestamp? createdTs = data['createdAt'] as Timestamp?;

    final DateTime parsedDate = dateTs != null
        ? dateTs.toDate().toLocal()
        : DateTime.now();
    final DateTime parsedBed = bedTs != null
        ? bedTs.toDate().toLocal()
        : DateTime.now();
    final DateTime parsedWake = wakeTs != null
        ? wakeTs.toDate().toLocal()
        : DateTime.now();

    return SleepLogModel(
      id: doc.id,
      ref: doc.reference,
      date: parsedDate,
      bedTime: parsedBed,
      wakeTime: parsedWake,
      notes: data['notes'] as String?,
      fellAsleepTime: data['fellAsleepTime'] as String?,
      wokeUpTime: data['wokeUpTime'] as String?,
      isNightWaking: (data['isNightWaking'] as bool?) ?? false,
      isStillSleeping: (data['isStillSleeping'] as bool?) ?? false,
      isExplicitNap: (data['isExplicitNap'] as bool?) ?? false,
      sleepQualityIndex: (data['sleepQualityIndex'] as int?) ?? -1,
      durationMinutes: data['durationMinutes'] as int?,
      userId: data['userId'] as String?,
      caregiverName: (data['caregiverName'] as String?) ?? '',
      childId: data['childId'] as String?,
      createdAt: createdTs?.toDate().toLocal(),
    );
  }
}
