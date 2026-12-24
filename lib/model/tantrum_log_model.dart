import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

/// TantrumLogModel stores meltdown/tantrum records under `children/{childId}/tantrum_logs`.
class TantrumLogModel {
  final String? id;
  final DocumentReference? ref;
  final String whatHappened;
  final String? time; // display time string, e.g. "05:20 PM"
  final DateTime timestamp; // actual event timestamp
  final double intensity; // 0.0 (Mild) to 1.0 (Intense)
  final List<String> triggers; // e.g. ["Tired", "Hungry", "Change in routine"]
  final String whatHelped; // e.g. "Quiet space"
  final String caregiverName;
  final String? userId;
  final String? childId;
  final DateTime? createdAt;

  TantrumLogModel({
    this.id,
    this.ref,
    required this.whatHappened,
    this.time,
    required this.timestamp,
    required this.intensity,
    required this.triggers,
    required this.whatHelped,
    this.caregiverName = '',
    this.userId,
    this.childId,
    this.createdAt,
  });

  TantrumLogModel copyWith({
    String? id,
    DocumentReference? ref,
    String? whatHappened,
    String? time,
    DateTime? timestamp,
    double? intensity,
    List<String>? triggers,
    String? whatHelped,
    String? caregiverName,
    String? userId,
    String? childId,
    DateTime? createdAt,
  }) {
    return TantrumLogModel(
      id: id ?? this.id,
      ref: ref ?? this.ref,
      whatHappened: whatHappened ?? this.whatHappened,
      time: time ?? this.time,
      timestamp: timestamp ?? this.timestamp,
      intensity: intensity ?? this.intensity,
      triggers: triggers ?? this.triggers,
      whatHelped: whatHelped ?? this.whatHelped,
      caregiverName: caregiverName ?? this.caregiverName,
      userId: userId ?? this.userId,
      childId: childId ?? this.childId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static String localizeTrigger(String raw) {
    switch (raw.trim()) {
      case 'Tired':
        return AppLocale.trStatic(LocaleKeys.parentStateTired, 'Tired');
      case 'Hungry':
        return AppLocale.trStatic(LocaleKeys.beforeOptHungry, 'Hungry');
      case 'Change in routine':
        return AppLocale.trStatic(
          LocaleKeys.beforeOptChangeInRoutine,
          'Change in routine',
        );
      case 'Wanted something':
        return AppLocale.trStatic(
          LocaleKeys.beforeOptWantedSomething,
          'Wanted something',
        );
      case 'Not sure':
        return AppLocale.trStatic(LocaleKeys.notSureOption, 'Not sure');
      case 'Tiredness':
        return AppLocale.trStatic(LocaleKeys.triggerTiredness, 'Tiredness');
      case 'Hunger':
        return AppLocale.trStatic(LocaleKeys.triggerHunger, 'Hunger');
      case 'Transitions':
        return AppLocale.trStatic(
          LocaleKeys.triggerTransitions,
          'Transitions',
        );
      case 'Overstimulation':
        return AppLocale.trStatic(
          LocaleKeys.triggerOverstimulation,
          'Overstimulation',
        );
      case 'Routine change':
        return AppLocale.trStatic(
          LocaleKeys.triggerRoutineChange,
          'Routine change',
        );
      default:
        return raw;
    }
  }

  static String localizeWhatHelped(String raw) {
    switch (raw.trim()) {
      case 'Holding close':
        return AppLocale.trStatic(
          LocaleKeys.strategyHoldingClose,
          'Holding close',
        );
      case 'Quiet space':
        return AppLocale.trStatic(LocaleKeys.strategyQuietSpace, 'Quiet space');
      case 'Distraction':
        return AppLocale.trStatic(LocaleKeys.strategyDistraction, 'Distraction');
      case 'Giving time':
        return AppLocale.trStatic(
          LocaleKeys.helpedOptGivingTime,
          'Giving time',
        );
      case 'Nothing yet':
        return AppLocale.trStatic(
          LocaleKeys.helpedOptNothingYet,
          'Nothing yet',
        );
      case 'Waiting it out':
        return AppLocale.trStatic(
          LocaleKeys.strategyWaitingItOut,
          'Waiting it out',
        );
      case 'Lowering stimulation':
        return AppLocale.trStatic(
          LocaleKeys.strategyLoweringStimulation,
          'Lowering stimulation',
        );
      case 'Quiet connection':
        return AppLocale.trStatic(
          LocaleKeys.strategyQuietConnection,
          'Quiet connection',
        );
      case 'Not sure':
      case 'not sure':
        return AppLocale.trStatic(LocaleKeys.notSureOption, 'Not sure');
      default:
        return raw;
    }
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'whatHappened': whatHappened,
    'time': time,
    'timestamp': Timestamp.fromDate(timestamp.toUtc()),
    'intensity': intensity,
    'triggers': triggers,
    'whatHelped': whatHelped,
    if (caregiverName.isNotEmpty) 'caregiverName': caregiverName,
    'userId': userId,
    'childId': childId,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  factory TantrumLogModel.fromDoc(DocumentSnapshot doc) {
    final Map<String, dynamic> data =
        (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return TantrumLogModel.fromMap(data, id: doc.id, ref: doc.reference);
  }

  factory TantrumLogModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
    DocumentReference? ref,
  }) {
    final dynamic rawTimestamp = map['timestamp'];
    DateTime parsedTimestamp = DateTime.now();
    if (rawTimestamp is Timestamp) {
      parsedTimestamp = rawTimestamp.toDate().toLocal();
    } else if (rawTimestamp is DateTime) {
      parsedTimestamp = rawTimestamp;
    } else if (rawTimestamp is String) {
      parsedTimestamp = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    }

    final dynamic rawCreatedAt = map['createdAt'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate().toLocal();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    }

    final List<dynamic>? rawTriggers = map['triggers'] as List<dynamic>?;
    final List<String> parsedTriggers =
        rawTriggers?.map((dynamic e) => e.toString()).toList() ?? <String>[];

    final double parsedIntensity =
        (map['intensity'] as num?)?.toDouble() ?? 0.5;

    return TantrumLogModel(
      id: id,
      ref: ref,
      whatHappened: (map['whatHappened'] as String?) ?? '',
      time: map['time'] as String?,
      timestamp: parsedTimestamp,
      intensity: parsedIntensity,
      triggers: parsedTriggers,
      whatHelped: (map['whatHelped'] as String?) ?? '',
      caregiverName: (map['caregiverName'] as String?) ?? '',
      userId: map['userId'] as String?,
      childId: map['childId'] as String?,
      createdAt: parsedCreatedAt,
    );
  }
}
