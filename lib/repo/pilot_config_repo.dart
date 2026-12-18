import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/preferances.dart';

/// Singleton managing remotely configurable pilot rollout flags, prices,
/// Brainy AI quotas, Q&A monthly allowances, cohort schedule strings, and
/// supported reply languages with offline-safe persistence.
class PilotConfigRepo {
  PilotConfigRepo._();
  static final PilotConfigRepo _instance = PilotConfigRepo._();
  factory PilotConfigRepo() => _instance;
  static PilotConfigRepo get instance => _instance;

  static const String _cacheKey = 'lb_pilot_remote_config_v1';

  MembershipConfig _activeConfig = ProgramsAndExpertContent.defaultConfig;

  MembershipConfig get activeConfig => _activeConfig;

  void loadCached() {
    final String raw = preferences.getString(_cacheKey) ?? '';
    if (raw.isEmpty) {
      return;
    }
    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
      applyConfigMap(map, persist: false);
    } catch (_) {
      // Ignore malformed cache; defaults remain safe.
    }
  }

  void applyConfigMap(Map<String, dynamic> map, {bool persist = true}) {
    _activeConfig = MembershipConfig.fromMap(map);
    PilotFeatureFlags.instance.configureFromMap(map);
    if (persist) {
      preferences.putString(
        _cacheKey,
        jsonEncode(<String, dynamic>{
          ..._activeConfig.toMap(),
          ...PilotFeatureFlags.instance.toMap(),
        }),
      );
    }
  }

  Future<MembershipConfig> syncFromRemote() async {
    loadCached();
    if (Firebase.apps.isEmpty) {
      return _activeConfig;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
          .instance
          .collection('app_config')
          .doc('pilot')
          .get()
          .timeout(const Duration(seconds: 4));
      if (doc.exists && doc.data() != null) {
        applyConfigMap(doc.data()!);
      }
    } catch (_) {
      // Keep offline cached or safe default configuration on transient network failure.
    }
    return _activeConfig;
  }

  @visibleForTesting
  void resetToDefaults() {
    _activeConfig = ProgramsAndExpertContent.defaultConfig;
    PilotFeatureFlags.instance.configure(
      programsTab: false,
      restTogetherRecommendations: false,
      shortPrograms: false,
      askAnExpert: false,
      paidSubscriptions: false,
      oneOnOneExperts: false,
    );
  }
}
