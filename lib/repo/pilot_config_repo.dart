import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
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

  static const String _cacheKey = 'lb_pilot_remote_config_v2';

  MembershipConfig _activeConfig = ProgramsAndExpertContent.defaultConfig;
  Future<MembershipConfig>? _syncInFlight;
  bool _hasRemoteSynced = false;
  DateTime? _lastSyncAt;

  MembershipConfig get activeConfig => _activeConfig;

  void loadCached() {
    final String raw = preferences.getString(_cacheKey) ?? '';
    if (raw.isEmpty) {
      return;
    }
    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
      _applyMapSync(map);
    } catch (_) {
      // Ignore malformed cache; defaults remain safe.
    }
  }

  void _applyMapSync(Map<String, dynamic> map) {
    _activeConfig = MembershipConfig.fromMap(map);
    PilotFeatureFlags.instance.resetToPilotDefaults();
    PilotFeatureFlags.instance.configureFromMap(map);
  }

  Future<void> applyConfigMap(
    Map<String, dynamic> map, {
    bool persist = true,
  }) async {
    _applyMapSync(map);
    if (persist) {
      await preferences.putString(
        _cacheKey,
        jsonEncode(<String, dynamic>{
          ..._activeConfig.toMap(),
          ...PilotFeatureFlags.instance.toMap(),
        }),
      );
    }
  }

  Future<MembershipConfig> syncIfStale({
    Duration minInterval = const Duration(seconds: 20),
  }) async {
    final DateTime? last = _lastSyncAt;
    if (last != null && DateTime.now().difference(last) < minInterval) {
      return _activeConfig;
    }
    return syncFromRemote();
  }

  Future<MembershipConfig> syncFromRemote() async {
    if (!_hasRemoteSynced) {
      loadCached();
    }
    if (Firebase.apps.isEmpty) {
      return _activeConfig;
    }
    final Future<MembershipConfig>? existing = _syncInFlight;
    if (existing != null) {
      return existing;
    }
    final Future<MembershipConfig> task = _performRemoteSync().whenComplete(() {
      _syncInFlight = null;
    });
    _syncInFlight = task;
    return task;
  }

  Future<MembershipConfig> _performRemoteSync() async {
    _lastSyncAt = DateTime.now();
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
          .instance
          .collection('app_config')
          .doc('pilot')
          .get()
          .timeout(const Duration(seconds: 4));
      if (doc.exists && doc.data() != null) {
        _hasRemoteSynced = true;
        await applyConfigMap(doc.data()!);
        return _activeConfig;
      }
    } catch (_) {
      // Fallback to callable below when direct Firestore read is blocked/empty.
    }
    try {
      final HttpsCallableResult<dynamic> res = await FirebaseFunctions.instance
          .httpsCallable('getPilotConfig')
          .call()
          .timeout(const Duration(seconds: 4));
      if (res.data is Map) {
        _hasRemoteSynced = true;
        await applyConfigMap(Map<String, dynamic>.from(res.data as Map));
      }
    } catch (_) {
      // Keep offline cached or safe default configuration on transient failure.
    }
    return _activeConfig;
  }

  @visibleForTesting
  void resetToDefaults() {
    _activeConfig = ProgramsAndExpertContent.defaultConfig;
    _hasRemoteSynced = false;
    _lastSyncAt = null;
    PilotFeatureFlags.instance.resetToPilotDefaults();
  }
}
