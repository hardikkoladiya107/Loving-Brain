import 'package:flutter/foundation.dart';

/// Feature flags separating Priority 1 (Core Pilot) from Priority 2
/// (controlled rollout) and post-pilot features per the MVP UI handoff.
///
/// Priority 2 features remain hidden or unavailable during Core Pilot until
/// content, clinical review, mentor staffing, and payment verification are ready.
class PilotFeatureFlags {
  PilotFeatureFlags._();

  static final PilotFeatureFlags instance = PilotFeatureFlags._();

  /// Notifies shells and tabs immediately when remote config updates flags.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  bool enableProgramsTab = true;
  bool enableRestTogetherRecommendations = true;
  bool enableShortPrograms = false;
  bool enableAskAnExpert = false;
  bool enablePaidSubscriptions = false;
  bool enableOneOnOneExperts = false;
  bool enableMilestones = false;
  bool showSubscriptionUi = true;

  /// Applies remote/environment overrides when available.
  void configure({
    bool? programsTab,
    bool? restTogetherRecommendations,
    bool? shortPrograms,
    bool? askAnExpert,
    bool? paidSubscriptions,
    bool? oneOnOneExperts,
    bool? milestones,
    bool? subscriptionUi,
  }) {
    if (programsTab != null) {
      enableProgramsTab = programsTab;
    }
    if (restTogetherRecommendations != null) {
      enableRestTogetherRecommendations = restTogetherRecommendations;
    }
    if (shortPrograms != null) {
      enableShortPrograms = shortPrograms;
    }
    if (askAnExpert != null) {
      enableAskAnExpert = askAnExpert;
    }
    if (paidSubscriptions != null) {
      enablePaidSubscriptions = paidSubscriptions;
    }
    if (oneOnOneExperts != null) {
      enableOneOnOneExperts = oneOnOneExperts;
    }
    if (milestones != null) {
      enableMilestones = milestones;
    }
    if (subscriptionUi != null) {
      showSubscriptionUi = subscriptionUi;
    }
    changes.value++;
  }

  /// Applies remote Firestore `app_config/pilot` flags cleanly when keys exist.
  void configureFromMap(Map<String, dynamic> map) {
    configure(
      programsTab: map['enableProgramsTab'] is bool
          ? map['enableProgramsTab'] as bool
          : null,
      restTogetherRecommendations:
          map['enableRestTogetherRecommendations'] is bool
          ? map['enableRestTogetherRecommendations'] as bool
          : null,
      shortPrograms: map['enableShortPrograms'] is bool
          ? map['enableShortPrograms'] as bool
          : null,
      askAnExpert: map['enableAskAnExpert'] is bool
          ? map['enableAskAnExpert'] as bool
          : null,
      paidSubscriptions: map['enablePaidSubscriptions'] is bool
          ? map['enablePaidSubscriptions'] as bool
          : null,
      oneOnOneExperts: map['enableOneOnOneExperts'] is bool
          ? map['enableOneOnOneExperts'] as bool
          : null,
      milestones: map['enableMilestones'] is bool
          ? map['enableMilestones'] as bool
          : null,
      subscriptionUi: map['showSubscriptionUi'] is bool
          ? map['showSubscriptionUi'] as bool
          : null,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'enableProgramsTab': enableProgramsTab,
    'enableRestTogetherRecommendations': enableRestTogetherRecommendations,
    'enableShortPrograms': enableShortPrograms,
    'enableAskAnExpert': enableAskAnExpert,
    'enablePaidSubscriptions': enablePaidSubscriptions,
    'enableOneOnOneExperts': enableOneOnOneExperts,
    'enableMilestones': enableMilestones,
    'showSubscriptionUi': showSubscriptionUi,
  };

  /// Resets all flags back to the Priority 1 Core Pilot defaults.
  void resetToPilotDefaults() {
    enableProgramsTab = true;
    enableRestTogetherRecommendations = true;
    enableShortPrograms = false;
    enableAskAnExpert = false;
    enablePaidSubscriptions = false;
    enableOneOnOneExperts = false;
    enableMilestones = false;
    showSubscriptionUi = true;
    changes.value++;
  }
}
