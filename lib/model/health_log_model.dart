import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

/// HealthLogModel stores non-diagnostic health context under `children/{childId}/health_logs`.
class HealthLogModel {
  final String? id;
  final DocumentReference? ref;
  final List<String>
  issues; // e.g. ["Fever", "Cough", "Cold", "Vomiting", "Loose stools", "Other"]
  final String notes; // Freeform notes
  final DateTime timestamp;
  final double? temperatureCelsius;
  final String onsetLabel; // e.g. "Just now", "Today", "Yesterday", "Earlier"
  final String caregiverName;
  final String? userId;
  final String? childId;
  final DateTime? createdAt;

  HealthLogModel({
    this.id,
    this.ref,
    required this.issues,
    required this.notes,
    required this.timestamp,
    this.temperatureCelsius,
    this.onsetLabel = '',
    this.caregiverName = '',
    this.userId,
    this.childId,
    this.createdAt,
  });

  HealthLogModel copyWith({
    String? id,
    DocumentReference? ref,
    List<String>? issues,
    String? notes,
    DateTime? timestamp,
    double? temperatureCelsius,
    bool clearTemperature = false,
    String? onsetLabel,
    String? caregiverName,
    String? userId,
    String? childId,
    DateTime? createdAt,
  }) {
    return HealthLogModel(
      id: id ?? this.id,
      ref: ref ?? this.ref,
      issues: issues ?? this.issues,
      notes: notes ?? this.notes,
      timestamp: timestamp ?? this.timestamp,
      temperatureCelsius: clearTemperature
          ? null
          : (temperatureCelsius ?? this.temperatureCelsius),
      onsetLabel: onsetLabel ?? this.onsetLabel,
      caregiverName: caregiverName ?? this.caregiverName,
      userId: userId ?? this.userId,
      childId: childId ?? this.childId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static String localizeIssue(String raw) {
    switch (raw.trim()) {
      case 'Fever':
        return AppLocale.trStatic(LocaleKeys.symptomFever, 'Fever');
      case 'Cough':
        return AppLocale.trStatic(LocaleKeys.symptomCough, 'Cough');
      case 'Cold':
        return AppLocale.trStatic(LocaleKeys.symptomCold, 'Cold');
      case 'Vomiting':
        return AppLocale.trStatic(LocaleKeys.symptomVomiting, 'Vomiting');
      case 'Loose stools':
        return AppLocale.trStatic(
          LocaleKeys.symptomLooseStools,
          'Loose stools',
        );
      case 'Teething':
        return AppLocale.trStatic(LocaleKeys.symptomTeething, 'Teething');
      case 'Rash':
        return AppLocale.trStatic(LocaleKeys.symptomRash, 'Rash');
      case 'Medication':
        return AppLocale.trStatic(LocaleKeys.symptomMedication, 'Medication');
      case 'Low appetite':
        return AppLocale.trStatic(
          LocaleKeys.symptomLowAppetite,
          'Low appetite',
        );
      case 'Breathing difficulty':
        return AppLocale.trStatic(
          LocaleKeys.symptomBreathingDifficulty,
          'Breathing difficulty',
        );
      case 'Other':
        return AppLocale.trStatic(LocaleKeys.otherLabel, 'Other');
      default:
        return raw;
    }
  }

  static String localizeOnset(String raw) {
    switch (raw.trim()) {
      case 'Just now':
        return AppLocale.trStatic(LocaleKeys.justNowLabel, 'Just now');
      case 'Today':
        return AppLocale.trStatic(LocaleKeys.todayLabel, 'Today');
      case 'Yesterday':
        return AppLocale.trStatic(LocaleKeys.yesterdayLabel, 'Yesterday');
      case 'Earlier':
        return AppLocale.trStatic(LocaleKeys.earlierLabel, 'Earlier');
      default:
        return raw;
    }
  }

  String formatMetadataLine() {
    final List<String> parts = <String>[];
    if (temperatureCelsius != null) {
      parts.add('${temperatureCelsius!.toStringAsFixed(1)}°C');
    }
    if (onsetLabel.trim().isNotEmpty) {
      final String localizedOnset = localizeOnset(onsetLabel);
      parts.add(
        AppLocale.trStatic(
          LocaleKeys.healthStartedOnset,
          'Started: $localizedOnset',
          namedArgs: <String, String>{'onset': localizedOnset},
        ),
      );
    }
    if (caregiverName.trim().isNotEmpty) {
      final String name = caregiverName.trim();
      parts.add(
        AppLocale.trStatic(
          LocaleKeys.addedByCaregiver,
          'Added by $name',
          namedArgs: <String, String>{'name': name},
        ),
      );
    }
    return parts.join(' · ');
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'issues': issues,
    'notes': notes,
    'timestamp': Timestamp.fromDate(timestamp.toUtc()),
    if (temperatureCelsius != null) 'temperatureCelsius': temperatureCelsius,
    if (onsetLabel.isNotEmpty) 'onsetLabel': onsetLabel,
    if (caregiverName.isNotEmpty) 'caregiverName': caregiverName,
    'userId': userId,
    'childId': childId,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  factory HealthLogModel.fromDoc(DocumentSnapshot doc) {
    final Map<String, dynamic> data =
        (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return HealthLogModel.fromMap(data, id: doc.id, ref: doc.reference);
  }

  factory HealthLogModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
    DocumentReference? ref,
  }) {
    final dynamic rawTime = map['timestamp'];
    DateTime parsedTime = DateTime.now();
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate().toLocal();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    }

    final dynamic rawCreatedAt = map['createdAt'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate().toLocal();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    }

    final List<dynamic>? rawIssues = map['issues'] as List<dynamic>?;
    final List<String> parsedIssues =
        rawIssues?.map((dynamic e) => e.toString()).toList() ?? <String>[];

    final num? rawTemp = map['temperatureCelsius'] as num?;

    return HealthLogModel(
      id: id,
      ref: ref,
      issues: parsedIssues,
      notes: (map['notes'] as String?) ?? '',
      timestamp: parsedTime,
      temperatureCelsius: rawTemp?.toDouble(),
      onsetLabel: (map['onsetLabel'] as String?) ?? '',
      caregiverName: (map['caregiverName'] as String?) ?? '',
      userId: map['userId'] as String?,
      childId: map['childId'] as String?,
      createdAt: parsedCreatedAt,
    );
  }
}
