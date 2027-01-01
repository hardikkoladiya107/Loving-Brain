/**
 * Cloud Functions controller for gateway-agnostic payment orders, server
 * receipt verification, entitlement restore, and inbound provider webhooks.
 */
const {onCall, onRequest, HttpsError} = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const paymentService = require("../services/paymentService");

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

/**
 * Ensures request carries a signed-in Firebase user.
 * @param {object} request Callable request.
 * @return {string} Authenticated UID.
 */
function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  return request.auth.uid;
}

exports.createPaymentOrder = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return paymentService.createPaymentOrder(db, {
    uid,
    itemId: typeof data.itemId === "string" ? data.itemId.trim() : "",
    bookingId: typeof data.bookingId === "string" ? data.bookingId.trim() : "",
    gateway: typeof data.gateway === "string" ? data.gateway.trim() : "",
    idempotencyKey:
      typeof data.idempotencyKey === "string" ?
        data.idempotencyKey.trim() :
        "",
  });
});

exports.verifyPaymentAndActivate = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return paymentService.verifyPaymentAndActivate(db, {
    uid,
    itemId: typeof data.itemId === "string" ? data.itemId.trim() : "",
    orderId: typeof data.orderId === "string" ? data.orderId.trim() : "",
    receiptId: typeof data.receiptId === "string" ? data.receiptId.trim() : "",
    gateway: typeof data.gateway === "string" ? data.gateway.trim() : "stub",
    gatewayOrderId:
      typeof data.gatewayOrderId === "string" ?
        data.gatewayOrderId.trim() :
        "",
    gatewayPaymentId:
      typeof data.gatewayPaymentId === "string" ?
        data.gatewayPaymentId.trim() :
        "",
    gatewaySignature:
      typeof data.gatewaySignature === "string" ?
        data.gatewaySignature.trim() :
        "",
    purchaseToken:
      typeof data.purchaseToken === "string" ? data.purchaseToken.trim() : "",
    bookingId: typeof data.bookingId === "string" ? data.bookingId.trim() : "",
  });
});

exports.restoreMembershipEntitlements = onCall(async (request) => {
  const uid = requireAuth(request);
  return paymentService.restoreMembershipEntitlements(db, {uid});
});

exports.updatePlusRenewalPreference = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return paymentService.updatePlusRenewalPreference(db, {
    uid,
    willCancelAtPeriodEnd: Boolean(data.willCancelAtPeriodEnd),
  });
});

exports.paymentWebhook = onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set(
      "Access-Control-Allow-Headers",
      "Content-Type, Authorization, x-payment-gateway, x-razorpay-signature, x-payment-webhook-secret",
  );
  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }
  if (req.method !== "POST") {
    return res.status(405).send({ok: false, error: "Method not allowed"});
  }
  const rawBody = req.rawBody ?
    req.rawBody.toString("utf8") :
    JSON.stringify(req.body || {});
  const result = await paymentService.processPaymentWebhook(db, {
    gateway: typeof req.query.gateway === "string" ? req.query.gateway : "",
    rawBody,
    headers: req.headers || {},
    payload: req.body || {},
  });
  return res.status(result.status || 200).send(result);
});
