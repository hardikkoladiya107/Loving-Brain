import 'package:cloud_firestore/cloud_firestore.dart';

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

  String formatMetadataLine() {
    final List<String> parts = <String>[];
    if (temperatureCelsius != null) {
      parts.add('${temperatureCelsius!.toStringAsFixed(1)}°C');
    }
    if (onsetLabel.trim().isNotEmpty) {
      parts.add('Started: ${onsetLabel.trim()}');
    }
    if (caregiverName.trim().isNotEmpty) {
      parts.add('Added by ${caregiverName.trim()}');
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
