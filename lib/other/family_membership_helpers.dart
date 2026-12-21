/// Pure helpers for family membership / child link payloads (unit-testable).
class FamilyMembershipHelpers {
  FamilyMembershipHelpers._();

  /// Keys written to the user document when adding a new child.
  /// Child identity fields must never appear here.
  static Set<String> addChildUserUpdateKeys({required bool hasDefaultChild}) {
    final Set<String> keys = <String>{'children'};
    if (!hasDefaultChild) {
      keys.add('default_child');
    }
    return keys;
  }

  /// Forbidden user-document keys when creating a child from the app.
  static const Set<String> forbiddenChildFieldsOnUser = <String>{
    'child_name',
    'child_dob',
    'concerns',
    'location',
    'relationship_to_child',
  };

  /// Resolves the canonical primary parent UID for a child document, falling
  /// back to the first entry in [parentReferenceIds] when legacy data lacks
  /// `primary_parent_uid`.
  static String resolvePrimaryParentUid({
    required String? primaryParentUid,
    required List<String> parentReferenceIds,
  }) {
    final String primary = (primaryParentUid ?? '').trim();
    if (primary.isNotEmpty) {
      return primary;
    }
    return parentReferenceIds.isNotEmpty ? parentReferenceIds.first.trim() : '';
  }

  /// Only the child creator (primary parent) may delete the profile.
  /// Co-parents are linked later and must not pass this check.
  static bool canDeleteChildProfile({
    required String callerUid,
    required String? primaryParentUid,
    required List<String> parentReferenceIds,
  }) {
    final String uid = callerUid.trim();
    if (uid.isEmpty) return false;
    final String ownerUid = resolvePrimaryParentUid(
      primaryParentUid: primaryParentUid,
      parentReferenceIds: parentReferenceIds,
    );
    return ownerUid.isNotEmpty && ownerUid == uid;
  }

  /// A new account that already cares for a child (accepted invite before
  /// onboarding) should not be asked to create another child.
  static bool shouldSkipChildOnboardingPages({
    required bool hasDefaultChild,
    required bool hasChildren,
  }) {
    return hasDefaultChild || hasChildren;
  }

  /// Onboarding must array-union the new child and only set default when empty.
  static bool shouldSetDefaultChildOnOnboarding({
    required bool hasExistingDefaultChild,
  }) {
    return !hasExistingDefaultChild;
  }

  /// True when [userUpdate] only touches membership fields for add-child.
  static bool isValidAddChildUserPayload(Map<String, dynamic> userUpdate) {
    final Set<String> keys = userUpdate.keys.toSet();
    if (keys.intersection(forbiddenChildFieldsOnUser).isNotEmpty) {
      return false;
    }
    if (!keys.contains('children')) return false;
    final Set<String> allowed = addChildUserUpdateKeys(
      hasDefaultChild: !keys.contains('default_child'),
    );
    return keys.difference(allowed).isEmpty;
  }

  /// Drops health timeline rows when the caregiver may not see health notes.
  static List<T> filterHealthTimelineEvents<T>({
    required List<T> events,
    required bool canViewHealth,
    required String Function(T event) typeOf,
  }) {
    if (canViewHealth) {
      return List<T>.from(events);
    }
    return events.where((T event) => typeOf(event) != 'health_log').toList();
  }

  /// Drops restricted timeline rows according to granular caregiver permissions.
  static List<T> filterPermittedTimelineEvents<T>({
    required List<T> events,
    required bool canViewSleep,
    required bool canViewFeeding,
    required bool canViewBehaviour,
    required bool canViewHealth,
    required bool canViewFamilyNotes,
    required String Function(T event) typeOf,
  }) {
    return events.where((T event) {
      final String t = typeOf(event).toLowerCase();
      if (!canViewHealth && t == 'health_log') return false;
      if (!canViewFeeding && (t == 'feeding_log' || t == 'feed')) return false;
      if (!canViewSleep &&
          (t == 'sleep_log' || t == 'sleep_start' || t == 'sleep_end')) {
        return false;
      }
      if (!canViewBehaviour &&
          (t == 'tantrum_log' || t == 'help_flow' || t == 'calm_plan')) {
        return false;
      }
      if (!canViewFamilyNotes && t == 'quick_note') return false;
      return true;
    }).toList();
  }
}
