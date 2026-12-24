const test = require("node:test");
const assert = require("node:assert/strict");
const familyAccess = require("../services/familyAccessHelpers");
const {
  sanitizeTelemetryPayload,
  DEFAULT_PILOT_CONFIG,
} = require("../services/pilotConfigService");
const {buildSpeechRequestPayload} = require("../controllers/brainyController");
const {evaluateDelivery} = require("../services/notificationDelivery");
const {
  updateCareVisitAndDoses,
  activatePersonalCarePass,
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
  assert.equal(DEFAULT_PILOT_CONFIG.doctorIntroDurationLabel, "1:00");
  assert.equal(DEFAULT_PILOT_CONFIG.doctorIntroVideoUrl, "");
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
