import 'dart:convert';

import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/payment_provider.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/preferances.dart';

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

  PaymentProvider _paymentProvider = const StubExternalPaymentProvider();
  bool _checkoutInFlight = false;

  void setPaymentProvider(PaymentProvider provider) {
    _paymentProvider = provider;
  }

  MembershipStateData loadState() {
    final String raw = preferences.getString(_membershipKey) ?? '';
    if (raw.isEmpty) {
      return const MembershipStateData();
    }
    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
      final String tierRaw = map['tier']?.toString() ?? 'free';
      final SubscriptionTier tier = SubscriptionTier.values.firstWhere(
        (SubscriptionTier e) => e.name == tierRaw,
        orElse: () => SubscriptionTier.free,
      );
      final List<int> days =
          (map['restTogetherCompletedDays'] as List<dynamic>?)
              ?.map((dynamic e) => (e as num).toInt())
              .toList() ??
          const <int>[];
      return MembershipStateData(
        tier: tier,
        nextRenewalAt: DateTime.tryParse(
          map['nextRenewalAt']?.toString() ?? '',
        ),
        willCancelAtPeriodEnd: map['willCancelAtPeriodEnd'] == true,
        lastReceiptId: map['lastReceiptId']?.toString() ?? '',
        restTogetherEnrolled: map['restTogetherEnrolled'] == true,
        restTogetherEnrolledAt: DateTime.tryParse(
          map['restTogetherEnrolledAt']?.toString() ?? '',
        ),
        restTogetherCompletedDays: days,
        restTogetherReceiptId: map['restTogetherReceiptId']?.toString() ?? '',
      );
    } catch (_) {
      return const MembershipStateData();
    }
  }

  Future<void> saveState(MembershipStateData state) async {
    await preferences.putString(
      _membershipKey,
      jsonEncode(<String, dynamic>{
        'tier': state.tier.name,
        'nextRenewalAt': state.nextRenewalAt?.toIso8601String(),
        'willCancelAtPeriodEnd': state.willCancelAtPeriodEnd,
        'lastReceiptId': state.lastReceiptId,
        'restTogetherEnrolled': state.restTogetherEnrolled,
        'restTogetherEnrolledAt': state.restTogetherEnrolledAt
            ?.toIso8601String(),
        'restTogetherCompletedDays': state.restTogetherCompletedDays,
        'restTogetherReceiptId': state.restTogetherReceiptId,
      }),
    );
  }

  /// True when the user holds either LovingBrain Plus OR an active Clinic Care Pass.
  bool hasEligibleProgramAndTrackingAccess(CarePartnerSnapshot? snapshot) {
    final MembershipStateData membership = loadState();
    if (membership.isPlusActive) {
      return true;
    }
    if (snapshot != null && snapshot.carePass.hasFullProgramAccess()) {
      return true;
    }
    return false;
  }

  Future<ApiResultStatus<MembershipStateData>> completePurchase({
    required CheckoutItemKind kind,
    MembershipConfig config = ProgramsAndExpertContent.defaultConfig,
  }) async {
    if (_checkoutInFlight) {
      return ApiResultStatus<MembershipStateData>.error(
        error: Exception('A checkout request is already in progress.'),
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
      final PaymentCheckoutResult result = await _paymentProvider.startCheckout(
        PaymentCheckoutRequest(
          itemId: kind == CheckoutItemKind.plusSubscription
              ? 'lovingbrain_plus_monthly'
              : 'rest_together_21d',
          title: kind == CheckoutItemKind.plusSubscription
              ? 'LovingBrain Plus Monthly'
              : 'Rest Together (21-day mentor-led program)',
          amount: kind == CheckoutItemKind.plusSubscription
              ? config.plusMonthlyPriceInr.toDouble()
              : config.restTogetherPriceInr.toDouble(),
        ),
      );

      if (!result.succeeded) {
        return ApiResultStatus<MembershipStateData>.error(
          error: Exception(
            result.message.isNotEmpty
                ? result.message
                : 'Payment did not complete. No charge was finalised; please try again.',
          ),
        );
      }

      final DateTime now = DateTime.now();
      final MembershipStateData nextState;
      if (kind == CheckoutItemKind.plusSubscription) {
        nextState = current.copyWith(
          tier: SubscriptionTier.lovingBrainPlus,
          nextRenewalAt: DateTime(now.year, now.month + 1, now.day),
          willCancelAtPeriodEnd: false,
          lastReceiptId: result.referenceId,
        );
      } else {
        nextState = current.copyWith(
          restTogetherEnrolled: true,
          restTogetherEnrolledAt: now,
          restTogetherReceiptId: result.referenceId,
        );
      }

      await saveState(nextState);
      return ApiResultStatus<MembershipStateData>.data(data: nextState);
    } catch (e) {
      return ApiResultStatus<MembershipStateData>.error(
        error: Exception('Unable to complete checkout. Please retry safely.'),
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
    return updated;
  }

  List<String> loadCompletedLessons(String programId) {
    return preferences.getStringList(
          '$_shortProgramProgressPrefix$programId',
        ) ??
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
      await preferences.putStringList(
        '$_shortProgramProgressPrefix$programId',
        current,
      );
    }
    return current;
  }

  List<int> loadRestTogetherCompletedDays() {
    final MembershipStateData state = loadState();
    if (state.restTogetherCompletedDays.isNotEmpty) {
      return state.restTogetherCompletedDays;
    }
    final List<String>? stored = preferences.getStringList(
      _restTogetherChecklistPrefix,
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
      _restTogetherChecklistPrefix,
      next.map((int e) => e.toString()).toList(),
    );
    return updated;
  }
}
