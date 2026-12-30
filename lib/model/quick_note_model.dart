import 'package:cloud_firestore/cloud_firestore.dart';

/// QuickNoteModel stores parent notes under `children/{childId}/quick_notes`.
/// Private parent notes (`isSharedFamilyNote == false`, default) remain private
/// to the author; only notes explicitly posted as shared family handover notes
/// (`isSharedFamilyNote == true`) appear in the Family hub.
class QuickNoteModel {
  final String? id;
  final DocumentReference? ref;
  final String note;
  final String? audioLocalPath;
  final String? audioNetworkPath;
  final int? audioDurationSeconds;
  final DateTime timestamp;
  final String? userId;
  final String? childId;
  final DateTime? createdAt;
  final String authorName;
  final bool isSharedFamilyNote;

  QuickNoteModel({
    this.id,
    this.ref,
    required this.note,
    this.audioLocalPath,
    this.audioNetworkPath,
    this.audioDurationSeconds,
    required this.timestamp,
    this.userId,
    this.childId,
    this.createdAt,
    this.authorName = '',
    this.isSharedFamilyNote = false,
  });

  QuickNoteModel copyWith({
    String? id,
    DocumentReference? ref,
    String? note,
    String? audioLocalPath,
    String? audioNetworkPath,
    int? audioDurationSeconds,
    DateTime? timestamp,
    String? userId,
    String? childId,
    DateTime? createdAt,
    String? authorName,
    bool? isSharedFamilyNote,
  }) {
    return QuickNoteModel(
      id: id ?? this.id,
      ref: ref ?? this.ref,
      note: note ?? this.note,
      audioLocalPath: audioLocalPath ?? this.audioLocalPath,
      audioNetworkPath: audioNetworkPath ?? this.audioNetworkPath,
      audioDurationSeconds: audioDurationSeconds ?? this.audioDurationSeconds,
      timestamp: timestamp ?? this.timestamp,
      userId: userId ?? this.userId,
      childId: childId ?? this.childId,
      createdAt: createdAt ?? this.createdAt,
      authorName: authorName ?? this.authorName,
      isSharedFamilyNote: isSharedFamilyNote ?? this.isSharedFamilyNote,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'note': note,
    if (audioLocalPath != null) 'audioLocalPath': audioLocalPath,
    if (audioNetworkPath != null) 'audioNetworkPath': audioNetworkPath,
    if (audioDurationSeconds != null)
      'audioDurationSeconds': audioDurationSeconds,
    'timestamp': Timestamp.fromDate(timestamp.toUtc()),
    'userId': userId,
    'childId': childId,
    'authorName': authorName,
    'isSharedFamilyNote': isSharedFamilyNote,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  factory QuickNoteModel.fromDoc(DocumentSnapshot doc) {
    final Map<String, dynamic> data =
        (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return QuickNoteModel.fromMap(data, id: doc.id, ref: doc.reference);
  }

  factory QuickNoteModel.fromMap(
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

    return QuickNoteModel(
      id: id,
      ref: ref,
      note: (map['note'] as String?) ?? '',
      audioLocalPath: map['audioLocalPath'] as String?,
      audioNetworkPath: map['audioNetworkPath'] as String?,
      audioDurationSeconds: map['audioDurationSeconds'] is int
          ? map['audioDurationSeconds'] as int
          : (map['audioDurationSeconds'] as num?)?.toInt(),
      timestamp: parsedTime,
      userId: map['userId'] as String?,
      childId: map['childId'] as String?,
      createdAt: parsedCreatedAt,
      authorName: (map['authorName'] as String?) ?? '',
      isSharedFamilyNote: map['isSharedFamilyNote'] == true,
    );
  }
}
