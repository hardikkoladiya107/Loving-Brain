import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/payment_provider.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';

/// Singleton managing LovingBrain Plus subscriptions, Rest Together one-time
/// enrollment, and Short Program progress cleanly with duplicate-charge guards.
class MembershipRepo {
  MembershipRepo._();
  static final MembershipRepo _instance = MembershipRepo._();
  factory MembershipRepo() => _instance;
  static MembershipRepo get instance => _instance;

  static const String _membershipKey = 'lb_membership_state_v1';
  static const String _shortProgramProgressPrefix = 'lb_short_prog_done_';
  static const String _restTogetherChecklistPrefix = 'lb_rest_together_days_';
  static const String _brainyDailyCountPrefix = 'lb_brainy_used_';

  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  PaymentProvider? _customPaymentProvider;
  bool _checkoutInFlight = false;
  Future<MembershipStateData>? _entitlementSyncInFlight;
  DateTime? _lastEntitlementSyncAt;

  PaymentProvider get _effectivePaymentProvider =>
      _customPaymentProvider ?? PaymentProviderHub.instance.provider;

  String _uidScope() {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    return uid.isEmpty ? 'guest' : uid;
  }

  String _scopedMembershipKey() => '${_membershipKey}_${_uidScope()}';

  String _scopedShortProgKey(String programId) =>
      '$_shortProgramProgressPrefix${_uidScope()}_$programId';

  String _scopedRestDaysKey() =>
      '${_restTogetherChecklistPrefix}_${_uidScope()}';

  String _scopedBrainyDayKey(DateTime now) {
    final String m = now.month.toString().padLeft(2, '0');
    final String d = now.day.toString().padLeft(2, '0');
    return '$_brainyDailyCountPrefix${_uidScope()}_${now.year}-$m-$d';
  }

  void setPaymentProvider(PaymentProvider? provider) {
    _customPaymentProvider = provider;
  }

  void clearSessionCache() {
    _checkoutInFlight = false;
    _entitlementSyncInFlight = null;
    _lastEntitlementSyncAt = null;
    changes.value++;
  }

  MembershipStateData loadState() {
    final String scopedKey = _scopedMembershipKey();
    final String raw = preferences.getString(scopedKey) ?? '';
    if (raw.isEmpty) {
      return const MembershipStateData();
    }
    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
      final String tierRaw = map['tier']?.toString() ?? 'free';
      final SubscriptionTier parsedTier = SubscriptionTier.values.firstWhere(
        (SubscriptionTier e) => e.name == tierRaw,
        orElse: () => SubscriptionTier.free,
      );
      final DateTime? parsedRenewal = DateTime.tryParse(
        map['nextRenewalAt']?.toString() ?? '',
      );
      final bool isExpired =
          parsedTier == SubscriptionTier.lovingBrainPlus &&
          parsedRenewal != null &&
          DateTime.now().isAfter(parsedRenewal);
      final SubscriptionTier effectiveTier = isExpired
          ? SubscriptionTier.free
          : parsedTier;
      final List<int> days =
          (map['restTogetherCompletedDays'] as List<dynamic>?)
              ?.map((dynamic e) => (e as num).toInt())
              .toList() ??
          const <int>[];
      return MembershipStateData(
        tier: effectiveTier,
        nextRenewalAt: isExpired ? null : parsedRenewal,
        willCancelAtPeriodEnd: isExpired
            ? false
            : (map['willCancelAtPeriodEnd'] == true),
        lastReceiptId: map['lastReceiptId']?.toString() ?? '',
        plusPaidAmountInr: (map['plusPaidAmountInr'] as num?)?.toInt() ?? 0,
        restTogetherEnrolled: map['restTogetherEnrolled'] == true,
        restTogetherEnrolledAt: DateTime.tryParse(
          map['restTogetherEnrolledAt']?.toString() ?? '',
        ),
        restTogetherCompletedDays: days,
        restTogetherReceiptId: map['restTogetherReceiptId']?.toString() ?? '',
        restTogetherPaidAmountInr:
            (map['restTogetherPaidAmountInr'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return const MembershipStateData();
    }
  }

  Future<void> saveState(MembershipStateData state) async {
    await preferences.putString(
      _scopedMembershipKey(),
      jsonEncode(<String, dynamic>{
        'tier': state.tier.name,
        'nextRenewalAt': state.nextRenewalAt?.toIso8601String(),
        'willCancelAtPeriodEnd': state.willCancelAtPeriodEnd,
        'lastReceiptId': state.lastReceiptId,
        'plusPaidAmountInr': state.plusPaidAmountInr,
        'restTogetherEnrolled': state.restTogetherEnrolled,
        'restTogetherEnrolledAt': state.restTogetherEnrolledAt
            ?.toIso8601String(),
        'restTogetherCompletedDays': state.restTogetherCompletedDays,
        'restTogetherReceiptId': state.restTogetherReceiptId,
        'restTogetherPaidAmountInr': state.restTogetherPaidAmountInr,
      }),
    );
    changes.value++;
  }

  /// True when the family holds active Clinic Care Pass OR LovingBrain Plus,
  /// unlocking Vaccination schedule, reminders, and records per the access matrix.
  bool hasVaccinationTrackingAccess(CarePartnerSnapshot? snapshot) {
    final MembershipStateData membership = loadState();
    if (membership.isPlusActive) {
      return true;
    }
    if (snapshot != null && snapshot.carePass.hasFullProgramAccess()) {
      return true;
    }
    return false;
  }

  /// True ONLY when LovingBrain Plus is active (unlocks Short programs and Ask an
  /// Expert monthly queue — paid upgrade for Clinic Care Pass users).
  bool hasPlusContentAccess() {
    return loadState().isPlusActive;
  }

  /// Preserved entry check reflecting LovingBrain Plus entitlement for Plus content.
  bool hasEligibleProgramAndTrackingAccess(CarePartnerSnapshot? snapshot) {
    return hasPlusContentAccess();
  }

  int dailyBrainyLimitFor(
    CarePartnerSnapshot? snapshot, {
    MembershipConfig? config,
  }) {
    final MembershipConfig cfg =
        config ?? PilotConfigRepo.instance.activeConfig;
    if (loadState().isPlusActive) {
      return cfg.brainyDailyLimitPlus;
    }
    if (snapshot != null && snapshot.carePass.hasFullProgramAccess()) {
      return cfg.brainyDailyLimitCarePass;
    }
    return cfg.brainyDailyLimitFree;
  }

  int brainyUsedCountToday({DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    return preferences.getInt(_scopedBrainyDayKey(ref)) ?? 0;
  }

  int remainingBrainyMessagesToday(
    CarePartnerSnapshot? snapshot, {
    MembershipConfig? config,
    DateTime? now,
  }) {
    final int cap = dailyBrainyLimitFor(snapshot, config: config);
    final int used = brainyUsedCountToday(now: now);
    final int left = cap - used;
    return left < 0 ? 0 : left;
  }

  Future<int> recordBrainyMessageUsed({DateTime? now}) async {
    final DateTime ref = now ?? DateTime.now();
    final String key = _scopedBrainyDayKey(ref);
    final int next = (preferences.getInt(key) ?? 0) + 1;
    await preferences.putInt(key, next);
    return next;
  }

  DateTime _addOneMonthClamped(DateTime from) {
    final int nextMonth = from.month == 12 ? 1 : from.month + 1;
    final int nextYear = from.month == 12 ? from.year + 1 : from.year;
    final int maxDay = DateTime(nextYear, nextMonth + 1, 0).day;
    final int safeDay = from.day > maxDay ? maxDay : from.day;
    return DateTime(nextYear, nextMonth, safeDay, from.hour, from.minute);
  }

  Future<ApiResultStatus<MembershipStateData>> completePurchase({
    required CheckoutItemKind kind,
    MembershipConfig config = ProgramsAndExpertContent.defaultConfig,
  }) async {
    if (_checkoutInFlight) {
      return ApiResultStatus<MembershipStateData>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.checkoutAlreadyInProgress,
            'A checkout request is already in progress.',
          ),
        ),
      );
    }
    final MembershipStateData current = loadState();
    if (kind == CheckoutItemKind.restTogetherProgram &&
        current.restTogetherEnrolled) {
      return ApiResultStatus<MembershipStateData>.data(data: current);
    }
    if (kind == CheckoutItemKind.plusSubscription && current.isPlusActive) {
      return ApiResultStatus<MembershipStateData>.data(data: current);
    }

    _checkoutInFlight = true;
    try {
      final String uid = _uidScope();
      final bool useServerPayments =
          Firebase.apps.isNotEmpty &&
          uid != 'guest' &&
          preferences.getUserModel()?.uid != null &&
          preferences.getUserModel()!.uid!.trim().isNotEmpty;
      final String itemId = kind == CheckoutItemKind.plusSubscription
          ? 'lovingbrain_plus_monthly'
          : 'rest_together_21d';
      String orderId = '';
      if (useServerPayments) {
        try {
          final HttpsCallableResult<dynamic> orderRes = await FirebaseFunctions
              .instance
              .httpsCallable(
                'createPaymentOrder',
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 12),
                ),
              )
              .call(<String, dynamic>{'itemId': itemId})
              .timeout(const Duration(seconds: 10));
          if (orderRes.data is Map) {
            orderId =
                (orderRes.data as Map)['orderId']?.toString().trim() ?? '';
          }
        } on FirebaseFunctionsException catch (fe) {
          if (fe.code == 'failed-precondition' ||
              fe.code == 'permission-denied' ||
              fe.code == 'invalid-argument' ||
              fe.code == 'unauthenticated') {
            return ApiResultStatus<MembershipStateData>.error(
              error: Exception(
                fe.message ??
                    AppLocale.trStatic(
                      LocaleKeys.unableToCompleteCheckoutSafe,
                      'Unable to complete checkout. Please retry safely.',
                    ),
              ),
            );
          }
        } catch (_) {
          // Offline or unconfigured callable degrades safely below.
        }
      }

      final PaymentCheckoutResult result = await _effectivePaymentProvider
          .startCheckout(
            PaymentCheckoutRequest(
              itemId: itemId,
              uid: uid == 'guest' ? '' : uid,
              orderId: orderId,
              title: kind == CheckoutItemKind.plusSubscription
                  ? AppLocale.trStatic(
                      LocaleKeys.lovingBrainPlusMonthlyTitle,
                      'LovingBrain Plus Monthly',
                    )
                  : AppLocale.trStatic(
                      LocaleKeys.restTogether21DayTitle,
                      'Rest Together (21-day mentor-led program)',
                    ),
              amount: kind == CheckoutItemKind.plusSubscription
                  ? config.plusMonthlyPriceInr.toDouble()
                  : config.restTogetherPriceInr.toDouble(),
            ),
          );

      final String status = result.paymentStatus.trim().toLowerCase();
      if (!result.succeeded ||
          status == 'pending' ||
          status == 'failed' ||
          status == 'cancelled') {
        return ApiResultStatus<MembershipStateData>.error(
          error: Exception(
            result.message.isNotEmpty
                ? result.message
                : AppLocale.trStatic(
                    LocaleKeys.paymentDidNotCompleteSafe,
                    'Payment did not complete. No charge was finalised; please try again.',
                  ),
          ),
        );
      }

      String verifiedReceiptId = result.referenceId;
      DateTime? serverNextRenewalAt;
      DateTime? serverEnrolledAt;
      int serverAmount = kind == CheckoutItemKind.plusSubscription
          ? config.plusMonthlyPriceInr
          : config.restTogetherPriceInr;

      if (useServerPayments) {
        try {
          final HttpsCallableResult<dynamic> verifyRes = await FirebaseFunctions
              .instance
              .httpsCallable(
                'verifyPaymentAndActivate',
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 15),
                ),
              )
              .call(<String, dynamic>{
                'itemId': itemId,
                'orderId': result.orderId.isNotEmpty ? result.orderId : orderId,
                'receiptId': result.referenceId,
                'gateway': result.gateway,
                'gatewayOrderId': result.orderId.isNotEmpty
                    ? result.orderId
                    : orderId,
                'gatewayPaymentId': result.paymentId.isNotEmpty
                    ? result.paymentId
                    : result.referenceId,
                'gatewaySignature': result.signature,
                'purchaseToken': result.purchaseToken,
              })
              .timeout(const Duration(seconds: 8));
          if (verifyRes.data is Map) {
            final Map<String, dynamic> vMap = Map<String, dynamic>.from(
              verifyRes.data as Map,
            );
            final String rId = vMap['receiptId']?.toString().trim() ?? '';
            if (rId.isNotEmpty) {
              verifiedReceiptId = rId;
            }
            if (vMap['amount'] is num) {
              serverAmount = (vMap['amount'] as num).toInt();
            }
            serverNextRenewalAt = DateTime.tryParse(
              vMap['nextRenewalAt']?.toString() ?? '',
            );
            serverEnrolledAt = DateTime.tryParse(
              vMap['enrolledAt']?.toString() ?? '',
            );
          }
        } on FirebaseFunctionsException catch (fe) {
          if (fe.code == 'failed-precondition' ||
              fe.code == 'permission-denied' ||
              fe.code == 'invalid-argument' ||
              fe.code == 'unauthenticated') {
            return ApiResultStatus<MembershipStateData>.error(
              error: Exception(
                fe.message ??
                    AppLocale.trStatic(
                      LocaleKeys.paymentDidNotCompleteSafe,
                      'Payment did not complete. No charge was finalised; please try again.',
                    ),
              ),
            );
          }
        } catch (_) {
          // Non-fatal network interruption after provider completion stays recoverable.
        }
      }

      final DateTime now = DateTime.now();
      final MembershipStateData nextState;
      if (kind == CheckoutItemKind.plusSubscription) {
        nextState = current.copyWith(
          tier: SubscriptionTier.lovingBrainPlus,
          nextRenewalAt: serverNextRenewalAt ?? _addOneMonthClamped(now),
          willCancelAtPeriodEnd: false,
          lastReceiptId: verifiedReceiptId,
          plusPaidAmountInr: serverAmount,
        );
      } else {
        nextState = current.copyWith(
          restTogetherEnrolled: true,
          restTogetherEnrolledAt: serverEnrolledAt ?? now,
          restTogetherReceiptId: verifiedReceiptId,
          restTogetherPaidAmountInr: serverAmount,
        );
      }

      await saveState(nextState);
      if (kind == CheckoutItemKind.restTogetherProgram) {
        await CarePartnerAnalytics.instance.trackPaidProgramEnrolled(
          programId: 'rest_together_21d',
        );
      }
      return ApiResultStatus<MembershipStateData>.data(data: nextState);
    } catch (e) {
      return ApiResultStatus<MembershipStateData>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.unableToCompleteCheckoutSafe,
            'Unable to complete checkout. Please retry safely.',
          ),
        ),
      );
    } finally {
      _checkoutInFlight = false;
    }
  }

  Future<MembershipStateData> cancelFuturePlusRenewal() async {
    final MembershipStateData current = loadState();
    final MembershipStateData updated = current.copyWith(
      willCancelAtPeriodEnd: true,
    );
    await saveState(updated);
    unawaited(_syncRenewalPreferenceRemote(true));
    return updated;
  }

  Future<MembershipStateData> resumePlusRenewal() async {
    final MembershipStateData current = loadState();
    final MembershipStateData updated = current.copyWith(
      willCancelAtPeriodEnd: false,
    );
    await saveState(updated);
    unawaited(_syncRenewalPreferenceRemote(false));
    return updated;
  }

  Future<void> _syncRenewalPreferenceRemote(bool willCancelAtPeriodEnd) async {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    if (uid.isEmpty || Firebase.apps.isEmpty) {
      return;
    }
    try {
      await FirebaseFunctions.instance
          .httpsCallable('updatePlusRenewalPreference')
          .call(<String, dynamic>{
            'willCancelAtPeriodEnd': willCancelAtPeriodEnd,
          })
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<MembershipStateData> syncEntitlementsFromRemoteIfStale({
    Duration minInterval = const Duration(seconds: 30),
  }) async {
    final DateTime? last = _lastEntitlementSyncAt;
    if (last != null && DateTime.now().difference(last) < minInterval) {
      return loadState();
    }
    return syncEntitlementsFromRemote();
  }

  /// Syncs active LovingBrain Plus & Rest Together entitlements from server records
  /// so reinstalls or second devices recover paid access cleanly.
  Future<MembershipStateData> syncEntitlementsFromRemote() async {
    final MembershipStateData current = loadState();
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    if (uid.isEmpty || Firebase.apps.isEmpty) {
      return current;
    }
    final Future<MembershipStateData>? inFlight = _entitlementSyncInFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final Future<MembershipStateData> task = _performEntitlementSync()
        .whenComplete(() {
          _entitlementSyncInFlight = null;
        });
    _entitlementSyncInFlight = task;
    return task;
  }

  Future<MembershipStateData> _performEntitlementSync() async {
    final MembershipStateData current = loadState();
    _lastEntitlementSyncAt = DateTime.now();
    try {
      final HttpsCallableResult<dynamic> res = await FirebaseFunctions.instance
          .httpsCallable(
            'restoreMembershipEntitlements',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 12)),
          )
          .call()
          .timeout(const Duration(seconds: 10));
      if (res.data is Map) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(
          res.data as Map,
        );
        final String tierRaw = map['tier']?.toString() ?? 'free';
        final SubscriptionTier remoteTier = tierRaw == 'lovingBrainPlus'
            ? SubscriptionTier.lovingBrainPlus
            : SubscriptionTier.free;
        final DateTime? remoteRenewal = DateTime.tryParse(
          map['nextRenewalAt']?.toString() ?? '',
        );
        final bool plusActive =
            remoteTier == SubscriptionTier.lovingBrainPlus &&
            (remoteRenewal == null || remoteRenewal.isAfter(DateTime.now()));
        final bool plusRevoked = map['plusRevoked'] == true;
        final bool remoteRest = map['restTogetherEnrolled'] == true;
        final bool restRevoked = map['restRevoked'] == true;
        final DateTime? remoteRestAt = DateTime.tryParse(
          map['restTogetherEnrolledAt']?.toString() ?? '',
        );
        final List<int> remoteDays =
            (map['restTogetherCompletedDays'] as List<dynamic>?)
                ?.whereType<num>()
                .map((num e) => e.toInt())
                .where((int v) => v > 0)
                .toList() ??
            const <int>[];
        final List<int> mergedDays = mergeStepLists(
          current.restTogetherCompletedDays,
          remoteDays,
        );

        final SubscriptionTier resolvedTier = plusActive
            ? SubscriptionTier.lovingBrainPlus
            : (plusRevoked ? SubscriptionTier.free : current.tier);
        final bool resolvedRest = remoteRest
            ? true
            : (restRevoked ? false : current.restTogetherEnrolled);

        final MembershipStateData merged = current.copyWith(
          tier: resolvedTier,
          nextRenewalAt: plusActive
              ? (remoteRenewal ?? current.nextRenewalAt)
              : current.nextRenewalAt,
          clearNextRenewalAt: plusRevoked && !plusActive,
          willCancelAtPeriodEnd: plusActive
              ? (map['willCancelAtPeriodEnd'] == true)
              : (plusRevoked ? false : current.willCancelAtPeriodEnd),
          lastReceiptId:
              (map['lastReceiptId']?.toString().trim().isNotEmpty ?? false)
              ? map['lastReceiptId'].toString().trim()
              : current.lastReceiptId,
          plusPaidAmountInr:
              (map['plusPaidAmountInr'] is num &&
                  (map['plusPaidAmountInr'] as num).toInt() > 0)
              ? (map['plusPaidAmountInr'] as num).toInt()
              : current.plusPaidAmountInr,
          restTogetherEnrolled: resolvedRest,
          restTogetherEnrolledAt:
              remoteRestAt ?? current.restTogetherEnrolledAt,
          restTogetherCompletedDays: mergedDays,
          restTogetherReceiptId:
              (map['restTogetherReceiptId']?.toString().trim().isNotEmpty ??
                  false)
              ? map['restTogetherReceiptId'].toString().trim()
              : current.restTogetherReceiptId,
          restTogetherPaidAmountInr:
              (map['restTogetherPaidAmountInr'] is num &&
                  (map['restTogetherPaidAmountInr'] as num).toInt() > 0)
              ? (map['restTogetherPaidAmountInr'] as num).toInt()
              : current.restTogetherPaidAmountInr,
        );
        await saveState(merged);
        return merged;
      }
    } catch (_) {
      // Offline or unconfigured environment leaves local state intact.
    }
    return current;
  }

  Future<ApiResultStatus<MembershipStateData>> restorePurchases() async {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    if (uid.isEmpty) {
      return ApiResultStatus<MembershipStateData>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.pleaseSignInFirst,
            'Please sign in first.',
          ),
        ),
      );
    }
    final MembershipStateData refreshed = await syncEntitlementsFromRemote();
    return ApiResultStatus<MembershipStateData>.data(data: refreshed);
  }

  List<String> loadCompletedLessons(String programId) {
    return preferences.getStringList(_scopedShortProgKey(programId)) ??
        const <String>[];
  }

  Future<List<String>> markShortLessonCompleted({
    required String programId,
    required String lessonId,
  }) async {
    final List<String> current = List<String>.from(
      loadCompletedLessons(programId),
    );
    if (!current.contains(lessonId)) {
      current.add(lessonId);
      await preferences.putStringList(_scopedShortProgKey(programId), current);
      unawaited(_pushLearningProgressToRemote());
    }
    return current;
  }

  /// Returns a sorted unique union of local and remote Rest Together completed steps.
  static List<int> mergeStepLists(List<int> local, List<int> remote) {
    final Set<int> merged = <int>{...local, ...remote}
      ..removeWhere((int step) => step <= 0);
    final List<int> sorted = merged.toList()..sort();
    return sorted;
  }

  /// Returns an order-preserving unique union of completed lesson IDs per program.
  static Map<String, List<String>> mergeLessonProgressMaps(
    Map<String, List<String>> local,
    Map<String, List<String>> remote,
  ) {
    final Map<String, List<String>> result = <String, List<String>>{};
    final Set<String> keys = <String>{...local.keys, ...remote.keys};
    for (final String key in keys) {
      final String cleanKey = key.trim();
      if (cleanKey.isEmpty) {
        continue;
      }
      final Set<String> seen = <String>{};
      final List<String> combined = <String>[];
      for (final String id in <String>[
        ...(local[key] ?? const <String>[]),
        ...(remote[key] ?? const <String>[]),
      ]) {
        final String cleanId = id.trim();
        if (cleanId.isNotEmpty && seen.add(cleanId)) {
          combined.add(cleanId);
        }
      }
      result[cleanKey] = combined;
    }
    return result;
  }

  Map<String, List<String>> _loadAllLocalShortProgramLessons() {
    final Map<String, List<String>> map = <String, List<String>>{};
    for (final ShortProgramItem item
        in ProgramsAndExpertContent.shortPrograms) {
      final List<String> done = loadCompletedLessons(item.programId);
      if (done.isNotEmpty) {
        map[item.programId] = List<String>.from(done);
      }
    }
    return map;
  }

  /// Syncs non-entitlement program progress from `users/{uid}` and returns true if local state changed.
  Future<bool> syncProgressFromRemote() async {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    if (uid.isEmpty || Firebase.apps.isEmpty) {
      return false;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
          .instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 4));
      if (!doc.exists || doc.data() == null) {
        final MembershipStateData current = loadState();
        final Map<String, List<String>> localLessons =
            _loadAllLocalShortProgramLessons();
        if (current.restTogetherCompletedDays.isNotEmpty ||
            localLessons.isNotEmpty) {
          await _pushLearningProgressToRemote();
        }
        return false;
      }
      final Map<String, dynamic> data = doc.data()!;
      bool changed = false;
      bool needsRemoteBackfill = false;

      final MembershipStateData current = loadState();
      final dynamic rawDays = data['rest_together_completed_days'];
      if (rawDays is List) {
        final List<int> remoteDays = rawDays
            .whereType<num>()
            .map((num e) => e.toInt())
            .where((int v) => v > 0)
            .toList();
        final List<int> mergedDays = mergeStepLists(
          current.restTogetherCompletedDays,
          remoteDays,
        );
        if (mergedDays.length > remoteDays.length) {
          needsRemoteBackfill = true;
        }
        if (mergedDays.length != current.restTogetherCompletedDays.length ||
            !_sameIntList(mergedDays, current.restTogetherCompletedDays)) {
          await saveState(
            current.copyWith(restTogetherCompletedDays: mergedDays),
          );
          await preferences.putStringList(
            _scopedRestDaysKey(),
            mergedDays.map((int e) => e.toString()).toList(),
          );
          changed = true;
        }
      } else if (current.restTogetherCompletedDays.isNotEmpty) {
        needsRemoteBackfill = true;
      }

      final Map<String, List<String>> localLessons =
          _loadAllLocalShortProgramLessons();
      final dynamic rawLessons = data['short_program_completed_lessons'];
      if (rawLessons is Map) {
        final Map<String, List<String>> remoteLessons =
            <String, List<String>>{};
        rawLessons.forEach((dynamic k, dynamic v) {
          final String progId = k?.toString().trim() ?? '';
          if (progId.isNotEmpty && v is List) {
            remoteLessons[progId] = v
                .map((dynamic e) => e?.toString().trim() ?? '')
                .where((String s) => s.isNotEmpty)
                .toList();
          }
        });
        final Map<String, List<String>> mergedLessons = mergeLessonProgressMaps(
          localLessons,
          remoteLessons,
        );
        for (final MapEntry<String, List<String>> entry
            in mergedLessons.entries) {
          final int remoteCount = remoteLessons[entry.key]?.length ?? 0;
          if (entry.value.length > remoteCount) {
            needsRemoteBackfill = true;
          }
          final List<String> existing = loadCompletedLessons(entry.key);
          if (entry.value.length != existing.length) {
            await preferences.putStringList(
              _scopedShortProgKey(entry.key),
              entry.value,
            );
            changed = true;
          }
        }
      } else if (localLessons.isNotEmpty) {
        needsRemoteBackfill = true;
      }

      if (needsRemoteBackfill) {
        await _pushLearningProgressToRemote();
      }

      return changed;
    } catch (_) {
      return false;
    }
  }

  static bool _sameIntList(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  Future<void> _pushLearningProgressToRemote() async {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    if (uid.isEmpty || Firebase.apps.isEmpty) {
      return;
    }
    try {
      final MembershipStateData current = loadState();
      final Map<String, List<String>> allLessons =
          _loadAllLocalShortProgramLessons();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(<String, dynamic>{
            'rest_together_completed_days': current.restTogetherCompletedDays,
            'short_program_completed_lessons': allLessons,
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      final MembershipStateData current = loadState();
      final Map<String, List<String>> allLessons =
          _loadAllLocalShortProgramLessons();
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'membership_progress_$uid',
          updateType: 'membership_progress',
          payload: <String, dynamic>{
            'uid': uid,
            'rest_together_completed_days': current.restTogetherCompletedDays,
            'short_program_completed_lessons': allLessons,
          },
        ),
      );
    }
  }

  List<int> loadRestTogetherCompletedDays() {
    final MembershipStateData state = loadState();
    if (state.restTogetherCompletedDays.isNotEmpty) {
      return state.restTogetherCompletedDays;
    }
    final List<String>? stored = preferences.getStringList(
      _scopedRestDaysKey(),
    );
    return stored
            ?.map((String s) => int.tryParse(s) ?? 0)
            .where((int v) => v > 0)
            .toList() ??
        const <int>[];
  }

  Future<MembershipStateData> toggleRestTogetherStep(int stepNumber) async {
    final MembershipStateData current = loadState();
    final List<int> next = List<int>.from(current.restTogetherCompletedDays);
    if (next.contains(stepNumber)) {
      next.remove(stepNumber);
    } else {
      next.add(stepNumber);
    }
    final MembershipStateData updated = current.copyWith(
      restTogetherCompletedDays: next,
    );
    await saveState(updated);
    await preferences.putStringList(
      _scopedRestDaysKey(),
      next.map((int e) => e.toString()).toList(),
    );
    unawaited(_pushLearningProgressToRemote());
    return updated;
  }
}
