class EssentialModel {
  List<EssentialNote>? _notes;
  List<String>? _attachments;

  EssentialModel({List<EssentialNote>? notes, List<String>? attachments}) {
    _notes = notes;
    _attachments = attachments;
  }

  EssentialModel.fromJson(Map<String, dynamic> json) {
    final dynamic rawNotes = json['notes'];
    if (rawNotes is List) {
      _notes = rawNotes
          .whereType<Map>()
          .map(
            (Map<dynamic, dynamic> e) =>
                EssentialNote.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    }

    final dynamic rawAttachments = json['attachments'];
    if (rawAttachments is List) {
      _attachments = rawAttachments
          .map((dynamic e) => e?.toString() ?? '')
          .where((String s) => s.isNotEmpty)
          .toList();
    }
  }

  // Getters
  List<EssentialNote>? get notes => _notes;
  List<String>? get attachments => _attachments;

  // CopyWith
  EssentialModel copyWith({
    List<EssentialNote>? notes,
    List<String>? attachments,
  }) => EssentialModel(
    notes: notes ?? _notes,
    attachments: attachments ?? _attachments,
  );

  // Convert to JSON
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> map = <String, dynamic>{};
    final List<EssentialNote>? notesList = _notes;
    if (notesList != null) {
      map['notes'] = notesList.map((EssentialNote e) => e.toJson()).toList();
    }
    final List<String>? attachmentsList = _attachments;
    if (attachmentsList != null) {
      map['attachments'] = attachmentsList;
    }
    return map;
  }
}

class EssentialNote {
  String? title;
  String? description;

  EssentialNote({this.title, this.description});

  EssentialNote.fromJson(Map<String, dynamic> json)
    : title = json['title']?.toString(),
      description = json['description']?.toString();

  Map<String, dynamic> toJson() => {'title': title, 'description': description};
}
