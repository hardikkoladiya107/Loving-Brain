const test = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("crypto");

const {
  createExpertBooking,
} = require("../services/carePartnerService");
const {
  ITEM_PLUS_MONTHLY,
  ITEM_REST_TOGETHER,
  ITEM_EXPERT_BOOKING,
  createPaymentOrder,
  verifyPaymentAndActivate,
  processPaymentWebhook,
  restoreMembershipEntitlements,
  updatePlusRenewalPreference,
} = require("../services/paymentService");

function createMemoryDb(seed = {}) {
  const store = {};
  for (const [colName, docs] of Object.entries(seed)) {
    store[colName] = new Map();
    for (const [id, data] of Object.entries(docs)) {
      store[colName].set(id, {...data});
    }
  }
  const ensureCol = (colName) => {
    if (!store[colName]) store[colName] = new Map();
    return store[colName];
  };
  const makeRef = (colName, docId) => ({
    id: docId,
    _colName: colName,
    get: async () => {
      const data = ensureCol(colName).get(docId);
      return {
        exists: data !== undefined,
        id: docId,
        data: () => (data ? {...data} : undefined),
      };
    },
    set: async (payload, opts = {}) => {
      const col = ensureCol(colName);
      const prev = opts.merge && col.has(docId) ? col.get(docId) : {};
      col.set(docId, {...prev, ...payload});
    },
  });
  let autoId = 0;
  return {
    store,
    collection: (colName) => ({
      doc: (id) => makeRef(colName, id || `auto_${++autoId}`),
      where: (field, op, value) => ({
        get: async () => {
          const docs = [];
          for (const [id, data] of ensureCol(colName).entries()) {
            if (op === "==" && data[field] === value) {
              docs.push({id, exists: true, data: () => ({...data})});
            }
          }
          return {empty: docs.length === 0, docs};
        },
      }),
    }),
    batch: () => {
      const ops = [];
      return {
        set: (ref, payload, opts) => ops.push({ref, payload, opts}),
        commit: async () => {
          for (const op of ops) {
            await op.ref.set(op.payload, op.opts);
          }
        },
      };
    },
  };
}

test("createPaymentOrder blocks purchases when enablePaidSubscriptions is false", async () => {
  const db = createMemoryDb({
    app_config: {pilot: {enablePaidSubscriptions: false}},
  });
  await assert.rejects(
      () => createPaymentOrder(db, {uid: "u1", itemId: ITEM_PLUS_MONTHLY}),
      /currently turned off/,
  );
});

test("createPaymentOrder computes server price from app_config/pilot", async () => {
  const db = createMemoryDb({
    app_config: {
      pilot: {
        enablePaidSubscriptions: true,
        plusMonthlyPriceInr: 599,
        restTogetherPriceInr: 4999,
      },
    },
  });
  const plusOrder = await createPaymentOrder(db, {
    uid: "u1",
    itemId: ITEM_PLUS_MONTHLY,
    gateway: "razorpay",
    idempotencyKey: "k1",
  });
  assert.equal(plusOrder.amount, 599);
  assert.equal(plusOrder.amountMinorUnits, 59900);
  assert.equal(plusOrder.currency, "INR");

  const restOrder = await createPaymentOrder(db, {
    uid: "u1",
    itemId: ITEM_REST_TOGETHER,
    gateway: "stripe",
    idempotencyKey: "k2",
  });
  assert.equal(restOrder.amount, 4999);
});

test("verifyPaymentAndActivate verifies Razorpay HMAC, grants Plus, cancels renewal, and restores", async () => {
  const prevReq = process.env.REQUIRE_VERIFIED_PAYMENT;
  const prevSecret = process.env.RAZORPAY_KEY_SECRET;
  process.env.REQUIRE_VERIFIED_PAYMENT = "true";
  process.env.RAZORPAY_KEY_SECRET = "test_rzp_secret_123";

  try {
    const db = createMemoryDb({
      app_config: {pilot: {enablePaidSubscriptions: true, plusMonthlyPriceInr: 499}},
    });
    const order = await createPaymentOrder(db, {
      uid: "parent_1",
      itemId: ITEM_PLUS_MONTHLY,
      gateway: "razorpay",
      idempotencyKey: "plus_1",
    });

    const sig = crypto
        .createHmac("sha256", "test_rzp_secret_123")
        .update(`${order.orderId}|pay_rzp_001`)
        .digest("hex");

    const activated = await verifyPaymentAndActivate(db, {
      uid: "parent_1",
      itemId: ITEM_PLUS_MONTHLY,
      orderId: order.orderId,
      gateway: "razorpay",
      gatewayOrderId: order.orderId,
      gatewayPaymentId: "pay_rzp_001",
      gatewaySignature: sig,
    });
    assert.equal(activated.verified, true);
    assert.equal(activated.receiptId, "pay_rzp_001");

    const ent = db.store.program_entitlements.get("parent_1_lovingbrain_plus");
    assert.equal(ent.full_access, true);
    assert.equal(ent.receipt_id, "pay_rzp_001");

    await updatePlusRenewalPreference(db, {
      uid: "parent_1",
      willCancelAtPeriodEnd: true,
    });

    const restored = await restoreMembershipEntitlements(db, {uid: "parent_1"});
    assert.equal(restored.tier, "lovingBrainPlus");
    assert.equal(restored.willCancelAtPeriodEnd, true);
    assert.equal(restored.lastReceiptId, "pay_rzp_001");
    assert.equal(restored.plusPaidAmountInr, 499);
  } finally {
    process.env.REQUIRE_VERIFIED_PAYMENT = prevReq;
    process.env.RAZORPAY_KEY_SECRET = prevSecret;
  }
});

test("verifyPaymentAndActivate rejects unverified stub proofs when REQUIRE_VERIFIED_PAYMENT is true", async () => {
  const prevReq = process.env.REQUIRE_VERIFIED_PAYMENT;
  process.env.REQUIRE_VERIFIED_PAYMENT = "true";
  try {
    const db = createMemoryDb({
      app_config: {pilot: {enablePaidSubscriptions: true}},
    });
    await assert.rejects(
        () => verifyPaymentAndActivate(db, {
          uid: "parent_2",
          itemId: ITEM_REST_TOGETHER,
          gateway: "stub",
          receiptId: "fake_123",
        }),
        /not been verified/,
    );
  } finally {
    process.env.REQUIRE_VERIFIED_PAYMENT = prevReq;
  }
});

test("processPaymentWebhook verifies signature header and activates Rest Together & expert booking", async () => {
  const prevReq = process.env.REQUIRE_VERIFIED_PAYMENT;
  const prevWebhookSecret = process.env.PAYMENT_WEBHOOK_SECRET;
  process.env.REQUIRE_VERIFIED_PAYMENT = "true";
  process.env.PAYMENT_WEBHOOK_SECRET = "whsec_test_999";

  try {
    const db = createMemoryDb({
      expert_bookings: {
        bk_1: {
          booking_id: "bk_1",
          family_id: "u9",
          specialist_id: "g1",
          specialist_name: "Ananya",
          amount: 1499,
          currency: "INR",
          status: "requested",
          payment_status: "external_checkout",
        },
      },
    });

    const bad = await processPaymentWebhook(db, {
      gateway: "stripe",
      headers: {"x-payment-webhook-secret": "wrong"},
      payload: {uid: "u9", itemId: ITEM_REST_TOGETHER, receiptId: "rcpt_1"},
    });
    assert.equal(bad.ok, false);
    assert.equal(bad.status, 401);

    const okBooking = await processPaymentWebhook(db, {
      gateway: "stripe",
      headers: {"x-payment-webhook-secret": "whsec_test_999"},
      payload: {
        event: "payment_intent.succeeded",
        uid: "u9",
        itemId: ITEM_EXPERT_BOOKING,
        bookingId: "bk_1",
        receiptId: "pi_001",
      },
    });
    assert.equal(okBooking.ok, true);
    const updatedBooking = db.store.expert_bookings.get("bk_1");
    assert.equal(updatedBooking.payment_status, "paid");
    assert.equal(updatedBooking.status, "confirmed");
    assert.equal(updatedBooking.payment_reference, "pi_001");
  } finally {
    process.env.REQUIRE_VERIFIED_PAYMENT = prevReq;
    process.env.PAYMENT_WEBHOOK_SECRET = prevWebhookSecret;
  }
});

test("createExpertBooking marks booking confirmed when verified paymentRef exists", async () => {
  const prevReq = process.env.REQUIRE_VERIFIED_PAYMENT;
  process.env.REQUIRE_VERIFIED_PAYMENT = "true";
  try {
    const db = createMemoryDb({
      guides: {
        guide_1: {
          name: "Dr. Meera",
          priceAmount: 1200,
          is_active: true,
        },
      },
      payment_receipts: {
        rcpt_verified_1: {
          family_id: "u_book_1",
          status: "paid",
          verified: true,
        },
      },
    });
    const out = await createExpertBooking(db, {
      uid: "u_book_1",
      specialistId: "guide_1",
      specialistName: "Dr. Meera",
      category: "Lactation",
      slotLabel: "Tue 11 AM",
      paymentStatus: "external_checkout",
      paymentRef: "rcpt_verified_1",
    });
    assert.equal(out.booking.status, "confirmed");
    assert.equal(out.booking.payment_status, "paid");
    assert.equal(out.booking.amount, 1200);
  } finally {
    process.env.REQUIRE_VERIFIED_PAYMENT = prevReq;
  }
});

test("processPaymentWebhook refund revokes Plus entitlement and restore reflects revocation", async () => {
  const prevReq = process.env.REQUIRE_VERIFIED_PAYMENT;
  const prevWebhookSecret = process.env.PAYMENT_WEBHOOK_SECRET;
  process.env.REQUIRE_VERIFIED_PAYMENT = "false";
  process.env.PAYMENT_WEBHOOK_SECRET = "whsec_refund_test";
  try {
    const db = createMemoryDb({
      app_config: {pilot: {enablePaidSubscriptions: true}},
    });
    await verifyPaymentAndActivate(db, {
      uid: "u_ref_1",
      itemId: ITEM_PLUS_MONTHLY,
      gateway: "stub",
      receiptId: "rcpt_ref_1",
    });
    const before = await restoreMembershipEntitlements(db, {uid: "u_ref_1"});
    assert.equal(before.tier, "lovingBrainPlus");

    const refundOut = await processPaymentWebhook(db, {
      gateway: "razorpay",
      headers: {"x-payment-webhook-secret": "whsec_refund_test"},
      payload: {
        event: "refund.processed",
        uid: "u_ref_1",
        itemId: ITEM_PLUS_MONTHLY,
        receiptId: "rcpt_ref_1",
      },
    });
    assert.equal(refundOut.ok, true);
    assert.equal(refundOut.action, "refund_revoked");

    const after = await restoreMembershipEntitlements(db, {uid: "u_ref_1"});
    assert.equal(after.tier, "free");
    assert.equal(after.plusRevoked, true);
  } finally {
    process.env.REQUIRE_VERIFIED_PAYMENT = prevReq;
    process.env.PAYMENT_WEBHOOK_SECRET = prevWebhookSecret;
  }
});
