import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

/// Clean PaymentProvider abstraction for Personal Care Pass and My Experts
/// 1-on-1 bookings. Ready to swap in Razorpay / Stripe / IAP without UI changes.
class PaymentCheckoutRequest {
  const PaymentCheckoutRequest({
    required this.itemId,
    required this.title,
    required this.amount,
    this.currency = 'INR',
    this.externalCheckoutUrl = '',
  });

  final String itemId;
  final String title;
  final double amount;
  final String currency;
  final String externalCheckoutUrl;
}

class PaymentCheckoutResult {
  const PaymentCheckoutResult({
    required this.succeeded,
    required this.paymentStatus,
    this.referenceId = '',
    this.message = '',
  });

  final bool succeeded;
  final String paymentStatus;
  final String referenceId;
  final String message;
}

abstract class PaymentProvider {
  Future<PaymentCheckoutResult> startCheckout(PaymentCheckoutRequest request);
}

class StubExternalPaymentProvider implements PaymentProvider {
  const StubExternalPaymentProvider();

  @override
  Future<PaymentCheckoutResult> startCheckout(
    PaymentCheckoutRequest request,
  ) async {
    final String ref = 'ext_${DateTime.now().millisecondsSinceEpoch}';
    return PaymentCheckoutResult(
      succeeded: true,
      paymentStatus: request.externalCheckoutUrl.trim().isNotEmpty
          ? 'external_checkout'
          : 'paid',
      referenceId: ref,
      message: AppLocale.trStatic(
        LocaleKeys.checkoutRecordedCleanlyToast,
        'Checkout recorded cleanly.',
      ),
    );
  }
}
