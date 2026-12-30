const test = require("node:test");
const assert = require("node:assert/strict");
const familyAccess = require("../services/familyAccessHelpers");
const familyAccessService = require("../services/familyAccess");
const {
  sanitizeTelemetryPayload,
  DEFAULT_PILOT_CONFIG,
} = require("../services/pilotConfigService");
const {buildSpeechRequestPayload} = require("../controllers/brainyController");
const {evaluateDelivery} = require("../services/notificationDelivery");
const {
  updateCareVisitAndDoses,
  activatePersonalCarePass,
  createExpertBooking,
} = require("../services/carePartnerService");

test("familyAccessHelpers normalizes phones and merges 9 pre-invite permissions", () => {
  assert.equal(familyAccess.normalizePhone("+91 98765-43210"), "+919876543210");
  assert.equal(familyAccess.isEmailRecipient("+919876543210"), false);
  assert.equal(familyAccess.isEmailRecipient("parent@example.com"), true);
  assert.ok(familyAccess.maskRecipient("+919876543210").endsWith("210"));

  const merged = familyAccess.resolvePermissionsForInvite("Grandparent", {
    can_view_behaviour: true,
    can_view_vaccination: true,
    can_view_child_essentials: true,
    can_view_mentor_summaries: true,
  });
  assert.equal(merged.can_view_behaviour, true);
  assert.equal(merged.can_view_vaccination, true);
  assert.equal(merged.can_view_child_essentials, true);
  assert.equal(merged.can_view_mentor_summaries, true);
  assert.equal(merged.can_view_health_notes, false);
  assert.equal(merged.can_view_feeding, false);
});

test("validateAcceptInvite matches phone recipient even when user email is blank", () => {
  const inviteData = {
    status: "REQUESTED",
    from_uid: "owner_1",
    to_parent: "+919876543210",
    child_ids: ["child_1"],
  };
  const err = familyAccess.validateAcceptInvite(inviteData, {
    uid: "cg_phone_1",
    userEmail: "",
    userPhone: "+91 98765 43210",
  });
  assert.equal(err, null);

  const wrongPhoneErr = familyAccess.validateAcceptInvite(inviteData, {
    uid: "cg_phone_2",
    userEmail: "",
    userPhone: "+91 99999 00000",
  });
  assert.equal(wrongPhoneErr, "wrong-account");
});

test("sanitizeTelemetryPayload scrubs nested PII while preserving safe keys", () => {
  const cleaned = sanitizeTelemetryPayload({
    template_id: "t_welcome",
    attempt_count: 2,
    parent_name: "Meera",
    summary: "Confidential doctor note",
    body: "Detailed email body",
    advice: "Take medicine",
    answer: "Private expert answer",
    contact_str: "Call +91 9876543210",
    email_str: "reach@example.com",
    inf_val: Infinity,
    nested: {
      advice: "hidden",
      phone: "9876543210",
      count: 3,
    },
    items: ["ok", "https://evil.example.com/secret"],
  });

  assert.deepEqual(cleaned, {
    template_id: "t_welcome",
    attempt_count: 2,
    nested: {count: 3},
    items: ["ok"],
  });
});

test("evaluateDelivery honours quietHoursEnabled: false during late hours", () => {
  const lateUtc = new Date("2026-06-15T22:30:00Z");
  const allowedWhenDisabled = evaluateDelivery({
    fcm_token: "tok_1",
    notification_preferences: {
      sleepReminders: true,
      quietHoursEnabled: false,
      quietHoursStart: "21:00",
      quietHoursEnd: "07:00",
    },
    location_data: {timezone: "UTC"},
  }, "routine", lateUtc);
  assert.equal(allowedWhenDisabled.allow, true);
  assert.equal(allowedWhenDisabled.reason, "ok");

  const blockedWhenEnabled = evaluateDelivery({
    fcm_token: "tok_1",
    notification_preferences: {
      sleepReminders: true,
      quietHoursEnabled: true,
      quietHoursStart: "21:00",
      quietHoursEnd: "07:00",
    },
    location_data: {timezone: "UTC"},
  }, "routine", lateUtc);
  assert.equal(blockedWhenEnabled.allow, false);
  assert.equal(blockedWhenEnabled.reason, "quiet_hours");
});

test("updateCareVisitAndDoses rejects unknown dose_id and preserves existing notes", async () => {
  const writes = [];
  const docStub = (colName, id) => ({
    id,
    get: async () => {
      if (colName === "children") {
        return {
          exists: true,
          data: () => ({
            primary_parent_uid: "parent_1",
            parent_reference_ids: ["parent_1"],
          }),
        };
      }
      if (colName === "child_care_events") {
        return {
          exists: true,
          data: () => ({
            family_id: "parent_1",
            items: [{dose_id: "bcg", display_name: "BCG"}],
            recommended_window_start: new Date("2026-10-01T00:00:00Z"),
          }),
        };
      }
      if (colName === "clinic_visits") {
        return {
          exists: true,
          data: () => ({
            notes: "Existing doctor advice",
          }),
        };
      }
      return {exists: false, data: () => ({})};
    },
    set: async (payload) => writes.push({colName, id, payload}),
  });

  const db = {
    collection: (colName) => ({
      doc: (id) => docStub(colName, id || "auto"),
      where: () => ({
        where: () => ({get: async () => ({docs: []})}),
        get: async () => ({docs: []}),
      }),
    }),
  };

  await assert.rejects(
      () => updateCareVisitAndDoses(db, {
        uid: "parent_1",
        childId: "child_1",
        stageId: "birth",
        doseUpdates: [{dose_id: "non_existent", status: "given"}],
      }),
      /Unknown dose_id/,
  );

  await updateCareVisitAndDoses(db, {
    uid: "parent_1",
    childId: "child_1",
    stageId: "birth",
    visitStatus: "attended",
    visitSource: "parent_reported",
  });

  const visitWrite = writes.find((w) => w.colName === "clinic_visits");
  assert.ok(visitWrite);
  assert.equal(visitWrite.payload.notes, "Existing doctor advice");
});

test("activatePersonalCarePass extends later existing expires_at instead of shrinking", async () => {
  const laterExpiry = new Date(Date.now() + 500 * 24 * 60 * 60 * 1000);
  const writes = [];
  const db = {
    collection: (colName) => ({
      doc: (id) => ({
        id,
        get: async () => {
          if (colName === "payment_receipts" && id === "pay_ref_123") {
            return {
              exists: true,
              data: () => ({
                family_id: "parent_1",
                status: "paid",
                verified: true,
              }),
            };
          }
          if (colName === "care_passes") {
            return {
              exists: true,
              data: () => ({
                expires_at: laterExpiry,
              }),
            };
          }
          return {exists: false, data: () => ({})};
        },
        set: async (payload) => writes.push({colName, id, payload}),
      }),
    }),
    batch: () => ({
      set: (ref, payload) => writes.push({colName: "program_entitlements", id: ref.id, payload}),
      commit: async () => {},
    }),
  };

  await assert.rejects(
      () => activatePersonalCarePass(db, {
        uid: "parent_1",
        paymentRef: "unverified_fake_ref",
        durationDays: 180,
      }),
      /not been verified/,
  );

  const out = await activatePersonalCarePass(db, {
    uid: "parent_1",
    paymentRef: "pay_ref_123",
    durationDays: 180,
  });
  assert.ok(out.carePass.expires_at);
  assert.equal(new Date(out.carePass.expires_at).getTime() > laterExpiry.getTime(), true);
});

test("6-char partner invite code helpers normalize, validate, and generate clean codes", () => {
  assert.equal(familyAccess.normalizeInviteCode(" 947-dff "), "947DFF");
  assert.equal(familyAccess.isShortPartnerCode("947 dff"), true);
  assert.equal(familyAccess.isShortPartnerCode("inv_abc123456"), false);

  const generated = familyAccess.generatePartnerInviteCode();
  assert.equal(generated.length, 6);
  assert.equal(familyAccess.isShortPartnerCode(generated), true);

  const openShareInvite = {
    status: "REQUESTED",
    from_uid: "owner_1",
    invite_mode: "share_code",
    to_parent: "",
    child_ids: ["child_1"],
  };
  assert.equal(
      familyAccess.validateAcceptInvite(openShareInvite, {
        uid: "owner_1",
        userEmail: "owner@example.com",
        userPhone: "",
      }),
      "self-invite",
  );
  assert.equal(
      familyAccess.validateAcceptInvite(openShareInvite, {
        uid: "partner_2",
        userEmail: "partner2@example.com",
        userPhone: "",
      }),
      null,
  );
});

test("DEFAULT_PILOT_CONFIG exposes subscription preview UI and Doctor intro config without locking features", () => {
  assert.equal(DEFAULT_PILOT_CONFIG.showSubscriptionUi, true);
  assert.equal(DEFAULT_PILOT_CONFIG.enablePaidSubscriptions, false);
  assert.equal(DEFAULT_PILOT_CONFIG.enableRestTogetherRecommendations, true);
  assert.equal(DEFAULT_PILOT_CONFIG.doctorIntroEnabled, true);
  assert.equal(DEFAULT_PILOT_CONFIG.doctorIntroTitle, "A welcome from our doctor");
  assert.equal(DEFAULT_PILOT_CONFIG.doctorIntroDurationLabel, "0:10");
  assert.ok(
      DEFAULT_PILOT_CONFIG.doctorIntroVideoUrl.includes(
          "lovingbrain_doctor_welcome.mp4",
      ),
  );
});

test("buildSpeechRequestPayload validates text, normalizes whitespace, and defaults safe voice", () => {
  const valid = buildSpeechRequestPayload({
    text: "  Why  does bedtime   feel harder? \n Offer calm steps. ",
    voice: "SHIMMER",
  });
  assert.equal(valid.text, "Why does bedtime feel harder? Offer calm steps.");
  assert.equal(valid.voice, "shimmer");

  const fallbackVoice = buildSpeechRequestPayload({
    text: "Hello parent",
    voice: "invalid_voice",
  });
  assert.equal(fallbackVoice.voice, "nova");

  assert.throws(
      () => buildSpeechRequestPayload({text: "   "}),
      /Speech text is required/,
  );
});

test("6-char partner code end-to-end flow avoids invite_code composite index and links co-parent", async () => {
  const store = {
    "users": {
      owner_1: {uid: "owner_1", email: "owner@example.com", parent_name: "Aswin"},
      partner_2: {uid: "partner_2", email: "partner@example.com", parent_name: "Meera"},
    },
    "children": {
      child_1: {
        child_name: "Mia",
        primary_parent_uid: "owner_1",
        parent_reference_ids: ["owner_1"],
      },
    },
    "co-parent-invitation": {},
  };

  let nextId = 1;
  const makeDocRef = (colName, docId) => ({
    id: docId,
    path: `${colName}/${docId}`,
    async get() {
      const doc = (store[colName] || {})[docId];
      return {
        id: docId,
        exists: Boolean(doc),
        ref: this,
        data: () => doc ? {...doc} : undefined,
      };
    },
    async update(updates) {
      const target = store[colName][docId] || {};
      for (const [k, v] of Object.entries(updates)) {
        if (v && v.__arrayUnion) {
          const cur = Array.isArray(target[k]) ? target[k] : [];
          target[k] = [...new Set([...cur, ...v.__arrayUnion])];
        } else {
          target[k] = v;
        }
      }
      store[colName][docId] = target;
    },
    async set(data) {
      const target = store[colName][docId] || {};
      for (const [k, v] of Object.entries(data)) {
        if (v && v.__arrayUnion) {
          const cur = Array.isArray(target[k]) ? target[k] : [];
          target[k] = [...new Set([...cur, ...v.__arrayUnion])];
        } else {
          target[k] = v;
        }
      }
      store[colName][docId] = target;
    },
    collection(subName) {
      const key = `${colName}/${docId}/${subName}`;
      store[key] = store[key] || {};
      return {
        doc: (subId) => makeDocRef(key, subId),
      };
    },
  });

  // Intercept FieldValue.arrayUnion cleanly for test execution without Firebase Admin SDK init.
  const admin = require("firebase-admin");
  const origArrayUnion = admin.firestore.FieldValue.arrayUnion;
  admin.firestore.FieldValue.arrayUnion = (...els) => ({__arrayUnion: els});

  try {
    const buildQuery = (colName, filters = []) => ({
      where(field, op, val) {
        return buildQuery(colName, [...filters, {field, op, val}]);
      },
      limit() {
        return this;
      },
      async get() {
        const fields = filters.map((f) => f.field);
        if (fields.includes("invite_code") && fields.includes("status")) {
          throw new Error("FAILED_PRECONDITION: composite index invite_code+status should not be required");
        }
        const entries = Object.entries(store[colName] || {}).filter(([, data]) =>
          filters.every(({field, op, val}) => {
            if (op === "array-contains") {
              return Array.isArray(data[field]) && data[field].includes(val);
            }
            return data[field] === val;
          }),
        );
        return {
          empty: entries.length === 0,
          docs: entries.map(([id, data]) => ({
            id,
            exists: true,
            ref: makeDocRef(colName, id),
            data: () => ({...data}),
          })),
        };
      },
    });

    const mockDb = {
      collection(colName) {
        return {
          doc: (id) => makeDocRef(colName, id),
          add: async (data) => {
            const id = `inv_${nextId++}`;
            store[colName][id] = {...data};
            return makeDocRef(colName, id);
          },
          where: (field, op, val) => buildQuery(colName, [{field, op, val}]),
        };
      },
      batch() {
        const ops = [];
        return {
          update: (ref, data) => ops.push(() => ref.update(data)),
          set: (ref, data) => ops.push(() => ref.set(data)),
          delete: () => {},
          commit: async () => {
            for (const fn of ops) await fn();
          },
        };
      },
    };

    const created = await familyAccessService.createOrReusePartnerInviteCode(mockDb, {
      fromUid: "owner_1",
      role: "Grandparent",
      childIds: ["child_1"],
      fromParentName: "Aswin",
      permissions: {
        can_view_sleep: true,
        can_view_feeding: false,
        can_view_behaviour: false,
        can_view_health_notes: true,
        can_view_plans: true,
      },
    });
    assert.equal(created.inviteCode.length, 6);
    assert.equal(created.reused, false);
    assert.equal(created.role, "Grandparent");

    const declined = await familyAccessService.rejectInvitation(mockDb, {
      invitationId: created.inviteCode,
      uid: "stranger_9",
      userEmail: "stranger@example.com",
      userPhone: "",
    });
    assert.equal(declined.status, "DECLINED");

    const reused = await familyAccessService.createOrReusePartnerInviteCode(mockDb, {
      fromUid: "owner_1",
      role: "Grandparent",
      childIds: ["child_1"],
      fromParentName: "Aswin",
      permissions: {
        can_view_sleep: true,
        can_view_feeding: false,
        can_view_behaviour: false,
        can_view_health_notes: true,
        can_view_plans: true,
      },
    });
    assert.equal(reused.inviteCode, created.inviteCode);
    assert.equal(reused.reused, true);

    const unauthPreview = await familyAccessService.getInvitationPreview(
        mockDb,
        created.inviteCode.toLowerCase(),
        null,
    );
    assert.equal(unauthPreview.inviteCode, created.inviteCode);
    assert.deepEqual(unauthPreview.childNames, []);
    assert.equal(unauthPreview.fromParentName, "A parent");

    const preview = await familyAccessService.getInvitationPreview(
        mockDb,
        created.inviteCode.toLowerCase(),
        "partner_2",
    );
    assert.equal(preview.inviteCode, created.inviteCode);
    assert.deepEqual(preview.childNames, ["Mia"]);
    assert.equal(preview.role, "Grandparent");

    const accepted = await familyAccessService.acceptInvitation(mockDb, {
      invitationId: created.inviteCode,
      uid: "partner_2",
      userEmail: "partner@example.com",
      userPhone: "",
    });
    assert.equal(accepted.status, "ACCEPTED");
    assert.ok(store.children.child_1.parent_reference_ids.includes("partner_2"));
    assert.equal(store.users.partner_2.default_child.id, "child_1");
    assert.equal(
        store["children/child_1/caregiver_permissions"]?.partner_2?.role,
        "Grandparent",
    );
    assert.equal(
        store["children/child_1/caregiver_permissions"]?.partner_2?.can_view_feeding,
        false,
    );
    assert.equal(
        store["children/child_1/caregiver_permissions"]?.partner_2?.can_view_health_notes,
        true,
    );

    // LB-051: transferActiveLogger succeeds for linked co-parents and rejects strangers.
    const transferred = await familyAccessService.transferActiveLogger(mockDb, {
      callerUid: "owner_1",
      partnerUid: "partner_2",
    });
    assert.equal(transferred.activeLoggerUid, "partner_2");
    assert.equal(store.users.owner_1.is_active_logger, false);
    assert.equal(store.users.partner_2.is_active_logger, true);

    store.users.stranger_9 = {uid: "stranger_9", linked_user_ids: []};
    await assert.rejects(
        () => familyAccessService.transferActiveLogger(mockDb, {
          callerUid: "owner_1",
          partnerUid: "stranger_9",
        }),
        /not linked/i,
    );
  } finally {
    admin.firestore.FieldValue.arrayUnion = origArrayUnion;
  }
});

test("evaluateDelivery decouples carePartnerReminders from checkInReminders",
    () => {
      const noon = new Date("2026-06-15T12:00:00Z");
      const allowed = evaluateDelivery({
        notification_preferences: {
          carePartnerReminders: true,
          checkInReminders: false,
        },
        location_data: {timezone: "UTC"},
      }, "vaccination_due", noon);
      assert.equal(allowed.allow, true);
      assert.equal(allowed.reason, "ok");
    });

test("createExpertBooking blocks unavailable guides and conflicting slots",
    async () => {
      const store = {
        guides: {
          g_busy: {
            name: "Dr. Busy",
            is_active: true,
            is_available: false,
          },
          g_ok: {
            name: "Dr. Open",
            is_active: true,
            is_available: true,
            priceAmount: 1200,
          },
        },
        expert_bookings: {
          bk_1: {
            booking_id: "bk_1",
            specialist_id: "g_ok",
            slot_label: "Tomorrow · 10:30 AM",
            status: "requested",
          },
          bk_cancelled: {
            booking_id: "bk_cancelled",
            specialist_id: "g_ok",
            slot_label: "Tomorrow · 4:30 PM",
            status: "cancelled",
          },
        },
      };
      const db = {
        collection: (col) => ({
          doc: (id) => {
            const count = Object.keys(store[col] || {}).length + 1;
            const resolvedId = id || `auto_${count}`;
            return {
              id: resolvedId,
              get: async () => {
                const d = (store[col] || {})[resolvedId];
                return {exists: Boolean(d), data: () => d};
              },
              set: async (payload) => {
                store[col] = store[col] || {};
                store[col][resolvedId] = {...payload};
              },
            };
          },
          where: (field, op, val) => ({
            get: async () => {
              const entries = Object.entries(store[col] || {}).filter(([, d]) =>
                op === "==" ? d[field] === val : true,
              );
              return {
                docs: entries.map(([id, d]) => ({id, data: () => d})),
              };
            },
          }),
        }),
      };

      await assert.rejects(
          () => createExpertBooking(db, {
            uid: "u1",
            specialistId: "g_busy",
            category: "sleep",
          }),
          /unavailable/i,
      );

      await assert.rejects(
          () => createExpertBooking(db, {
            uid: "u1",
            specialistId: "g_ok",
            category: "sleep",
            slotLabel: "Tomorrow · 10:30 AM",
          }),
          /already been booked/i,
      );

      const freed = await createExpertBooking(db, {
        uid: "u1",
        specialistId: "g_ok",
        category: "sleep",
        slotLabel: "Tomorrow · 4:30 PM",
      });
      assert.equal(freed.ok, true);
      assert.equal(freed.booking.amount, 1200);
    });
