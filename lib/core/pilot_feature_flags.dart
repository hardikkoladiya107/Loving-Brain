import 'package:flutter/foundation.dart';

/// Feature flags separating Priority 1 (Core Pilot) from Priority 2
/// (controlled rollout) and post-pilot features per the MVP UI handoff.
///
/// Priority 2 features remain hidden or unavailable during Core Pilot until
/// content, clinical review, mentor staffing, and payment verification are ready.
class PilotFeatureFlags {
  PilotFeatureFlags._();

  static final PilotFeatureFlags instance = PilotFeatureFlags._();

  bool enableProgramsTab = false;
  bool enableRestTogetherRecommendations = false;
  bool enableShortPrograms = false;
  bool enableAskAnExpert = false;
  bool enablePaidSubscriptions = false;
  bool enableOneOnOneExperts = false;

  /// Applies remote/environment overrides when available.
  void configure({
    bool? programsTab,
    bool? restTogetherRecommendations,
    bool? shortPrograms,
    bool? askAnExpert,
    bool? paidSubscriptions,
    bool? oneOnOneExperts,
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
  }

  /// Resets all flags back to the Priority 1 Core Pilot defaults.
  @visibleForTesting
  void resetToPilotDefaults() {
    enableProgramsTab = false;
    enableRestTogetherRecommendations = false;
    enableShortPrograms = false;
    enableAskAnExpert = false;
    enablePaidSubscriptions = false;
    enableOneOnOneExperts = false;
  }
}
