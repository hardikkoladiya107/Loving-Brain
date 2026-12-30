/// Model representing granular caregiver access permissions per V2 spec (Screen 58 & Family handoff).
/// Rules:
/// - Sleep, Behaviour, Plans, Feeding, Vaccination, Child essentials, Family notes are
///   configurable before & after invite acceptance.
/// - Health notes and mentorship summaries remain private unless explicitly enabled.
/// - Grandparent role defaults to sleep and plans only.
/// - Parent private notes/reflections, mood, and Brainy AI chats are NEVER shared under any circumstances.
class CaregiverPermissionsModel {
  final String caregiverEmail;
  final String? name;
  final String role;
  final bool canViewSleep;
  final bool canViewFeeding;
  final bool canViewBehaviour;
  final bool canViewHealthNotes;
  final bool canViewVaccination;
  final bool canViewPlans;
  final bool canViewChildEssentials;
  final bool canViewFamilyNotes;
  final bool canViewMentorSummaries;

  const CaregiverPermissionsModel({
    required this.caregiverEmail,
    this.name,
    this.role = 'partner',
    this.canViewSleep = true,
    this.canViewFeeding = true,
    this.canViewBehaviour = true,
    this.canViewHealthNotes = false,
    this.canViewVaccination = true,
    this.canViewPlans = true,
    this.canViewChildEssentials = true,
    this.canViewFamilyNotes = true,
    this.canViewMentorSummaries = false,
  });

  /// STRICT PRIVACY INVARIANT: Parent reflections must NEVER be shared under any circumstances.
  bool get parentReflectionsNeverShared => true;

  String get caregiverName {
    final String? trimmed = name?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    final String rTrimmed = role.trim();
    if (rTrimmed.isNotEmpty) return rTrimmed;
    return 'Caregiver';
  }

  bool get canViewMentorshipSummaries => canViewMentorSummaries;

  /// Convenience factory for tests and UI defaults.
  static CaregiverPermissionsModel forRole(
    String role,
    String name, {
    String? caregiverEmail,
  }) {
    return CaregiverPermissionsModel.defaultForRole(
      email: caregiverEmail ?? '',
      name: name,
      role: role,
    );
  }

  /// Factory for default permissions based on caregiver relationship role.
  factory CaregiverPermissionsModel.defaultForRole({
    required String email,
    required String role,
    String? name,
  }) {
    final String cleanRole = role.toLowerCase().trim();
    if (cleanRole == 'grandparent') {
      return CaregiverPermissionsModel(
        caregiverEmail: email,
        name: name,
        role: role,
        canViewSleep: true,
        canViewFeeding: false,
        canViewBehaviour: false,
        canViewHealthNotes: false,
        canViewVaccination: false,
        canViewPlans: true,
        canViewChildEssentials: false,
        canViewFamilyNotes: false,
        canViewMentorSummaries: false,
      );
    }
    if (cleanRole == 'nanny' || cleanRole == 'babysitter') {
      return CaregiverPermissionsModel(
        caregiverEmail: email,
        name: name,
        role: role,
        canViewSleep: true,
        canViewFeeding: true,
        canViewBehaviour: true,
        canViewHealthNotes: false,
        canViewVaccination: false,
        canViewPlans: true,
        canViewChildEssentials: true,
        canViewFamilyNotes: true,
        canViewMentorSummaries: false,
      );
    }
    if (cleanRole == 'other') {
      return CaregiverPermissionsModel(
        caregiverEmail: email,
        name: name,
        role: role,
        canViewSleep: true,
        canViewFeeding: true,
        canViewBehaviour: false,
        canViewHealthNotes: false,
        canViewVaccination: false,
        canViewPlans: true,
        canViewChildEssentials: false,
        canViewFamilyNotes: true,
        canViewMentorSummaries: false,
      );
    }
    // Default Parent / Partner permissions
    return CaregiverPermissionsModel(
      caregiverEmail: email,
      name: name,
      role: role,
      canViewSleep: true,
      canViewFeeding: true,
      canViewBehaviour: true,
      canViewHealthNotes: false,
      canViewVaccination: true,
      canViewPlans: true,
      canViewChildEssentials: true,
      canViewFamilyNotes: true,
      canViewMentorSummaries: false,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'caregiver_email': caregiverEmail,
      'caregiverEmail': caregiverEmail,
      'name': caregiverName,
      'caregiver_name': caregiverName,
      'caregiverName': caregiverName,
      'role': role,
      'can_view_sleep': canViewSleep,
      'canViewSleep': canViewSleep,
      'can_view_feeding': canViewFeeding,
      'canViewFeeding': canViewFeeding,
      'can_view_behaviour': canViewBehaviour,
      'canViewBehaviour': canViewBehaviour,
      'can_view_health_notes': canViewHealthNotes,
      'canViewHealthNotes': canViewHealthNotes,
      'can_view_vaccination': canViewVaccination,
      'canViewVaccination': canViewVaccination,
      'can_view_plans': canViewPlans,
      'canViewPlans': canViewPlans,
      'can_view_child_essentials': canViewChildEssentials,
      'canViewChildEssentials': canViewChildEssentials,
      'can_view_family_notes': canViewFamilyNotes,
      'canViewFamilyNotes': canViewFamilyNotes,
      'can_view_mentor_summaries': canViewMentorSummaries,
      'canViewMentorSummaries': canViewMentorSummaries,
      'parent_reflections_never_shared': parentReflectionsNeverShared,
      'parentReflectionsNeverShared': parentReflectionsNeverShared,
    };
  }

  Map<String, dynamic> toJson() => toMap();

  factory CaregiverPermissionsModel.fromMap(Map<String, dynamic> map) {
    final String email =
        (map['caregiver_email'] ?? map['caregiverEmail'])?.toString() ?? '';
    final String? n =
        (map['name'] ?? map['caregiver_name'] ?? map['caregiverName'])
            ?.toString();
    final String role = map['role']?.toString() ?? 'partner';
    final CaregiverPermissionsModel defaults =
        CaregiverPermissionsModel.defaultForRole(
          email: email,
          role: role,
          name: n,
        );
    bool resolveBool(dynamic snakeVal, dynamic camelVal, bool fallback) {
      final dynamic raw = snakeVal ?? camelVal;
      if (raw is bool) {
        return raw;
      }
      if (raw is String) {
        if (raw.toLowerCase() == 'true') return true;
        if (raw.toLowerCase() == 'false') return false;
      }
      return fallback;
    }

    final bool canSleep = resolveBool(
      map['can_view_sleep'],
      map['canViewSleep'],
      defaults.canViewSleep,
    );
    final bool canFeeding = resolveBool(
      map['can_view_feeding'],
      map['canViewFeeding'],
      defaults.canViewFeeding,
    );
    final bool canBehaviour = resolveBool(
      map['can_view_behaviour'],
      map['canViewBehaviour'],
      defaults.canViewBehaviour,
    );
    final bool canHealth = resolveBool(
      map['can_view_health_notes'],
      map['canViewHealthNotes'],
      defaults.canViewHealthNotes,
    );
    final bool canVaccination = resolveBool(
      map['can_view_vaccination'],
      map['canViewVaccination'],
      defaults.canViewVaccination,
    );
    final bool canPlans = resolveBool(
      map['can_view_plans'],
      map['canViewPlans'],
      defaults.canViewPlans,
    );
    final bool canChildEssentials = resolveBool(
      map['can_view_child_essentials'],
      map['canViewChildEssentials'],
      defaults.canViewChildEssentials,
    );
    final bool canFamilyNotes = resolveBool(
      map['can_view_family_notes'],
      map['canViewFamilyNotes'],
      defaults.canViewFamilyNotes,
    );
    final dynamic rawMentor =
        map['can_view_mentor_summaries'] ??
        map['canViewMentorSummaries'] ??
        map['can_view_mentorship_summaries'];
    final bool canMentor = rawMentor is bool
        ? rawMentor
        : defaults.canViewMentorSummaries;

    return CaregiverPermissionsModel(
      caregiverEmail: email,
      name: n,
      role: role,
      canViewSleep: canSleep,
      canViewFeeding: canFeeding,
      canViewBehaviour: canBehaviour,
      canViewHealthNotes: canHealth,
      canViewVaccination: canVaccination,
      canViewPlans: canPlans,
      canViewChildEssentials: canChildEssentials,
      canViewFamilyNotes: canFamilyNotes,
      canViewMentorSummaries: canMentor,
    );
  }

  factory CaregiverPermissionsModel.fromJson(Map<String, dynamic> json) =>
      CaregiverPermissionsModel.fromMap(json);

  CaregiverPermissionsModel copyWith({
    String? caregiverEmail,
    String? name,
    String? role,
    bool? canViewSleep,
    bool? canViewFeeding,
    bool? canViewBehaviour,
    bool? canViewHealthNotes,
    bool? canViewVaccination,
    bool? canViewPlans,
    bool? canViewChildEssentials,
    bool? canViewFamilyNotes,
    bool? canViewMentorSummaries,
  }) {
    return CaregiverPermissionsModel(
      caregiverEmail: caregiverEmail ?? this.caregiverEmail,
      name: name ?? this.name,
      role: role ?? this.role,
      canViewSleep: canViewSleep ?? this.canViewSleep,
      canViewFeeding: canViewFeeding ?? this.canViewFeeding,
      canViewBehaviour: canViewBehaviour ?? this.canViewBehaviour,
      canViewHealthNotes: canViewHealthNotes ?? this.canViewHealthNotes,
      canViewVaccination: canViewVaccination ?? this.canViewVaccination,
      canViewPlans: canViewPlans ?? this.canViewPlans,
      canViewChildEssentials:
          canViewChildEssentials ?? this.canViewChildEssentials,
      canViewFamilyNotes: canViewFamilyNotes ?? this.canViewFamilyNotes,
      canViewMentorSummaries:
          canViewMentorSummaries ?? this.canViewMentorSummaries,
    );
  }
}
