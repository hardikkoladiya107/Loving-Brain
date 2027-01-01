/**
 * Gateway-agnostic monetization and server entitlement service.
 *
 * Isolates catalog pricing, order intent creation, pluggable provider signature
 * / receipt verification (Razorpay, Stripe, Apple IAP, Google Play), webhook
 * processing, and atomic entitlement activation so any chosen payment gateway
 * can be dropped in without changing Flutter screens or client state flows.
 */
const crypto = require("crypto");
const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");
const {HttpsError} = require("firebase-functions/v2/https");
const {getPilotConfig} = require("./pilotConfigService");
const {
  DEFAULT_COMMISSION_RATE,
  calculateExpertCommission,
} = require("./carePartnerHelpers");

const PAYMENT_ORDERS_COL = "payment_orders";
const PAYMENT_RECEIPTS_COL = "payment_receipts";
const PROGRAM_ENTITLEMENTS_COL = "program_entitlements";
const EXPERT_BOOKINGS_COL = "expert_bookings";
const GUIDES_COL = "guides";
const USERS_COL = "users";

const ITEM_PLUS_MONTHLY = "lovingbrain_plus_monthly";
const ITEM_REST_TOGETHER = "rest_together_21d";
const ITEM_CARE_PASS_180 = "personal_care_pass_180";
const ITEM_CARE_PASS_365 = "personal_care_pass_365";
const ITEM_EXPERT_BOOKING = "expert_booking";

const PLUS_ENTITLEMENT_ID = "lovingbrain_plus";
const REST_TOGETHER_ENTITLEMENT_ID = "rest_together_21d";

const ALLOWED_GATEWAYS = new Set([
  "razorpay",
  "stripe",
  "apple_iap",
  "google_play",
  "stub",
  "external_checkout",
]);

/**
 * Adds one calendar month clamped cleanly to month-end.
 * @param {Date} from Reference timestamp.
 * @return {Date} Date one month ahead.
 */
function addOneMonthClamped(from) {
  const year = from.getUTCFullYear();
  const month = from.getUTCMonth();
  const nextMonthIndex = month + 1;
  const targetYear = year + Math.floor(nextMonthIndex / 12);
  const targetMonth = nextMonthIndex % 12;
  const maxDay = new Date(Date.UTC(targetYear, targetMonth + 1, 0)).getUTCDate();
  const safeDay = Math.min(from.getUTCDate(), maxDay);
  return new Date(
      Date.UTC(
          targetYear,
          targetMonth,
          safeDay,
          from.getUTCHours(),
          from.getUTCMinutes(),
          from.getUTCSeconds(),
      ),
  );
}

/**
 * Converts Firestore Timestamp or ISO string safely to a Date or null.
 * @param {*} raw Firestore timestamp or date-like value.
 * @return {Date|null} Parsed date or null.
 */
function parseDateOrNull(raw) {
  if (!raw) return null;
  if (typeof raw.toDate === "function") return raw.toDate();
  const d = raw instanceof Date ? raw : new Date(raw);
  return Number.isNaN(d.getTime()) ? null : d;
}

/**
 * Compares two ASCII/hex signatures safely in constant time.
 * @param {string} a Expected signature.
 * @param {string} b Provided signature.
 * @return {boolean} True when both non-empty strings match exactly.
 */
function timingSafeEqualString(a, b) {
  const left = Buffer.from(String(a || ""), "utf8");
  const right = Buffer.from(String(b || ""), "utf8");
  if (left.length === 0 || left.length !== right.length) {
    return false;
  }
  return crypto.timingSafeEqual(left, right);
}

/**
 * Resolves server-authoritative pricing and metadata for any purchasable item.
 * Never trusts client-submitted amounts.
 * @param {object} db Firestore handle.
 * @param {object} params Catalog lookup params.
 * @return {Promise<object>} Authoritative item specification.
 */
async function resolveCatalogItem(db, {itemId, bookingId = ""}) {
  const cleanId = String(itemId || "").trim();
  const pilotConfig = await getPilotConfig(db);

  if (cleanId === ITEM_PLUS_MONTHLY) {
    return {
      itemId: ITEM_PLUS_MONTHLY,
      title: "LovingBrain Plus Monthly",
      amount: Math.max(1, Number(pilotConfig.plusMonthlyPriceInr || 499)),
      currency: "INR",
      billingCycle: "monthly",
      entitlementId: PLUS_ENTITLEMENT_ID,
      requiresPaidFlag: true,
    };
  }
  if (cleanId === ITEM_REST_TOGETHER) {
    return {
      itemId: ITEM_REST_TOGETHER,
      title: "Rest Together (21-day mentor-led program)",
      amount: Math.max(1, Number(pilotConfig.restTogetherPriceInr || 5499)),
      currency: "INR",
      billingCycle: "one_time",
      entitlementId: REST_TOGETHER_ENTITLEMENT_ID,
      requiresPaidFlag: true,
    };
  }
  if (cleanId === ITEM_CARE_PASS_180 || cleanId === ITEM_CARE_PASS_365) {
    const durationDays = cleanId === ITEM_CARE_PASS_365 ? 365 : 180;
    return {
      itemId: cleanId,
      title: `Personal Care Pass (${durationDays} days)`,
      amount: durationDays === 365 ? 899 : 499,
      currency: "INR",
      billingCycle: "one_time",
      durationDays,
      entitlementId: "personal_care_pass",
      requiresPaidFlag: true,
    };
  }
  if (cleanId === ITEM_EXPERT_BOOKING) {
    const cleanBookingId = String(bookingId || "").trim();
    if (!cleanBookingId) {
      throw new HttpsError(
          "invalid-argument",
          "bookingId is required for expert booking checkout.",
      );
    }
    const bookingSnap = await db
        .collection(EXPERT_BOOKINGS_COL)
        .doc(cleanBookingId)
        .get();
    if (!bookingSnap.exists) {
      throw new HttpsError("not-found", "Expert booking not found.");
    }
    const bData = bookingSnap.data() || {};
    let serverAmount = Number(bData.amount || 0);
    if (bData.specialist_id) {
      const guideSnap = await db
          .collection(GUIDES_COL)
          .doc(String(bData.specialist_id))
          .get();
      if (guideSnap.exists) {
        const gData = guideSnap.data() || {};
        const guideFee = Number(
            gData.priceAmount ?? gData.price_amount ?? gData.price ?? 0,
        );
        if (guideFee > 0) {
          serverAmount = guideFee;
        }
      }
    }
    return {
      itemId: ITEM_EXPERT_BOOKING,
      bookingId: cleanBookingId,
      title: `1-on-1 Session (${String(bData.specialist_name || "Specialist")})`,
      amount: Math.max(0, serverAmount),
      currency: String(bData.currency || "INR"),
      billingCycle: "one_time",
      requiresPaidFlag: true,
    };
  }

  throw new HttpsError("invalid-argument", `Unsupported purchase item: ${cleanId}`);
}

/**
 * Verifies a client or gateway proof against configured secrets / receipts.
 * Fail-closed when REQUIRE_VERIFIED_PAYMENT !== "false".
 * @param {object} db Firestore handle.
 * @param {object} params Verification payload.
 * @return {Promise<{verified: boolean, reason: string, receiptId: string}>} Verification outcome.
 */
async function verifyGatewayProof(
    db,
    {
      uid,
      orderId = "",
      receiptId = "",
      gateway = "stub",
      gatewayOrderId = "",
      gatewayPaymentId = "",
      gatewaySignature = "",
      purchaseToken = "",
    },
) {
  const cleanGateway = String(gateway || "stub").trim().toLowerCase();
  const resolvedReceiptId = String(
      receiptId || gatewayPaymentId || orderId || "",
  ).trim();

  if (resolvedReceiptId) {
    const existingReceipt = await db
        .collection(PAYMENT_RECEIPTS_COL)
        .doc(resolvedReceiptId)
        .get();
    if (existingReceipt.exists) {
      const rData = existingReceipt.data() || {};
      if (rData.family_id && rData.family_id !== uid) {
        throw new HttpsError(
            "permission-denied",
            "Payment reference belongs to another account.",
        );
      }
      if (rData.verified === true || rData.status === "paid") {
        return {
          verified: true,
          reason: "verified_receipt_record",
          receiptId: resolvedReceiptId,
        };
      }
    }
  }

  if (cleanGateway === "razorpay" && process.env.RAZORPAY_KEY_SECRET) {
    const signedPayload = `${gatewayOrderId || orderId}|${gatewayPaymentId}`;
    const expected = crypto
        .createHmac("sha256", process.env.RAZORPAY_KEY_SECRET)
        .update(signedPayload)
        .digest("hex");
    if (gatewayPaymentId &&
        (gatewayOrderId || orderId) &&
        timingSafeEqualString(expected, gatewaySignature)) {
      return {
        verified: true,
        reason: "razorpay_hmac_verified",
        receiptId: gatewayPaymentId,
      };
    }
    return {
      verified: false,
      reason: "Invalid Razorpay payment signature.",
      receiptId: resolvedReceiptId,
    };
  }

  if (cleanGateway === "stripe" &&
      process.env.STRIPE_SECRET_KEY &&
      gatewayPaymentId) {
    // Webhook normally persists payment_receipts; without webhook yet, verify
    // only if a custom Stripe verifier / webhook receipt exists.
    return {
      verified: false,
      reason: "Awaiting confirmed Stripe payment webhook.",
      receiptId: resolvedReceiptId,
    };
  }

  if ((cleanGateway === "apple_iap" || cleanGateway === "google_play") &&
      purchaseToken &&
      process.env.IAP_SHARED_SECRET) {
    return {
      verified: false,
      reason: "Awaiting store receipt verification.",
      receiptId: resolvedReceiptId,
    };
  }

  if (process.env.REQUIRE_VERIFIED_PAYMENT === "false") {
    return {
      verified: Boolean(resolvedReceiptId),
      reason: "dev_unverified_allowed",
      receiptId: resolvedReceiptId || `dev_${Date.now()}`,
    };
  }

  return {
    verified: false,
    reason: "Payment has not been verified by the server.",
    receiptId: resolvedReceiptId,
  };
}

/**
 * Creates a server-authoritative order intent ready to hand to any gateway SDK.
 * @param {object} db Firestore handle.
 * @param {object} params Order parameters.
 * @return {Promise<object>} Order summary.
 */
async function createPaymentOrder(
    db,
    {uid, itemId, bookingId = "", gateway = "", idempotencyKey = ""},
) {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  const pilotConfig = await getPilotConfig(db);
  if (pilotConfig.enablePaidSubscriptions !== true) {
    throw new HttpsError(
        "failed-precondition",
        "Paid purchases are currently turned off.",
    );
  }
  const item = await resolveCatalogItem(db, {itemId, bookingId});
  if (item.itemId === ITEM_EXPERT_BOOKING) {
    const bookingSnap = await db
        .collection(EXPERT_BOOKINGS_COL)
        .doc(item.bookingId)
        .get();
    const bData = bookingSnap.data() || {};
    if (bData.family_id && bData.family_id !== uid) {
      throw new HttpsError("permission-denied", "Access denied.");
    }
  }

  const safeGateway = ALLOWED_GATEWAYS.has(String(gateway || "").toLowerCase()) ?
    String(gateway).toLowerCase() :
    "unassigned";
  const cleanIdem = String(idempotencyKey || "")
      .replace(/[^a-zA-Z0-9_-]/g, "")
      .slice(0, 64);
  const orderId = cleanIdem ?
    `ord_${uid.slice(0, 8)}_${cleanIdem}` :
    `ord_${Date.now()}_${crypto.randomBytes(4).toString("hex")}`;

  const orderRef = db.collection(PAYMENT_ORDERS_COL).doc(orderId);
  const existing = await orderRef.get();
  if (existing.exists) {
    const data = existing.data() || {};
    if (data.family_id !== uid) {
      throw new HttpsError("permission-denied", "Order access denied.");
    }
    return {
      orderId,
      itemId: data.item_id,
      title: data.title,
      amount: data.amount,
      amountMinorUnits: Math.round(Number(data.amount || 0) * 100),
      currency: data.currency || "INR",
      status: data.status || "created",
      gateway: data.gateway || safeGateway,
    };
  }

  const now = new Date();
  const payload = {
    order_id: orderId,
    family_id: uid,
    item_id: item.itemId,
    booking_id: item.bookingId || null,
    title: item.title,
    amount: item.amount,
    amount_minor_units: Math.round(item.amount * 100),
    currency: item.currency,
    billing_cycle: item.billingCycle,
    gateway: safeGateway,
    status: "created",
    created_at: admin.firestore.Timestamp.fromDate(now),
    updated_at: admin.firestore.Timestamp.fromDate(now),
  };
  await orderRef.set(payload);

  return {
    orderId,
    itemId: item.itemId,
    title: item.title,
    amount: item.amount,
    amountMinorUnits: Math.round(item.amount * 100),
    currency: item.currency,
    status: "created",
    gateway: safeGateway,
  };
}

/**
 * Persists a verified receipt and grants the corresponding entitlement atomically.
 * Shared by client verification calls and incoming server payment webhooks.
 * @param {object} db Firestore handle.
 * @param {object} params Activation payload.
 * @return {Promise<object>} Entitlement and receipt summary.
 */
async function grantEntitlementForVerifiedReceipt(
    db,
    {
      uid,
      itemId,
      receiptId,
      orderId = "",
      bookingId = "",
      gateway = "stub",
      now = new Date(),
    },
) {
  const item = await resolveCatalogItem(db, {itemId, bookingId});
  const receiptRef = db.collection(PAYMENT_RECEIPTS_COL).doc(receiptId);
  const userRef = db.collection(USERS_COL).doc(uid);

  const batch = db.batch();
  batch.set(
      receiptRef,
      {
        receipt_id: receiptId,
        family_id: uid,
        order_id: orderId || null,
        booking_id: bookingId || null,
        item_id: item.itemId,
        amount: item.amount,
        currency: item.currency,
        gateway: String(gateway || "stub"),
        status: "paid",
        verified: true,
        verified_at: admin.firestore.Timestamp.fromDate(now),
        updated_at: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );

  if (orderId) {
    batch.set(
        db.collection(PAYMENT_ORDERS_COL).doc(orderId),
        {
          status: "paid",
          receipt_id: receiptId,
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
  }

  let nextRenewalIso = null;
  let enrolledAtIso = null;

  if (item.itemId === ITEM_PLUS_MONTHLY) {
    const entRef = db
        .collection(PROGRAM_ENTITLEMENTS_COL)
        .doc(`${uid}_${PLUS_ENTITLEMENT_ID}`);
    const existingEnt = await entRef.get();
    const existingUntil = existingEnt.exists ?
      parseDateOrNull((existingEnt.data() || {}).unlocked_until) :
      null;
    const baseDate = existingUntil && existingUntil > now ? existingUntil : now;
    const nextRenewal = addOneMonthClamped(baseDate);
    nextRenewalIso = nextRenewal.toISOString();

    batch.set(
        entRef,
        {
          family_id: uid,
          program_id: PLUS_ENTITLEMENT_ID,
          source: "lovingbrain_plus",
          full_access: true,
          unlocked_until: admin.firestore.Timestamp.fromDate(nextRenewal),
          will_cancel_at_period_end: false,
          receipt_id: receiptId,
          paid_amount_inr: item.amount,
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
    batch.set(
        userRef,
        {
          subscription_tier: "lovingBrainPlus",
          subscription_next_renewal_at: admin.firestore.Timestamp.fromDate(
              nextRenewal,
          ),
          subscription_will_cancel_at_period_end: false,
          subscription_last_receipt_id: receiptId,
          subscription_plus_paid_amount_inr: item.amount,
          updated_date: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
  } else if (item.itemId === ITEM_REST_TOGETHER) {
    enrolledAtIso = now.toISOString();
    const entRef = db
        .collection(PROGRAM_ENTITLEMENTS_COL)
        .doc(`${uid}_${REST_TOGETHER_ENTITLEMENT_ID}`);
    batch.set(
        entRef,
        {
          family_id: uid,
          program_id: REST_TOGETHER_ENTITLEMENT_ID,
          source: "rest_together_one_time",
          full_access: true,
          unlocked_until: null,
          enrolled_at: admin.firestore.Timestamp.fromDate(now),
          receipt_id: receiptId,
          paid_amount_inr: item.amount,
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
    batch.set(
        userRef,
        {
          rest_together_enrolled: true,
          rest_together_enrolled_at: admin.firestore.Timestamp.fromDate(now),
          rest_together_receipt_id: receiptId,
          rest_together_paid_amount_inr: item.amount,
          updated_date: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
  } else if (item.itemId === ITEM_EXPERT_BOOKING && item.bookingId) {
    const bookingRef = db
        .collection(EXPERT_BOOKINGS_COL)
        .doc(item.bookingId);
    const bookingSnap = await bookingRef.get();
    const bData = bookingSnap.exists ? bookingSnap.data() || {} : {};
    const {commissionRate, commissionAmount} = calculateExpertCommission({
      amount: item.amount,
      commissionRate: Number(bData.commission_rate || DEFAULT_COMMISSION_RATE),
    });
    batch.set(
        bookingRef,
        {
          payment_status: "paid",
          status: "confirmed",
          payment_reference: receiptId,
          amount: item.amount,
          commission_rate: commissionRate,
          commission_amount: commissionAmount,
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
  }

  await batch.commit();

  if (item.itemId === ITEM_CARE_PASS_180 || item.itemId === ITEM_CARE_PASS_365) {
    const {activatePersonalCarePass} = require("./carePartnerService");
    const passRes = await activatePersonalCarePass(db, {
      uid,
      paymentRef: receiptId,
      durationDays: item.durationDays || 180,
    });
    return {
      ok: true,
      verified: true,
      receiptId,
      itemId: item.itemId,
      amount: item.amount,
      currency: item.currency,
      carePass: passRes.carePass,
    };
  }

  return {
    ok: true,
    verified: true,
    receiptId,
    itemId: item.itemId,
    amount: item.amount,
    currency: item.currency,
    nextRenewalAt: nextRenewalIso,
    enrolledAt: enrolledAtIso,
  };
}

/**
 * Verifies a client checkout response and activates entitlements server-side.
 * @param {object} db Firestore handle.
 * @param {object} params Verification request parameters.
 * @return {Promise<object>} Activation response.
 */
async function verifyPaymentAndActivate(db, params) {
  const {
    uid,
    itemId,
    orderId = "",
    receiptId = "",
    gateway = "stub",
    gatewayOrderId = "",
    gatewayPaymentId = "",
    gatewaySignature = "",
    purchaseToken = "",
    bookingId = "",
  } = params || {};

  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  const pilotConfig = await getPilotConfig(db);
  if (pilotConfig.enablePaidSubscriptions !== true) {
    throw new HttpsError(
        "failed-precondition",
        "Paid subscriptions are currently turned off.",
    );
  }

  const check = await verifyGatewayProof(db, {
    uid,
    orderId,
    receiptId,
    gateway,
    gatewayOrderId,
    gatewayPaymentId,
    gatewaySignature,
    purchaseToken,
  });

  if (!check.verified) {
    throw new HttpsError("failed-precondition", check.reason);
  }

  return grantEntitlementForVerifiedReceipt(db, {
    uid,
    itemId,
    receiptId: check.receiptId,
    orderId,
    bookingId,
    gateway,
  });
}

/**
 * Processes inbound payment gateway webhooks idempotently.
 * @param {object} db Firestore handle.
 * @param {object} params HTTP webhook request data.
 * @return {Promise<object>} Webhook processing outcome.
 */
async function processPaymentWebhook(
    db,
    {gateway = "", rawBody = "", headers = {}, payload = {}},
) {
  const cleanGateway = String(
      gateway || headers["x-payment-gateway"] || "",
  )
      .trim()
      .toLowerCase();
  const normalizedHeaders = {};
  for (const [k, v] of Object.entries(headers || {})) {
    normalizedHeaders[String(k).toLowerCase()] = String(v || "");
  }

  if (cleanGateway === "razorpay" && process.env.RAZORPAY_WEBHOOK_SECRET) {
    const sig = normalizedHeaders["x-razorpay-signature"] || "";
    const expected = crypto
        .createHmac("sha256", process.env.RAZORPAY_WEBHOOK_SECRET)
        .update(String(rawBody || ""))
        .digest("hex");
    if (!timingSafeEqualString(expected, sig)) {
      return {ok: false, status: 401, error: "Invalid Razorpay webhook signature."};
    }
  } else if (process.env.PAYMENT_WEBHOOK_SECRET) {
    const secretHeader = normalizedHeaders["x-payment-webhook-secret"] || "";
    if (!timingSafeEqualString(process.env.PAYMENT_WEBHOOK_SECRET, secretHeader)) {
      return {ok: false, status: 401, error: "Unauthorized webhook request."};
    }
  } else if (process.env.REQUIRE_VERIFIED_PAYMENT !== "false") {
    return {
      ok: false,
      status: 503,
      error: "Payment webhook secret is not configured.",
    };
  }

  const eventType = String(payload.event || payload.type || "").toLowerCase();
  const notes = payload.notes || payload.metadata || {};
  const uid = String(payload.uid || notes.uid || notes.family_id || "").trim();
  const itemId = String(payload.itemId || notes.itemId || "").trim();
  const receiptId = String(
      payload.receiptId || payload.paymentId || payload.id || "",
  ).trim();
  const orderId = String(payload.orderId || notes.orderId || "").trim();
  const bookingId = String(payload.bookingId || notes.bookingId || "").trim();

  if (!uid || !itemId || !receiptId) {
    return {
      ok: false,
      status: 400,
      error: "Webhook payload missing uid, itemId, or receiptId.",
    };
  }

  if (eventType.includes("fail") || eventType.includes("refund")) {
    const isRefund = eventType.includes("refund");
    const now = new Date();
    const revBatch = db.batch();
    revBatch.set(
        db.collection(PAYMENT_RECEIPTS_COL).doc(receiptId),
        {
          receipt_id: receiptId,
          family_id: uid,
          item_id: itemId,
          status: isRefund ? "refunded" : "failed",
          verified: false,
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
    if (isRefund) {
      if (itemId === ITEM_PLUS_MONTHLY) {
        revBatch.set(
            db
                .collection(PROGRAM_ENTITLEMENTS_COL)
                .doc(`${uid}_${PLUS_ENTITLEMENT_ID}`),
            {
              family_id: uid,
              full_access: false,
              revoked_at: admin.firestore.Timestamp.fromDate(now),
              updated_at: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
        revBatch.set(
            db.collection(USERS_COL).doc(uid),
            {
              subscription_tier: "free",
              subscription_will_cancel_at_period_end: false,
              updated_date: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
      } else if (itemId === ITEM_REST_TOGETHER) {
        revBatch.set(
            db
                .collection(PROGRAM_ENTITLEMENTS_COL)
                .doc(`${uid}_${REST_TOGETHER_ENTITLEMENT_ID}`),
            {
              family_id: uid,
              full_access: false,
              revoked_at: admin.firestore.Timestamp.fromDate(now),
              updated_at: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
        revBatch.set(
            db.collection(USERS_COL).doc(uid),
            {
              rest_together_enrolled: false,
              updated_date: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
      } else if (itemId === ITEM_EXPERT_BOOKING && bookingId) {
        revBatch.set(
            db.collection(EXPERT_BOOKINGS_COL).doc(bookingId),
            {
              payment_status: "refunded",
              status: "cancelled",
              updated_at: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
      }
    }
    await revBatch.commit();
    return {
      ok: true,
      status: 200,
      action: isRefund ? "refund_revoked" : "failure_recorded",
    };
  }

  const granted = await grantEntitlementForVerifiedReceipt(db, {
    uid,
    itemId,
    receiptId,
    orderId,
    bookingId,
    gateway: cleanGateway || "webhook",
  });
  logger.info("Processed verified payment webhook", {uid, itemId, receiptId});
  return {ok: true, status: 200, granted};
}

/**
 * Restores active subscription and one-time program entitlements from server records.
 * @param {object} db Firestore handle.
 * @param {object} params Caller params.
 * @return {Promise<object>} Canonical membership state snapshot.
 */
async function restoreMembershipEntitlements(db, {uid}) {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  const now = new Date();
  const [userSnap, plusEntSnap, restEntSnap] = await Promise.all([
    db.collection(USERS_COL).doc(uid).get(),
    db.collection(PROGRAM_ENTITLEMENTS_COL).doc(`${uid}_${PLUS_ENTITLEMENT_ID}`).get(),
    db
        .collection(PROGRAM_ENTITLEMENTS_COL)
        .doc(`${uid}_${REST_TOGETHER_ENTITLEMENT_ID}`)
        .get(),
  ]);

  const userData = userSnap.exists ? userSnap.data() || {} : {};
  const plusData = plusEntSnap.exists ? plusEntSnap.data() || {} : null;
  const restData = restEntSnap.exists ? restEntSnap.data() || {} : null;

  const plusUntil = plusData ?
    parseDateOrNull(plusData.unlocked_until) :
    parseDateOrNull(userData.subscription_next_renewal_at);
  const plusActive = Boolean(
      (plusData && plusData.full_access === true && (!plusUntil || plusUntil > now)) ||
      (userData.subscription_tier === "lovingBrainPlus" &&
        (!plusUntil || plusUntil > now)),
  );

  const restEnrolled = Boolean(
      (restData && restData.full_access === true) ||
      userData.rest_together_enrolled === true,
  );
  const restEnrolledAt = restData ?
    parseDateOrNull(restData.enrolled_at) :
    parseDateOrNull(userData.rest_together_enrolled_at);

  const completedDays = Array.isArray(userData.rest_together_completed_days) ?
    userData.rest_together_completed_days
        .map((n) => Number(n))
        .filter((n) => Number.isInteger(n) && n > 0) :
    [];

  const plusRevoked = Boolean(
      (plusData && (plusData.revoked_at || plusData.full_access === false)) ||
      (userData.subscription_last_receipt_id && !plusActive),
  );
  const restRevoked = Boolean(
      (restData && (restData.revoked_at || restData.full_access === false)) ||
      (userData.rest_together_receipt_id && !restEnrolled),
  );

  return {
    tier: plusActive ? "lovingBrainPlus" : "free",
    plusRevoked,
    restRevoked,
    nextRenewalAt: plusActive && plusUntil ? plusUntil.toISOString() : null,
    willCancelAtPeriodEnd: plusActive ?
      Boolean(
          (plusData && plusData.will_cancel_at_period_end) ||
          userData.subscription_will_cancel_at_period_end,
      ) :
      false,
    lastReceiptId: String(
        (plusData && plusData.receipt_id) ||
        userData.subscription_last_receipt_id ||
        "",
    ),
    plusPaidAmountInr: Number(
        (plusData && plusData.paid_amount_inr) ||
        userData.subscription_plus_paid_amount_inr ||
        0,
    ),
    restTogetherEnrolled: restEnrolled,
    restTogetherEnrolledAt: restEnrolledAt ? restEnrolledAt.toISOString() : null,
    restTogetherCompletedDays: completedDays,
    restTogetherReceiptId: String(
        (restData && restData.receipt_id) ||
        userData.rest_together_receipt_id ||
        "",
    ),
    restTogetherPaidAmountInr: Number(
        (restData && restData.paid_amount_inr) ||
        userData.rest_together_paid_amount_inr ||
        0,
    ),
  };
}

/**
 * Updates future auto-renewal preference for an active LovingBrain Plus subscription.
 * @param {object} db Firestore handle.
 * @param {object} params Preference update payload.
 * @return {Promise<object>} Updated renewal flag.
 */
async function updatePlusRenewalPreference(db, {uid, willCancelAtPeriodEnd}) {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  const flag = Boolean(willCancelAtPeriodEnd);
  const now = new Date();
  const batch = db.batch();
  batch.set(
      db.collection(PROGRAM_ENTITLEMENTS_COL).doc(`${uid}_${PLUS_ENTITLEMENT_ID}`),
      {
        family_id: uid,
        will_cancel_at_period_end: flag,
        updated_at: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );
  batch.set(
      db.collection(USERS_COL).doc(uid),
      {
        subscription_will_cancel_at_period_end: flag,
        updated_date: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );
  await batch.commit();
  return {ok: true, willCancelAtPeriodEnd: flag};
}

module.exports = {
  ITEM_PLUS_MONTHLY,
  ITEM_REST_TOGETHER,
  ITEM_CARE_PASS_180,
  ITEM_CARE_PASS_365,
  ITEM_EXPERT_BOOKING,
  PLUS_ENTITLEMENT_ID,
  REST_TOGETHER_ENTITLEMENT_ID,
  addOneMonthClamped,
  resolveCatalogItem,
  verifyGatewayProof,
  createPaymentOrder,
  grantEntitlementForVerifiedReceipt,
  verifyPaymentAndActivate,
  processPaymentWebhook,
  restoreMembershipEntitlements,
  updatePlusRenewalPreference,
};
