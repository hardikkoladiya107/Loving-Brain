import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

/// Gateway-agnostic checkout request handed to whichever payment SDK is
/// registered in [PaymentProviderHub] (Razorpay, Stripe, App Store IAP,
/// Google Play Billing, or [StubExternalPaymentProvider]).
class PaymentCheckoutRequest {
  const PaymentCheckoutRequest({
    required this.itemId,
    required this.title,
    required this.amount,
    this.currency = 'INR',
    this.externalCheckoutUrl = '',
    this.uid = '',
    this.orderId = '',
    this.bookingId = '',
    this.gateway = '',
    this.metadata = const <String, dynamic>{},
  });

  final String itemId;
  final String title;
  final double amount;
  final String currency;
  final String externalCheckoutUrl;
  final String uid;
  final String orderId;
  final String bookingId;
  final String gateway;
  final Map<String, dynamic> metadata;
}

/// Standardized checkout proof returned by any [PaymentProvider] so the server
/// can verify signatures, store receipts, and activate entitlements uniformly.
class PaymentCheckoutResult {
  const PaymentCheckoutResult({
    required this.succeeded,
    required this.paymentStatus,
    this.referenceId = '',
    this.message = '',
    this.gateway = 'stub',
    this.orderId = '',
    this.paymentId = '',
    this.signature = '',
    this.purchaseToken = '',
    this.rawPayload = const <String, dynamic>{},
  });

  final bool succeeded;
  final String paymentStatus;
  final String referenceId;
  final String message;
  final String gateway;
  final String orderId;
  final String paymentId;
  final String signature;
  final String purchaseToken;
  final Map<String, dynamic> rawPayload;
}

abstract class PaymentProvider {
  Future<PaymentCheckoutResult> startCheckout(PaymentCheckoutRequest request);
}

/// Central registry allowing a single payment gateway implementation to be
/// swapped in at startup without touching any screen, Cubit, or repository.
class PaymentProviderHub {
  PaymentProviderHub._();
  static final PaymentProviderHub instance = PaymentProviderHub._();

  PaymentProvider _provider = const StubExternalPaymentProvider();

  PaymentProvider get provider => _provider;

  void setProvider(PaymentProvider provider) {
    _provider = provider;
  }

  void reset() {
    _provider = const StubExternalPaymentProvider();
  }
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
      gateway: 'stub',
      orderId: request.orderId,
      paymentId: ref,
      message: AppLocale.trStatic(
        LocaleKeys.checkoutRecordedCleanlyToast,
        'Checkout recorded cleanly.',
      ),
    );
  }
}
