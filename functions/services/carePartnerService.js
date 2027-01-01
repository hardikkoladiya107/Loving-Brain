/**
 * Admin-SDK operations for Clinic Care Partner ARR Layer:
 * partner code activation, Care Pass entitlements, clinic unlinking,
 * configurable vaccination schedule sync, Pre-OPD/visits, expert bookings,
 * and deduplicated reminder notifications.
 */
const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");
const {HttpsError} = require("firebase-functions/v2/https");
const {sendNotification} = require("../notification");
const {
  evaluateDelivery,
  claimDailySlot,
  releaseDailySlot,
} = require("./notificationDelivery");
const {resolveUserLocale, getPushCopy} = require("../utils/localization");
const {
  DAY_MS,
  DEFAULT_COMMISSION_RATE,
  DEFAULT_SCHEDULE_VERSION,
  DEFAULT_SCHEDULE_SOURCE_REFERENCE,
  VALID_VISIT_STATUSES,
  VALID_DOSE_STATUSES,
  LEGACY_STAGE_ID_MAP,
  DEFAULT_SPONSORED_PROGRAMS,
  DEFAULT_VACCINATION_MILESTONES,
  normalizePartnerCode,
  toDateOrNull,
  validatePartnerCodeRecord,
  filterApplicableItems,
  computeStageAndDoseState,
  computeChildCareEvents,
  calculateExpertCommission,
} = require("./carePartnerHelpers");

const {resolvePrimaryParentUid} = require("./familyAccessHelpers");
const CLINIC_PARTNERS_COL = "clinic_partners";
const PARTNER_CODES_COL = "partner_codes";
const OPTIONAL_VACCINES_COL = "optional_child_vaccines";
const GUIDES_COL = "guides";
const PAYMENT_RECEIPTS_COL = "payment_receipts";
const ALLOWED_PERSONAL_PASS_DAYS = new Set([180, 365]);
const VALID_PAYMENT_STATUSES = new Set([
  "pending",
  "external_checkout",
  "paid",
]);
const CARE_PASSES_COL = "care_passes";
const CLINIC_VISITS_COL = "clinic_visits";
const PROGRAM_ENTITLEMENTS_COL = "program_entitlements";
const EXPERT_BOOKINGS_COL = "expert_bookings";
const POST_SESSION_PLANS_COL = "post_session_plans";
const NOTIFICATION_EVENTS_COL = "notification_events";
const VACCINATION_SCHEDULES_COL = "vaccination_schedules";
const CHILD_CARE_EVENTS_COL = "child_care_events";
const USERS_COL = "users";
const CHILDREN_COL = "children";

/**
 * Ensures caller is a linked parent on childId.
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} uid
 * @param {string} childId
 * @return {Promise<object>}
 */
async function assertLinkedChild(db, uid, childId) {
  if (!childId) {
    throw new HttpsError("invalid-argument", "Child ID is required.");
  }
  const snap = await db.collection(CHILDREN_COL).doc(childId).get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Child profile not found.");
  }
  const data = snap.data() || {};
  const parents = Array.isArray(data.parent_reference_ids) ?
    data.parent_reference_ids :
    [];
  if (!parents.includes(uid)) {
    throw new HttpsError(
        "permission-denied",
        "You do not have access to this child profile.",
    );
  }
  return data;
}

/**
 * Validates and previews a clinic partner code without redeeming it or
 * requiring user mutation, so Welcome and Connect Clinic screens can confirm
 * clinic name, location, and validity before activation.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function previewPartnerCode(db, {code, requesterUid = null}) {
  const normalizedCode = normalizePartnerCode(code);
  if (!normalizedCode) {
    return {
      ok: false,
      reason: "invalid-code",
      message: "Please enter a valid clinic partner code.",
    };
  }

  const now = new Date();
  const codeSnap = await db
      .collection(PARTNER_CODES_COL)
      .doc(normalizedCode)
      .get();
  const codeDoc = codeSnap.exists ? codeSnap.data() || {} : null;

  let clinicDoc = null;
  if (codeDoc && codeDoc.clinic_partner_id) {
    const clinicSnap = await db
        .collection(CLINIC_PARTNERS_COL)
        .doc(String(codeDoc.clinic_partner_id))
        .get();
    clinicDoc = clinicSnap.exists ? clinicSnap.data() || {} : null;
  }

  const validation = validatePartnerCodeRecord({codeDoc, clinicDoc, now});
  if (!validation.ok) {
    return validation;
  }

  const clinicPartnerId = String(codeDoc.clinic_partner_id);
  const durationDays = Number(codeDoc.sponsored_duration_days || 180);
  const previewExpiresAt = new Date(now.getTime() + durationDays * DAY_MS);

  const clinicPartner = {
    clinic_partner_id: clinicPartnerId,
    name: String(clinicDoc.name || "Partner Clinic"),
    location: String(clinicDoc.location || ""),
    badge_url: String(clinicDoc.badge_url || ""),
    photo_url: String(clinicDoc.photo_url || ""),
  };
  if (requesterUid) {
    clinicPartner.doctor_name = String(clinicDoc.doctor_name || "");
  }

  return {
    ok: true,
    code: normalizedCode,
    sponsoredDurationDays: durationDays,
    previewExpiresAt: previewExpiresAt.toISOString(),
    clinicPartner,
  };
}

/**
 * Validates and redeems a clinic partner code inside a Firestore transaction.
 * Preserves all existing child logs, Brainy history, and Journey progress.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function validateAndRedeemPartnerCode(db, {uid, code, childId}) {
  const normalizedCode = normalizePartnerCode(code);
  if (!normalizedCode) {
    return {
      ok: false,
      reason: "invalid-code",
      message: "Please enter a valid clinic partner code.",
    };
  }

  const now = new Date();
  const codeRef = db.collection(PARTNER_CODES_COL).doc(normalizedCode);
  const passRef = db.collection(CARE_PASSES_COL).doc(uid);
  const userRef = db.collection(USERS_COL).doc(uid);

  const txResult = await db.runTransaction(async (tx) => {
    const [codeSnap, existingPassSnap] = await Promise.all([
      tx.get(codeRef),
      tx.get(passRef),
    ]);
    const codeDoc = codeSnap.exists ? codeSnap.data() || {} : null;

    let clinicDoc = null;
    let clinicRef = null;
    if (codeDoc && codeDoc.clinic_partner_id) {
      clinicRef = db
          .collection(CLINIC_PARTNERS_COL)
          .doc(String(codeDoc.clinic_partner_id));
      const clinicSnap = await tx.get(clinicRef);
      clinicDoc = clinicSnap.exists ? clinicSnap.data() || {} : null;
    }

    const validation = validatePartnerCodeRecord({codeDoc, clinicDoc, now});
    if (!validation.ok) {
      return validation;
    }

    const existingPass =
      existingPassSnap.exists ? existingPassSnap.data() || {} : null;
    const existingExpiry = existingPass ?
      toDateOrNull(existingPass.expires_at) :
      null;
    const clinicPartnerId = String(codeDoc.clinic_partner_id);
    const inRenewalWindow = Boolean(
        existingExpiry &&
        existingExpiry.getTime() <= now.getTime() + 15 * DAY_MS,
    );
    const alreadyRedeemedSameCode = Boolean(
        existingPass &&
        existingPass.partner_code === normalizedCode &&
        existingPass.status === "active" &&
        !inRenewalWindow,
    );

    const durationDays = Number(codeDoc.sponsored_duration_days || 180);
    const expiresAt = alreadyRedeemedSameCode && existingExpiry ?
      existingExpiry :
      new Date(
          (existingPass &&
          existingPass.clinic_partner_id === clinicPartnerId &&
          existingExpiry &&
          existingExpiry.getTime() > now.getTime() ?
            existingExpiry.getTime() :
            now.getTime()) +
            durationDays * DAY_MS,
      );
    const clinicName = String(clinicDoc.name || "Partner Clinic");
    const programIds =
      Array.isArray(codeDoc.program_ids) && codeDoc.program_ids.length > 0 ?
        codeDoc.program_ids.map(String) :
        DEFAULT_SPONSORED_PROGRAMS;

    const passPayload = {
      family_id: uid,
      clinic_partner_id: clinicPartnerId,
      partner_code: normalizedCode,
      pass_type: "clinic_sponsored",
      payer_type: "clinic_sponsor",
      clinic_sponsor_name: clinicName,
      sponsored_duration_days: durationDays,
      start_at: admin.firestore.Timestamp.fromDate(now),
      expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
      status: "active",
      unlinked_at: null,
      updated_at: admin.firestore.Timestamp.fromDate(now),
    };

    tx.set(passRef, passPayload, {merge: true});
    tx.set(
        userRef,
        {
          clinic_partner_id: clinicPartnerId,
          care_pass_status: "active",
          care_pass_type: "clinic_sponsored",
          care_pass_expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
          updated_date: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );

    for (const programId of programIds) {
      const entRef = db
          .collection(PROGRAM_ENTITLEMENTS_COL)
          .doc(`${uid}_${programId}`);
      tx.set(
          entRef,
          {
            family_id: uid,
            source: "clinic_pass",
            program_id: programId,
            clinic_partner_id: clinicPartnerId,
            unlocked_until: admin.firestore.Timestamp.fromDate(expiresAt),
            full_access: true,
            updated_at: admin.firestore.Timestamp.fromDate(now),
          },
          {merge: true},
      );
    }

    if (!alreadyRedeemedSameCode) {
      tx.update(codeRef, {
        redemptions_count: admin.firestore.FieldValue.increment(1),
        last_redeemed_at: admin.firestore.Timestamp.fromDate(now),
      });
    }

    return {
      ok: true,
      clinicPartner: {
        clinic_partner_id: clinicPartnerId,
        ...clinicDoc,
      },
      carePass: {
        ...passPayload,
        start_at: now.toISOString(),
        expires_at: expiresAt.toISOString(),
      },
      programIds,
    };
  });

  if (!txResult.ok) {
    return txResult;
  }

  // Attach clinic partner to existing care events for this family/child.
  try {
    const clinic = txResult.clinicPartner;
    const bookingUrl =
      clinic.booking_url ||
      clinic.whatsapp_url ||
      (clinic.phone ? `tel:${clinic.phone}` : null);
    const eventsSnap = await db
        .collection(CHILD_CARE_EVENTS_COL)
        .where("family_id", "==", uid)
        .get();
    if (!eventsSnap.empty) {
      const batch = db.batch();
      for (const doc of eventsSnap.docs) {
        batch.set(
            doc.ref,
            {
              partner_clinic_id: clinic.clinic_partner_id,
              booking_url: bookingUrl,
              updated_at: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
      }
      await batch.commit();
    }
    if (childId) {
      await syncChildCareEvents(db, {uid, childId});
    }
  } catch (error) {
    logger.warn("Non-fatal care event sync after code activation", {
      uid,
      error: String(error),
    });
  }

  return txResult;
}

/**
 * Activates or renews a Personal Care Pass while preserving any linked
 * clinic_partner_id so the medical relationship remains visible.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function activatePersonalCarePass(
    db,
    {uid, paymentRef = "", durationDays = 180},
) {
  const cleanRef = String(paymentRef || "").trim();
  const parsedDays = Number(durationDays);
  const safeDurationDays = ALLOWED_PERSONAL_PASS_DAYS.has(parsedDays) ?
    parsedDays :
    180;
  if (!cleanRef) {
    throw new HttpsError(
        "invalid-argument",
        "A payment reference is required.",
    );
  }

  let paymentVerified = false;
  const receiptRef = db.collection(PAYMENT_RECEIPTS_COL).doc(cleanRef);
  const receiptSnap = await receiptRef.get();
  if (receiptSnap.exists) {
    const rData = receiptSnap.data() || {};
    if (rData.family_id && rData.family_id !== uid) {
      throw new HttpsError(
          "permission-denied",
          "Payment reference belongs to another account.",
      );
    }
    if (rData.status === "paid" || rData.verified === true) {
      paymentVerified = true;
    }
  }
  if (process.env.REQUIRE_VERIFIED_PAYMENT !== "false" && !paymentVerified) {
    throw new HttpsError(
        "failed-precondition",
        "Payment has not been verified by the server.",
    );
  }

  const now = new Date();
  const passRef = db.collection(CARE_PASSES_COL).doc(uid);
  const userRef = db.collection(USERS_COL).doc(uid);
  const existingSnap = await passRef.get();
  const existing = existingSnap.exists ? existingSnap.data() || {} : {};
  const rawExistingExpiry = existing.expires_at || existing.care_pass_expires_at;
  const existingExpiresAt = rawExistingExpiry && typeof rawExistingExpiry.toDate === "function" ?
    rawExistingExpiry.toDate() :
    (rawExistingExpiry ? new Date(rawExistingExpiry) : null);
  const baseMs = (existingExpiresAt &&
      !Number.isNaN(existingExpiresAt.getTime()) &&
      existingExpiresAt > now) ?
    existingExpiresAt.getTime() :
    now.getTime();
  const expiresAt = new Date(baseMs + safeDurationDays * DAY_MS);
  const preservedClinicId = existing.clinic_partner_id || null;

  const passPayload = {
    family_id: uid,
    clinic_partner_id: preservedClinicId,
    pass_type: "personal_pass",
    payer_type: "parent_personal",
    payment_reference: cleanRef,
    payment_verified: paymentVerified,
    duration_days: safeDurationDays,
    start_at: admin.firestore.Timestamp.fromDate(now),
    expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
    status: "active",
    updated_at: admin.firestore.Timestamp.fromDate(now),
  };

  await passRef.set(passPayload, {merge: true});
  await userRef.set(
      {
        care_pass_status: "active",
        care_pass_type: "personal_pass",
        care_pass_expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
        updated_date: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );

  const batch = db.batch();
  for (const programId of DEFAULT_SPONSORED_PROGRAMS) {
    const entRef = db
        .collection(PROGRAM_ENTITLEMENTS_COL)
        .doc(`${uid}_${programId}`);
    batch.set(
        entRef,
        {
          family_id: uid,
          source: "personal_pass",
          program_id: programId,
          unlocked_until: admin.firestore.Timestamp.fromDate(expiresAt),
          full_access: true,
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
  }
  await batch.commit();

  return {
    ok: true,
    carePass: {
      ...passPayload,
      start_at: now.toISOString(),
      expires_at: expiresAt.toISOString(),
    },
  };
}

/**
 * Explicitly unlinks a clinic partner from a family account.
 * Preserves child logs, Brainy history, Journey, and Personal Care Pass.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function unlinkClinicPartner(db, {uid}) {
  const now = new Date();
  const passRef = db.collection(CARE_PASSES_COL).doc(uid);
  const userRef = db.collection(USERS_COL).doc(uid);
  const passSnap = await passRef.get();
  const passData = passSnap.exists ? passSnap.data() || {} : {};

  const isPersonalActive =
    passData.pass_type === "personal_pass" &&
    toDateOrNull(passData.expires_at) &&
    toDateOrNull(passData.expires_at).getTime() > now.getTime();

  await passRef.set(
      {
        family_id: uid,
        clinic_partner_id: null,
        partner_code: null,
        clinic_sponsor_name: null,
        status: isPersonalActive ? "active" : "unlinked",
        pass_type: isPersonalActive ? "personal_pass" : "direct_free",
        payer_type: isPersonalActive ? "parent_personal" : "none",
        unlinked_at: admin.firestore.Timestamp.fromDate(now),
        updated_at: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );

  await userRef.set(
      {
        clinic_partner_id: null,
        care_pass_status: isPersonalActive ? "active" : "unlinked",
        care_pass_type: isPersonalActive ? "personal_pass" : "direct_free",
        updated_date: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );

  if (!isPersonalActive) {
    const entSnap = await db
        .collection(PROGRAM_ENTITLEMENTS_COL)
        .where("family_id", "==", uid)
        .where("source", "==", "clinic_pass")
        .get();
    if (!entSnap.empty) {
      const batch = db.batch();
      for (const doc of entSnap.docs) {
        batch.set(
            doc.ref,
            {
              full_access: false,
              source: "free_preview",
              updated_at: admin.firestore.Timestamp.fromDate(now),
            },
            {merge: true},
        );
      }
      await batch.commit();
    }
  }

  const careEventsSnap = await db
      .collection(CHILD_CARE_EVENTS_COL)
      .where("family_id", "==", uid)
      .get();
  if (!careEventsSnap.empty) {
    const batch = db.batch();
    for (const doc of careEventsSnap.docs) {
      batch.set(
          doc.ref,
          {
            partner_clinic_id: null,
            booking_url: null,
            updated_at: admin.firestore.Timestamp.fromDate(now),
          },
          {merge: true},
      );
    }
    await batch.commit();
  }

  return {ok: true, preservedPersonalPass: Boolean(isPersonalActive)};
}

/**
 * Loads backend-configurable vaccination schedule for clinic or region.
 * Bootstraps `vaccination_schedules/DEFAULT` once if empty so clinical teams
 * can modify schedules in Firestore without releasing a new app version.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function resolveVaccinationSchedule(
    db,
    {scheduleRegion = "DEFAULT", clinicPartnerId = null},
) {
  const regionKey = String(scheduleRegion || "DEFAULT").toUpperCase();
  const col = db.collection(VACCINATION_SCHEDULES_COL);
  const defaultRef = col.doc("DEFAULT");

  const [clinicOverride, regionSnap, defaultSnap] = await Promise.all([
    clinicPartnerId ? col.doc(`clinic_${clinicPartnerId}`).get() : null,
    regionKey !== "DEFAULT" ? col.doc(regionKey).get() : null,
    defaultRef.get(),
  ]);

  if (clinicOverride && clinicOverride.exists) {
    const data = clinicOverride.data() || {};
    if (data.active !== false && Array.isArray(data.milestones)) {
      return {
        scheduleRegion: String(data.schedule_region || scheduleRegion),
        scheduleVersion: String(
            data.schedule_version || DEFAULT_SCHEDULE_VERSION,
        ),
        sourceReference: String(
            data.source_reference || DEFAULT_SCHEDULE_SOURCE_REFERENCE,
        ),
        jeEnabled: Boolean(data.je_enabled),
        milestones: data.milestones,
      };
    }
  }

  if (regionSnap && regionSnap.exists) {
    const data = regionSnap.data() || {};
    if (data.active !== false && Array.isArray(data.milestones)) {
      return {
        scheduleRegion: regionKey,
        scheduleVersion: String(
            data.schedule_version || DEFAULT_SCHEDULE_VERSION,
        ),
        sourceReference: String(
            data.source_reference || DEFAULT_SCHEDULE_SOURCE_REFERENCE,
        ),
        jeEnabled: Boolean(data.je_enabled),
        milestones: data.milestones,
      };
    }
  }

  if (defaultSnap && defaultSnap.exists) {
    const data = defaultSnap.data() || {};
    if (Array.isArray(data.milestones) && data.milestones.length > 0) {
      return {
        scheduleRegion: String(data.schedule_region || "DEFAULT"),
        scheduleVersion: String(
            data.schedule_version || DEFAULT_SCHEDULE_VERSION,
        ),
        sourceReference: String(
            data.source_reference || DEFAULT_SCHEDULE_SOURCE_REFERENCE,
        ),
        jeEnabled: Boolean(data.je_enabled),
        milestones: data.milestones,
      };
    }
  } else {
    await defaultRef.set({
      schedule_region: "DEFAULT",
      schedule_version: DEFAULT_SCHEDULE_VERSION,
      source_reference: DEFAULT_SCHEDULE_SOURCE_REFERENCE,
      je_enabled: false,
      title: "Official India UIP 0–36 Month Vaccination & Care Schedule",
      active: true,
      milestones: DEFAULT_VACCINATION_MILESTONES,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  return {
    scheduleRegion: "DEFAULT",
    scheduleVersion: DEFAULT_SCHEDULE_VERSION,
    sourceReference: DEFAULT_SCHEDULE_SOURCE_REFERENCE,
    jeEnabled: false,
    milestones: DEFAULT_VACCINATION_MILESTONES,
  };
}

/**
 * Converts a `{key: Date|Timestamp}` map into `{key: Firestore.Timestamp}`.
 * @param {object} mapObj
 * @return {object}
 */
function _dateMapToTimestamps(mapObj) {
  const out = {};
  if (!mapObj || typeof mapObj !== "object") return out;
  for (const [key, val] of Object.entries(mapObj)) {
    const dt = toDateOrNull(val);
    if (dt) {
      out[key] = admin.firestore.Timestamp.fromDate(dt);
    }
  }
  return out;
}

/**
 * Syncs vaccination & routine care windows for a child based on DOB/EDD.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function syncChildCareEvents(db, {uid, childId}) {
  const [childData, userSnap, existingSnap] = await Promise.all([
    assertLinkedChild(db, uid, childId),
    db.collection(USERS_COL).doc(uid).get(),
    db
        .collection(CHILD_CARE_EVENTS_COL)
        .where("child_id", "==", childId)
        .get(),
  ]);
  const dob = toDateOrNull(childData.child_dob);
  const edd = toDateOrNull(childData.expected_due_date);
  const dobOrEdd = dob || edd;
  const isExpectedDueDate = !dob && Boolean(edd);
  if (!dobOrEdd) {
    return {ok: true, events: []};
  }

  const canonicalFamilyId = resolvePrimaryParentUid(childData) || uid;
  const userData = userSnap.exists ? userSnap.data() || {} : {};
  let clinicPartnerId = userData.clinic_partner_id || null;

  const existingById = {};
  const existingRefsById = {};
  for (const doc of existingSnap.docs) {
    const d = doc.data() || {};
    const key = String(d.stage_id || d.care_event_id || "");
    if (key) {
      existingById[key] = d;
      existingRefsById[key] = {ref: doc.ref, data: d};
    }
    if (!clinicPartnerId && d.partner_clinic_id) {
      clinicPartnerId = String(d.partner_clinic_id);
    }
  }

  if (!clinicPartnerId && canonicalFamilyId && canonicalFamilyId !== uid) {
    const primarySnap = await db
        .collection(USERS_COL)
        .doc(canonicalFamilyId)
        .get();
    const primaryData = primarySnap.exists ? primarySnap.data() || {} : {};
    if (primaryData.clinic_partner_id) {
      clinicPartnerId = String(primaryData.clinic_partner_id);
    }
  }

  const [clinicSnap, prefetchedSchedule] = await Promise.all([
    clinicPartnerId ?
      db
          .collection(CLINIC_PARTNERS_COL)
          .doc(String(clinicPartnerId))
          .get() :
      null,
    resolveVaccinationSchedule(db, {
      scheduleRegion: childData.schedule_region || "DEFAULT",
      clinicPartnerId,
    }),
  ]);

  let clinicPartner = null;
  if (clinicSnap && clinicSnap.exists) {
    clinicPartner = {
      clinic_partner_id: clinicSnap.id,
      ...(clinicSnap.data() || {}),
    };
  }

  const rawRegion =
    childData.schedule_region ||
    (clinicPartner && clinicPartner.schedule_region) ||
    "DEFAULT";
  const schedule =
    rawRegion === (childData.schedule_region || "DEFAULT") ?
      prefetchedSchedule :
      await resolveVaccinationSchedule(db, {
        scheduleRegion: rawRegion,
        clinicPartnerId,
      });

  const now = new Date();
  const computed = computeChildCareEvents({
    childId,
    familyId: canonicalFamilyId,
    dobOrEdd,
    isExpectedDueDate,
    scheduleRegion: schedule.scheduleRegion,
    scheduleVersion: schedule.scheduleVersion,
    sourceReference: schedule.sourceReference,
    jeEnabled: schedule.jeEnabled,
    milestones: schedule.milestones,
    existingEventsById: existingById,
    clinicPartner,
    now,
  });

  const activeStageIds = new Set(
      computed.map((ev) => String(ev.stage_id || ev.care_event_id)),
  );
  const batch = db.batch();
  let hasWrites = false;

  for (const ev of computed) {
    hasWrites = true;
    const ref = db
        .collection(CHILD_CARE_EVENTS_COL)
        .doc(`${childId}_${ev.stage_id}`);
    const dobOrEddDate = toDateOrNull(ev.dob_or_edd);
    const windowStartDate = toDateOrNull(ev.recommended_window_start);
    const windowEndDate = toDateOrNull(ev.recommended_window_end);
    const visitAttendedDate = toDateOrNull(ev.visit_attended_at);
    const confirmedApptDate = toDateOrNull(ev.confirmed_appointment_at);
    const followupDate = toDateOrNull(ev.clinic_confirmed_followup_at);
    const confirmedDate = toDateOrNull(ev.confirmed_date);
    const lastReminderDate = toDateOrNull(ev.last_reminder_sent_at);
    const nextReminderDate = toDateOrNull(ev.next_reminder_at);

    batch.set(
        ref,
        {
          ...ev,
          dob_or_edd: dobOrEddDate ?
            admin.firestore.Timestamp.fromDate(dobOrEddDate) :
            null,
          recommended_window_start: windowStartDate ?
            admin.firestore.Timestamp.fromDate(windowStartDate) :
            null,
          recommended_window_end: windowEndDate ?
            admin.firestore.Timestamp.fromDate(windowEndDate) :
            null,
          visit_attended_at: visitAttendedDate ?
            admin.firestore.Timestamp.fromDate(visitAttendedDate) :
            null,
          confirmed_appointment_at: confirmedApptDate ?
            admin.firestore.Timestamp.fromDate(confirmedApptDate) :
            null,
          clinic_confirmed_followup_at: followupDate ?
            admin.firestore.Timestamp.fromDate(followupDate) :
            null,
          confirmed_date: confirmedDate ?
            admin.firestore.Timestamp.fromDate(confirmedDate) :
            null,
          last_reminder_sent_at: lastReminderDate ?
            admin.firestore.Timestamp.fromDate(lastReminderDate) :
            null,
          next_reminder_at: nextReminderDate ?
            admin.firestore.Timestamp.fromDate(nextReminderDate) :
            null,
          dose_given_at: _dateMapToTimestamps(ev.dose_given_at),
          dose_followup_dates: _dateMapToTimestamps(ev.dose_followup_dates),
          updated_at: admin.firestore.Timestamp.fromDate(now),
        },
        {merge: true},
    );
  }

  // Safely clean up obsolete unconfirmed pre-v3 docs (never delete docs with
  // confirmed dates, visit attendance, or per-dose history).
  for (const [oldId, entry] of Object.entries(existingRefsById)) {
    if (activeStageIds.has(oldId)) continue;
    const d = entry.data || {};
    const mappedNewId = LEGACY_STAGE_ID_MAP[oldId];
    const hasDoseMap =
      d.dose_status_map && Object.keys(d.dose_status_map).length > 0;
    const hasExplicitHistory =
      Boolean(d.confirmed_date) ||
      Boolean(d.visit_attended_at) ||
      Boolean(d.confirmed_appointment_at) ||
      d.status === "completed" ||
      d.status === "booked" ||
      hasDoseMap;
    if (!hasExplicitHistory || (mappedNewId && activeStageIds.has(mappedNewId))) {
      batch.delete(entry.ref);
      hasWrites = true;
    }
  }

  if (hasWrites) {
    await batch.commit();
  }

  return {
    ok: true,
    count: computed.length,
  };
}

/**
 * Updates clinic visit attendance/scheduling separately from individual dose
 * statuses. Never marks vaccine doses given when only clinic attendance is
 * confirmed. Never invents catch-up dates for deferred doses.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function updateCareVisitAndDoses(
    db,
    {
      uid,
      childId,
      stageId,
      visitStatus = "",
      visitAttendedAt = null,
      confirmedAppointmentAt = null,
      doseUpdates = [],
      clinicConfirmedFollowupAt = null,
      clearFollowupDate = false,
      notes = "",
      clearNotes = false,
      visitSource = "parent_reported",
    },
) {
  if (!stageId) {
    throw new HttpsError("invalid-argument", "Stage ID is required.");
  }

  const now = new Date();
  const eventRef = db
      .collection(CHILD_CARE_EVENTS_COL)
      .doc(`${childId}_${stageId}`);
  const visitId = `visit_${childId}_${stageId}`;
  const visitRef = db.collection(CLINIC_VISITS_COL).doc(visitId);

  const runTx = typeof db.runTransaction === "function" ?
    (fn) => db.runTransaction(fn) :
    (fn) => fn({
      get: (ref) => ref.get(),
      set: (ref, data, opts) => ref.set(data, opts),
    });

  const txResult = await runTx(async (tx) => {
    const [childData, eventSnap, visitSnap] = await Promise.all([
      assertLinkedChild(db, uid, childId),
      tx.get(eventRef),
      tx.get(visitRef),
    ]);
    const eventData = eventSnap.exists ? eventSnap.data() || {} : {};
    const visitData = visitSnap.exists ? visitSnap.data() || {} : {};
    const canonicalFamilyId =
      eventData.family_id || resolvePrimaryParentUid(childData) || uid;

    let stageItems = Array.isArray(eventData.items) ? eventData.items : [];
    if (stageItems.length === 0) {
      const schedule = await resolveVaccinationSchedule(db, {
        scheduleRegion: childData.schedule_region || "DEFAULT",
        clinicPartnerId: eventData.partner_clinic_id || null,
      });
      const matched = (schedule.milestones || []).find(
          (m) => String(m.stage_id || m.care_event_id) === stageId,
      );
      if (matched) {
        stageItems = filterApplicableItems(matched.items || [], {
          jeEnabled: schedule.jeEnabled,
        });
      }
    }

    let nextVisitStatus = String(eventData.visit_status || "not_booked");
    if (visitStatus) {
      const normalizedVisit = String(visitStatus).trim().toLowerCase();
      if (!VALID_VISIT_STATUSES.includes(normalizedVisit)) {
        throw new HttpsError("invalid-argument", "Invalid visit status.");
      }
      nextVisitStatus = normalizedVisit;
    }

    let parsedAttended = null;
    if (visitAttendedAt !== null && visitAttendedAt !== undefined &&
        String(visitAttendedAt).trim() !== "") {
      parsedAttended = toDateOrNull(visitAttendedAt);
      if (!parsedAttended) {
        throw new HttpsError("invalid-argument", "Invalid visit_attended_at date.");
      }
    }
    let parsedAppt = null;
    if (confirmedAppointmentAt !== null &&
        confirmedAppointmentAt !== undefined &&
        String(confirmedAppointmentAt).trim() !== "") {
      parsedAppt = toDateOrNull(confirmedAppointmentAt);
      if (!parsedAppt) {
        throw new HttpsError("invalid-argument", "Invalid confirmed_appointment_at date.");
      }
    }

    let nextAttendedAt = toDateOrNull(eventData.visit_attended_at);
    let nextConfirmedAppt = toDateOrNull(eventData.confirmed_appointment_at);

    if (nextVisitStatus === "attended") {
      nextAttendedAt = parsedAttended || nextAttendedAt || now;
      nextConfirmedAppt = null;
    } else if (nextVisitStatus === "booked") {
      if (parsedAppt) {
        nextConfirmedAppt = parsedAppt;
      }
    } else if (nextVisitStatus === "not_yet" || nextVisitStatus === "rescheduled") {
      nextConfirmedAppt = null;
    }

    const doseMap = {
      ...(typeof eventData.dose_status_map === "object" &&
          eventData.dose_status_map !== null ?
        eventData.dose_status_map :
        {}),
    };
    const doseGivenAtMap = _dateMapToTimestamps(eventData.dose_given_at);
    const doseFollowupMap = _dateMapToTimestamps(eventData.dose_followup_dates);
    const validDoseIds = new Set(stageItems.map((it) => String(it.dose_id)));

    if (Array.isArray(doseUpdates)) {
      for (const upd of doseUpdates) {
        if (!upd || !upd.dose_id) continue;
        const doseId = String(upd.dose_id).trim();
        if (stageItems.length > 0 && !validDoseIds.has(doseId)) {
          throw new HttpsError("invalid-argument", `Unknown dose_id: ${doseId}`);
        }
        const dStatus = String(upd.status || "unknown").trim().toLowerCase();
        if (!VALID_DOSE_STATUSES.includes(dStatus)) {
          throw new HttpsError("invalid-argument", `Invalid dose status: ${dStatus}`);
        }
        doseMap[doseId] = dStatus;
        if (dStatus === "given") {
          let gDate = nextAttendedAt || now;
          if (upd.given_at !== null && upd.given_at !== undefined &&
              String(upd.given_at).trim() !== "") {
            const parsedGiven = toDateOrNull(upd.given_at);
            if (!parsedGiven) {
              throw new HttpsError("invalid-argument", `Invalid given_at date for ${doseId}.`);
            }
            gDate = parsedGiven;
          }
          doseGivenAtMap[doseId] = admin.firestore.Timestamp.fromDate(gDate);
          delete doseFollowupMap[doseId];
        } else {
          delete doseGivenAtMap[doseId];
          if (upd.clear_followup_at) {
            delete doseFollowupMap[doseId];
          } else if (upd.followup_at !== null && upd.followup_at !== undefined &&
              String(upd.followup_at).trim() !== "") {
            const fDt = toDateOrNull(upd.followup_at);
            if (!fDt) {
              throw new HttpsError("invalid-argument", `Invalid followup_at date for ${doseId}.`);
            }
            doseFollowupMap[doseId] = admin.firestore.Timestamp.fromDate(fDt);
          }
        }
      }
    }

    let nextFollowupAt = toDateOrNull(eventData.clinic_confirmed_followup_at);
    if (clearFollowupDate) {
      nextFollowupAt = null;
    } else if (clinicConfirmedFollowupAt !== null &&
        clinicConfirmedFollowupAt !== undefined &&
        String(clinicConfirmedFollowupAt).trim() !== "") {
      const parsedFollowup = toDateOrNull(clinicConfirmedFollowupAt);
      if (!parsedFollowup) {
        throw new HttpsError("invalid-argument", "Invalid clinic_confirmed_followup_at date.");
      }
      nextFollowupAt = parsedFollowup;
    }

    const computedStage = computeStageAndDoseState({
      items: stageItems,
      existing: {
        dose_status_map: doseMap,
        dose_given_at: doseGivenAtMap,
        dose_followup_dates: doseFollowupMap,
      },
      visitStatus: nextVisitStatus,
      legacyStatus: eventData.stage_status === "complete" ? "completed" : "",
    });

    if (computedStage.stageStatus === "complete") {
      nextFollowupAt = null;
    }

    const normalizedVisitSource =
      visitSource === "clinic_confirmed" ? "clinic_confirmed" : "parent_reported";
    const resolvedNotes = clearNotes ?
      "" :
      (notes ?
        String(notes) :
        String(eventData.notes || visitData.notes || ""));

    const writePayload = {
      child_id: childId,
      family_id: canonicalFamilyId,
      updated_by: uid,
      stage_id: stageId,
      care_event_id: stageId,
      items: stageItems,
      visit_status: nextVisitStatus,
      visit_attended_at: nextAttendedAt ?
        admin.firestore.Timestamp.fromDate(nextAttendedAt) :
        null,
      confirmed_appointment_at: nextConfirmedAppt ?
        admin.firestore.Timestamp.fromDate(nextConfirmedAppt) :
        null,
      dose_status_map: computedStage.doseStatusMap,
      dose_given_at: _dateMapToTimestamps(computedStage.doseGivenAt),
      dose_followup_dates: _dateMapToTimestamps(computedStage.doseFollowupDates),
      deferred_dose_ids: computedStage.deferredDoseIds,
      clinic_confirmed_followup_at: nextFollowupAt ?
        admin.firestore.Timestamp.fromDate(nextFollowupAt) :
        null,
      stage_status: computedStage.stageStatus,
      confirmed_date:
        nextVisitStatus === "booked" && nextConfirmedAppt ?
          admin.firestore.Timestamp.fromDate(nextConfirmedAppt) :
          (computedStage.stageStatus === "complete" && nextAttendedAt ?
            admin.firestore.Timestamp.fromDate(nextAttendedAt) :
            (nextFollowupAt ?
              admin.firestore.Timestamp.fromDate(nextFollowupAt) :
              null)),
      confirmation_source: normalizedVisitSource === "clinic_confirmed" ? "clinic" : "parent",
      visit_source: normalizedVisitSource,
      updated_at: admin.firestore.Timestamp.fromDate(now),
    };

    if (resolvedNotes) {
      writePayload.notes = resolvedNotes;
    }

    // Keep Care Timeline `clinic_visits` synchronized cleanly without closing
    // deferred stages early.
    await Promise.all([
      tx.set(eventRef, writePayload, {merge: true}),
      tx.set(
          visitRef,
          {
            visit_id: visitId,
            family_id: canonicalFamilyId,
            updated_by: uid,
            child_id: childId,
            clinic_partner_id: eventData.partner_clinic_id || null,
            visit_type: eventData.care_event_type || "routine_check",
            title: eventData.display_label || stageId,
            schedule_version:
              eventData.schedule_version || DEFAULT_SCHEDULE_VERSION,
            visit_status: nextVisitStatus,
            stage_status: computedStage.stageStatus,
            deferred_dose_ids: computedStage.deferredDoseIds,
            due_at: nextConfirmedAppt ?
              admin.firestore.Timestamp.fromDate(nextConfirmedAppt) :
              (eventData.recommended_window_start || null),
            booked_at: nextVisitStatus === "booked" ?
              admin.firestore.Timestamp.fromDate(nextConfirmedAppt || now) :
              (eventData.booked_at || null),
            visit_attended_at: nextAttendedAt ?
              admin.firestore.Timestamp.fromDate(nextAttendedAt) :
              null,
            completed_at: computedStage.stageStatus === "complete" ?
              admin.firestore.Timestamp.fromDate(nextAttendedAt || now) :
              null,
            status:
              computedStage.stageStatus === "complete" ?
                "completed" :
                nextVisitStatus,
            source: normalizedVisitSource === "clinic_confirmed" ? "clinic" : "parent",
            visit_source: normalizedVisitSource,
            notes: resolvedNotes,
            updated_at: admin.firestore.Timestamp.fromDate(now),
          },
          {merge: true},
      ),
    ]);

    return {
      ok: true,
      visitStatus: nextVisitStatus,
      stageStatus: computedStage.stageStatus,
      deferredDoseIds: computedStage.deferredDoseIds,
    };
  });

  await syncChildCareEvents(db, {uid, childId});
  return txResult;
}

/**
 * Updates a child care event status (backward-compatible wrapper mapping
 * legacy status transitions to v3 visit_status / stage semantics).
 * IMPORTANT: Confirming `attended` never marks doses `given`.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function updateCareEventStatus(
    db,
    {uid, childId, careEventId, status, confirmedDate = null, notes = ""},
) {
  await assertLinkedChild(db, uid, childId);
  const allowed = new Set([
    "upcoming",
    "due_soon",
    "booked",
    "completed",
    "postponed",
    "unknown",
    "attended",
  ]);
  if (!allowed.has(status)) {
    throw new HttpsError("invalid-argument", "Invalid care event status.");
  }

  if (status === "attended") {
    return updateCareVisitAndDoses(db, {
      uid,
      childId,
      stageId: careEventId,
      visitStatus: "attended",
      visitAttendedAt: confirmedDate || new Date(),
      notes,
    });
  }
  if (status === "booked") {
    return updateCareVisitAndDoses(db, {
      uid,
      childId,
      stageId: careEventId,
      visitStatus: "booked",
      confirmedAppointmentAt: confirmedDate || null,
      notes,
    });
  }
  if (status === "unknown") {
    return updateCareVisitAndDoses(db, {
      uid,
      childId,
      stageId: careEventId,
      visitStatus: "not_yet",
      notes,
    });
  }
  if (status === "postponed") {
    return updateCareVisitAndDoses(db, {
      uid,
      childId,
      stageId: careEventId,
      visitStatus: "rescheduled",
      clinicConfirmedFollowupAt: confirmedDate || null,
      clearFollowupDate: !confirmedDate,
      notes,
    });
  }
  if (status === "completed") {
    const eventSnap = await db
        .collection(CHILD_CARE_EVENTS_COL)
        .doc(`${childId}_${careEventId}`)
        .get();
    const eventData = eventSnap.exists ? eventSnap.data() || {} : {};
    const items = Array.isArray(eventData.items) ? eventData.items : [];
    const when = toDateOrNull(confirmedDate) || new Date();
    return updateCareVisitAndDoses(db, {
      uid,
      childId,
      stageId: careEventId,
      visitStatus: "attended",
      visitAttendedAt: when,
      doseUpdates: items.map((it) => ({
        dose_id: it.dose_id,
        status: "given",
        given_at: when,
      })),
      notes,
    });
  }

  return updateCareVisitAndDoses(db, {
    uid,
    childId,
    stageId: careEventId,
    visitStatus: "not_booked",
    notes,
  });
}

/**
 * Creates a paid 1-on-1 My Experts booking with commission tracking.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function createExpertBooking(db, params) {
  const {
    uid,
    childId,
    specialistId,
    specialistName,
    category,
    language = "English",
    durationMinutes = 45,
    slotLabel = "",
    slotAt = null,
    bookingUrl = "",
    amount = 0,
    currency = "INR",
    paymentStatus = "external_checkout",
    paymentRef = "",
    notes = "",
  } = params;
  if (!specialistId || !category) {
    throw new HttpsError(
        "invalid-argument",
        "Specialist and category are required.",
    );
  }
  if (childId) {
    await assertLinkedChild(db, uid, childId);
  }

  let serverAmount = Math.max(0, Number(amount) || 0);
  let resolvedName = String(specialistName || "LovingBrain Specialist");
  const guideSnap = await db
      .collection(GUIDES_COL)
      .doc(String(specialistId))
      .get();
  if (guideSnap.exists) {
    const gData = guideSnap.data() || {};
    if (
      gData.is_active === false ||
      gData.active === false ||
      gData.isActive === false ||
      gData.is_available === false ||
      gData.isAvailable === false
    ) {
      throw new HttpsError(
          "failed-precondition",
          "This specialist is currently unavailable.",
      );
    }
    const fee = Number(
        gData.priceAmount ??
        gData.session_fee ??
        gData.price ??
        gData.amount ??
        0,
    );
    if (fee > 0) {
      serverAmount = fee;
    }
    if (gData.name) {
      resolvedName = String(gData.name);
    }
  }

  const cleanSlot = String(slotLabel || "").trim();
  if (cleanSlot) {
    const existingSnap = await db
        .collection(EXPERT_BOOKINGS_COL)
        .where("specialist_id", "==", String(specialistId))
        .get();
    const conflict = existingSnap.docs.some((doc) => {
      const bData = doc.data() || {};
      const bStatus = String(bData.status || "").toLowerCase();
      const bSlot = String(bData.slot_label || "").trim().toLowerCase();
      return bStatus !== "cancelled" && bSlot === cleanSlot.toLowerCase();
    });
    if (conflict) {
      throw new HttpsError(
          "already-exists",
          "This time slot has already been booked.",
      );
    }
  }

  let normalizedPaymentStatus = VALID_PAYMENT_STATUSES.has(
      String(paymentStatus || "").toLowerCase(),
  ) ?
    String(paymentStatus).toLowerCase() :
    "external_checkout";

  const cleanPaymentRef = String(paymentRef || "").trim();
  let paymentVerified = false;
  if (cleanPaymentRef) {
    const receiptSnap = await db
        .collection(PAYMENT_RECEIPTS_COL)
        .doc(cleanPaymentRef)
        .get();
    if (receiptSnap.exists) {
      const rData = receiptSnap.data() || {};
      if (rData.family_id && rData.family_id !== uid) {
        throw new HttpsError(
            "permission-denied",
            "Payment reference belongs to another account.",
        );
      }
      if (rData.status === "paid" || rData.verified === true) {
        paymentVerified = true;
        normalizedPaymentStatus = "paid";
      }
    }
  }

  const effectiveStatus =
    paymentVerified ||
    (normalizedPaymentStatus === "paid" &&
      process.env.REQUIRE_VERIFIED_PAYMENT === "false") ?
      "confirmed" :
      "requested";

  const now = new Date();
  const parsedSlot = slotAt ? toDateOrNull(slotAt) : null;
  const clampedDuration = Math.min(180, Math.max(15, Number(durationMinutes) || 45));
  const {commissionRate, commissionAmount} = calculateExpertCommission({
    amount: serverAmount,
    commissionRate: DEFAULT_COMMISSION_RATE,
  });

  const bookingRef = db.collection(EXPERT_BOOKINGS_COL).doc();
  const payload = {
    booking_id: bookingRef.id,
    family_id: uid,
    child_id: childId || "",
    specialist_id: String(specialistId),
    specialist_name: resolvedName,
    category: String(category),
    language: String(language),
    session_duration_minutes: clampedDuration,
    slot_label: String(slotLabel),
    slot_at: parsedSlot ? admin.firestore.Timestamp.fromDate(parsedSlot) : null,
    booking_url: String(bookingUrl || ""),
    amount: serverAmount,
    currency: String(currency || "INR"),
    commission_rate: commissionRate,
    commission_amount: commissionAmount,
    payment_status: normalizedPaymentStatus,
    ...(cleanPaymentRef ? {payment_reference: cleanPaymentRef} : {}),
    status: effectiveStatus,
    notes: String(notes || ""),
    created_at: admin.firestore.Timestamp.fromDate(now),
    updated_at: admin.firestore.Timestamp.fromDate(now),
  };

  await bookingRef.set(payload);

  // Record notification event for mentor booking confirmation.
  const notifRef = db.collection(NOTIFICATION_EVENTS_COL).doc();
  await notifRef.set({
    family_id: uid,
    user_id: uid,
    type: "mentor_booking",
    scheduled_at: admin.firestore.Timestamp.fromDate(now),
    sent_at: admin.firestore.Timestamp.fromDate(now),
    opened_at: null,
    related_entity: bookingRef.id,
    dedupe_key: `mentor_booking_${bookingRef.id}`,
  });

  // Best-effort live push notification when user has a token and cap allows.
  try {
    const userSnap = await db.collection(USERS_COL).doc(uid).get();
    if (userSnap.exists) {
      const userData = userSnap.data() || {};
      const decision = evaluateDelivery(userData, "mentor_booking", now);
      const token =
        userData.fcm_token || userData.fcmToken || userData.device_token || "";
      if (decision.allow && token) {
        const claimed = await claimDailySlot(userSnap.ref, userData, decision);
        if (claimed) {
          const copy = {
            title: "Session request received",
            body: `Your booking request with ${resolvedName} is saved.`,
          };
          const sendRes = await sendNotification(
              token,
              copy.title,
              copy.body,
              {
                type: "mentor_booking",
                bookingId: bookingRef.id,
              },
          );
          if (!sendRes || sendRes.success !== true) {
            await releaseDailySlot(userSnap.ref, decision);
          }
        }
      }
    }
  } catch (err) {
    logger.warn("Expert booking push failed", {
      uid,
      bookingId: bookingRef.id,
      error: String(err),
    });
  }

  const {booking_id: createdId, ...rest} = payload;
  void createdId;
  return {
    ok: true,
    booking: {
      ...rest,
      booking_id: bookingRef.id,
      created_at: now.toISOString(),
      slot_at: parsedSlot ? parsedSlot.toISOString() : null,
    },
  };
}

/**
 * Marks a 1-on-1 expert session completed and optionally creates a
 * non-medical PostSessionPlan for Journey.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function completeExpertBooking(
    db,
    {uid, bookingId, agreedNonMedicalPlan = ""},
) {
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "Booking ID is required.");
  }
  const bookingRef = db.collection(EXPERT_BOOKINGS_COL).doc(bookingId);
  const snap = await bookingRef.get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Expert booking not found.");
  }
  const data = snap.data() || {};
  if (data.family_id !== uid) {
    throw new HttpsError("permission-denied", "Access denied.");
  }

  const now = new Date();
  await bookingRef.set(
      {
        status: "completed",
        agreed_non_medical_plan: String(agreedNonMedicalPlan || ""),
        completed_at: admin.firestore.Timestamp.fromDate(now),
        updated_at: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );

  if (agreedNonMedicalPlan && agreedNonMedicalPlan.trim()) {
    const cleanPlan = agreedNonMedicalPlan.trim();
    const targetDocId =
      data.child_id && String(data.child_id).trim() ?
        String(data.child_id).trim() :
        null;
    const planRef = targetDocId ?
      db.collection(POST_SESSION_PLANS_COL).doc(targetDocId) :
      db.collection(POST_SESSION_PLANS_COL).doc();
    const existingPlanSnap = await planRef.get();
    const existingPlan =
      existingPlanSnap.exists ? existingPlanSnap.data() || {} : null;
    const existingTasks = Array.isArray(existingPlan && existingPlan.tasks) ?
      existingPlan.tasks :
      [];
    const nextTaskId = `expert_task_${existingTasks.length + 1}`;
    const updatedTasks = [
      ...existingTasks,
      {
        id: nextTaskId,
        title: cleanPlan,
        subtitle: `${data.category || "Specialist"} follow-through plan`,
        isCompleted: false,
      },
    ];
    await planRef.set(
        {
          id: planRef.id,
          userId: uid,
          childId: data.child_id || "",
          mentorName: data.specialist_name || "LovingBrain Specialist",
          sessionDate: admin.firestore.Timestamp.fromDate(now),
          summary: cleanPlan,
          tasks: updatedTasks,
          activeGoals: [cleanPlan],
          sourceBookingId: bookingId,
        },
        {merge: true},
    );
  }

  return {ok: true};
}

/**
 * Sends deduplicated Care Partner notifications (pass expiring, upcoming
 * visit, prepare for visit, vaccination/care windows) honoring quiet hours,
 * notification preferences, and daily cap via notificationDelivery.js.
 * @param {object} db
 * @param {object=} params
 * @return {Promise<object>}
 */
async function processCarePartnerNotifications(db, {now = new Date()} = {}) {
  let sent = 0;
  let skipped = 0;

  // 1. Expiring Care Passes (1 early at <=15d, 1 final at <=3d per cycle)
  const passesSnap = await db
      .collection(CARE_PASSES_COL)
      .where("pass_type", "==", "clinic_sponsored")
      .where("status", "in", ["active", "expiring_soon"])
      .get();

  for (const doc of passesSnap.docs) {
    const pass = doc.data() || {};
    const uid = String(pass.family_id || doc.id);
    const expiresAt = toDateOrNull(pass.expires_at);
    if (!expiresAt) continue;
    const daysLeft = Math.ceil((expiresAt.getTime() - now.getTime()) / DAY_MS);
    if (daysLeft > 15 || daysLeft < 0) continue;

    const stage = daysLeft <= 3 ? "final" : "early";
    const expiresDay = Math.floor(expiresAt.getTime() / DAY_MS);
    const dedupeKey = `pass_expiring_${uid}_${expiresDay}_${stage}`;
    const existing = await db
        .collection(NOTIFICATION_EVENTS_COL)
        .where("dedupe_key", "==", dedupeKey)
        .limit(1)
        .get();
    if (!existing.empty) {
      skipped += 1;
      continue;
    }

    const delivered = await _deliverDeduplicatedUserPush(db, {
      uid,
      deliveryKind: "pass_expiring",
      type: "pass_expiring",
      buildCopy: (locale) => {
        const copy = getPushCopy("pass_expiring", locale);
        return {
          title: copy.title,
          body: stage === "final" ? copy.bodyFinal : copy.bodyEarly,
        };
      },
      payload: "care_partner",
      relatedEntity: uid,
      dedupeKey,
      now,
    });
    if (delivered) sent += 1;
    else skipped += 1;
  }

  // 2. Open / active stage notifications
  const eventsSnap = await db
      .collection(CHILD_CARE_EVENTS_COL)
      .where("status", "in", [
        "upcoming",
        "due_soon",
        "booked",
        "postponed",
        "unknown",
      ])
      .get();

  const childNameCache = {};
  const clinicNameCache = {};

  for (const doc of eventsSnap.docs) {
    const ev = doc.data() || {};
    const uid = String(ev.family_id || "");
    if (!uid) continue;

    if (String(ev.stage_status || "").toLowerCase() === "complete" ||
        String(ev.status || "").toLowerCase() === "completed") {
      skipped += 1;
      continue;
    }

    const stageId = String(ev.stage_id || ev.care_event_id || "");
    if (!stageId) continue;

    const childId = String(ev.child_id || "");
    let childName = childNameCache[childId];
    if (childName === undefined && childId) {
      const cSnap = await db.collection(CHILDREN_COL).doc(childId).get();
      const cData = cSnap.exists ? cSnap.data() || {} : {};
      childName = String(cData.child_name || "").trim() || "your child";
      childNameCache[childId] = childName;
    }
    childName = childName || "your child";

    const partnerClinicId = ev.partner_clinic_id ?
      String(ev.partner_clinic_id) :
      "";
    let clinicName = partnerClinicId ? clinicNameCache[partnerClinicId] : "";
    if (partnerClinicId && clinicName === undefined) {
      const clSnap = await db
          .collection(CLINIC_PARTNERS_COL)
          .doc(partnerClinicId)
          .get();
      const clData = clSnap.exists ? clSnap.data() || {} : {};
      clinicName = String(clData.name || "").trim();
      clinicNameCache[partnerClinicId] = clinicName;
    }

    const stageLabel = String(ev.display_label || "routine care");
    const visitStatus = String(ev.visit_status || "").toLowerCase();
    const confirmedAppt =
      toDateOrNull(ev.confirmed_appointment_at) ||
      toDateOrNull(ev.confirmed_date);
    const windowStart = toDateOrNull(ev.recommended_window_start);
    const windowEnd = toDateOrNull(ev.recommended_window_end);
    const clinicFollowupAt = toDateOrNull(ev.clinic_confirmed_followup_at);
    const stageStatus = String(ev.stage_status || "open").toLowerCase();

    // A) Booked clinic appointment reminders (24-48h before) or post-visit (+3d)
    if (ev.status === "booked" && confirmedAppt) {
      const hoursUntil =
        (confirmedAppt.getTime() - now.getTime()) / (60 * 60 * 1000);

      // Post-visit ask once 3 days after booked date
      if (hoursUntil <= -72 && visitStatus !== "attended") {
        const postDedupeKey = `care_${childId}_${stageId}_post_visit`;
        const existingPost = await db
            .collection(NOTIFICATION_EVENTS_COL)
            .where("dedupe_key", "==", postDedupeKey)
            .limit(1)
            .get();
        if (existingPost.empty) {
          const okPost = await _deliverDeduplicatedUserPush(db, {
            uid,
            deliveryKind: "vaccination_due",
            type: "post_visit_check",
            buildCopy: (locale) =>
              getPushCopy("post_visit_booked", locale, {childName, stageLabel}),
            payload: "care_partner",
            relatedEntity: `${childId}_${stageId}`,
            dedupeKey: postDedupeKey,
            now,
          });
          if (okPost) {
            await doc.ref.set(
                {last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now)},
                {merge: true},
            );
            sent += 1;
          } else {
            skipped += 1;
          }
        }
        continue;
      }

      if (hoursUntil < 0 || hoursUntil > 48) {
        continue;
      }

      const apptDayKey = Math.floor(confirmedAppt.getTime() / DAY_MS);
      const visitDedupeKey = `care_${childId}_${stageId}_booked_${apptDayKey}`;
      const existingVisit = await db
          .collection(NOTIFICATION_EVENTS_COL)
          .where("dedupe_key", "==", visitDedupeKey)
          .limit(1)
          .get();
      if (existingVisit.empty) {
        const formattedDate = confirmedAppt.toLocaleDateString("en-IN", {
          day: "numeric",
          month: "short",
          year: "numeric",
          timeZone: "Asia/Kolkata",
        });
        const ok = await _deliverDeduplicatedUserPush(db, {
          uid,
          deliveryKind: "upcoming_clinic_visit",
          type: "upcoming_clinic_visit",
          buildCopy: (locale) => {
            const copy = getPushCopy("upcoming_clinic_visit", locale, {
              childName,
              clinicName,
              date: formattedDate,
            });
            return {
              title: copy.title,
              body: clinicName ? copy.bodyWithClinic : copy.bodyPlain,
            };
          },
          payload: "care_partner",
          relatedEntity: `${childId}_${stageId}`,
          dedupeKey: visitDedupeKey,
          now,
        });
        if (ok) {
          await doc.ref.set(
              {last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now)},
              {merge: true},
          );
          sent += 1;
        } else {
          skipped += 1;
        }
      }

      const prepDedupeKey = `prepare_${childId}_${stageId}`;
      const existingPrep = await db
          .collection(NOTIFICATION_EVENTS_COL)
          .where("dedupe_key", "==", prepDedupeKey)
          .limit(1)
          .get();
      if (existingPrep.empty) {
        const briefsQuery = childId ?
          db.collection("pre_opd_briefs").where("child_id", "==", childId) :
          db.collection("pre_opd_briefs").where("family_id", "==", uid);
        const briefsSnap = await briefsQuery.get();
        const prepFreshCutoff = new Date(
            confirmedAppt.getTime() - 21 * DAY_MS,
        );
        const hasRecentBrief = briefsSnap.docs.some((bDoc) => {
          const bData = bDoc.data() || {};
          const updated = toDateOrNull(bData.updated_at || bData.created_at);
          return updated && updated.getTime() >= prepFreshCutoff.getTime();
        });
        if (!hasRecentBrief) {
          const okPrep = await _deliverDeduplicatedUserPush(db, {
            uid,
            deliveryKind: "prepare_for_visit",
            type: "prepare_for_visit",
            buildCopy: (locale) =>
              getPushCopy("prepare_for_visit", locale, {childName}),
            payload: "prepare_for_visit",
            relatedEntity: `${childId}_${stageId}`,
            dedupeKey: prepDedupeKey,
            now,
          });
          if (okPrep) sent += 1;
        }
      }
      continue;
    }

    // B) Partially complete / deferred doses or rescheduled visit:
    // ONLY send reminder if parent entered clinic_confirmed_followup_at.
    if (stageStatus === "partially_complete" || ev.status === "postponed") {
      if (!clinicFollowupAt || clinicFollowupAt.getTime() > now.getTime()) {
        skipped += 1;
        continue;
      }
      const followupDayKey = Math.floor(clinicFollowupAt.getTime() / DAY_MS);
      const followupDedupeKey =
        `care_${childId}_${stageId}_followup_${followupDayKey}`;
      const existingFollowup = await db
          .collection(NOTIFICATION_EVENTS_COL)
          .where("dedupe_key", "==", followupDedupeKey)
          .limit(1)
          .get();
      if (!existingFollowup.empty) {
        skipped += 1;
        continue;
      }
      const okFollowup = await _deliverDeduplicatedUserPush(db, {
        uid,
        deliveryKind: "vaccination_due",
        type: "vaccination_due",
        buildCopy: (locale) => {
          const copy = getPushCopy("followup_care", locale, {
            childName,
            clinicName,
            stageLabel,
          });
          return {
            title: copy.title,
            body: clinicName ? copy.bodyWithClinic : copy.bodyPlain,
          };
        },
        payload: "care_partner",
        relatedEntity: `${childId}_${stageId}`,
        dedupeKey: followupDedupeKey,
        now,
      });
      if (okFollowup) {
        await doc.ref.set(
            {last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now)},
            {merge: true},
        );
        sent += 1;
      } else {
        skipped += 1;
      }
      continue;
    }

    // C) Post-visit check-in 3 days after recommended window ended (unattended)
    if ((ev.status === "unknown" ||
        (windowEnd && now.getTime() >= windowEnd.getTime() + 3 * DAY_MS)) &&
        visitStatus !== "attended") {
      const postDedupeKey = `care_${childId}_${stageId}_post_visit`;
      const existingPost = await db
          .collection(NOTIFICATION_EVENTS_COL)
          .where("dedupe_key", "==", postDedupeKey)
          .limit(1)
          .get();
      if (!existingPost.empty) {
        skipped += 1;
        continue;
      }
      const okPost = await _deliverDeduplicatedUserPush(db, {
        uid,
        deliveryKind: "vaccination_due",
        type: "post_visit_check",
        buildCopy: (locale) =>
          getPushCopy("post_visit_window", locale, {childName, stageLabel}),
        payload: "care_partner",
        relatedEntity: `${childId}_${stageId}`,
        dedupeKey: postDedupeKey,
        now,
      });
      if (okPost) {
        await doc.ref.set(
            {last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now)},
            {merge: true},
        );
        sent += 1;
      } else {
        skipped += 1;
      }
      continue;
    }

    // D) Due-soon vaccination / routine care window entered (push once/stage)
    if (windowStart && now.getTime() < windowStart.getTime()) {
      skipped += 1;
      continue;
    }
    const lastSent = toDateOrNull(ev.last_reminder_sent_at);
    if (lastSent && now.getTime() - lastSent.getTime() < 7 * DAY_MS) {
      skipped += 1;
      continue;
    }
    const dedupeKey = `care_${childId}_${stageId}_due_soon`;
    const existing = await db
        .collection(NOTIFICATION_EVENTS_COL)
        .where("dedupe_key", "==", dedupeKey)
        .limit(1)
        .get();
    if (!existing.empty) {
      skipped += 1;
      continue;
    }

    const delivered = await _deliverDeduplicatedUserPush(db, {
      uid,
      deliveryKind: "vaccination_due",
      type: "vaccination_due",
      buildCopy: (locale) => {
        const copy = getPushCopy("due_soon_stage", locale, {
          childName,
          stageLabel,
          clinicName,
        });
        return {
          title: copy.title,
          body: clinicName ? copy.bodyWithClinic : copy.bodyPlain,
        };
      },
      payload: "care_partner",
      relatedEntity: `${childId}_${stageId}`,
      dedupeKey,
      now,
    });
    if (delivered) {
      const updateFields = {
        last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now),
      };
      if (ev.status === "upcoming" &&
          (!windowEnd || now.getTime() <= windowEnd.getTime())) {
        updateFields.status = "due_soon";
      }
      await doc.ref.set(updateFields, {merge: true});
      sent += 1;
    } else {
      skipped += 1;
    }
  }

  // 3. Optional / parent-selected vaccine reminders (remind_me == true)
  const optionalSnap = await db
      .collection(OPTIONAL_VACCINES_COL)
      .where("remind_me", "==", true)
      .get();
  for (const doc of optionalSnap.docs) {
    const opt = doc.data() || {};
    const uid = String(opt.family_id || "");
    const childId = String(opt.child_id || "");
    const vKey = String(
        opt.optional_vaccine_id || opt.vaccine_key || doc.id || "",
    );
    const vTitle = String(
        opt.vaccine_name || opt.display_name || "Optional vaccine",
    );
    const reminderAt = toDateOrNull(opt.reminder_date);
    if (!uid || !reminderAt || reminderAt.getTime() > now.getTime()) {
      continue;
    }
    let childName = childId ? childNameCache[childId] : undefined;
    if (childId && childName === undefined) {
      const cSnap = await db.collection(CHILDREN_COL).doc(childId).get();
      const cData = cSnap.exists ? cSnap.data() || {} : {};
      childName = String(cData.child_name || "").trim() || "";
      childNameCache[childId] = childName;
    }
    const dayKey = Math.floor(reminderAt.getTime() / DAY_MS);
    const dedupeKey = `care_opt_${childId}_${vKey}_${dayKey}`;
    const existingOpt = await db
        .collection(NOTIFICATION_EVENTS_COL)
        .where("dedupe_key", "==", dedupeKey)
        .limit(1)
        .get();
    if (!existingOpt.empty) {
      skipped += 1;
      continue;
    }
    const okOpt = await _deliverDeduplicatedUserPush(db, {
      uid,
      deliveryKind: "vaccination_due",
      type: "optional_vaccine_reminder",
      buildCopy: (locale) => {
        const copy = getPushCopy("optional_vaccine", locale, {
          vaccineTitle: vTitle,
          childName,
        });
        return {
          title: copy.title,
          body: childName ? copy.bodyWithChild : copy.bodyPlain,
        };
      },
      payload: "care_partner",
      relatedEntity: `${childId}_${vKey}`,
      dedupeKey,
      now,
    });
    if (okOpt) {
      await doc.ref.set(
          {
            remind_me: false,
            last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now),
          },
          {merge: true},
      );
      sent += 1;
    } else {
      skipped += 1;
    }
  }

  return {sent, skipped};
}

/**
 * Helper to deliver one push notification honoring user preferences & cap.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<boolean>}
 */
async function _deliverDeduplicatedUserPush(
    db,
    {
      uid,
      deliveryKind = "care_partner",
      type,
      title,
      body,
      buildCopy,
      payload,
      relatedEntity,
      dedupeKey,
      now,
    },
) {
  const userRef = db.collection(USERS_COL).doc(uid);
  const userSnap = await userRef.get();
  if (!userSnap.exists) return false;
  const userData = userSnap.data() || {};
  const decision = evaluateDelivery(userData, deliveryKind, now);
  if (!decision.allow) return false;

  const token =
    userData.fcm_token || userData.fcmToken || userData.device_token || "";
  if (!token) return false;

  const claimed = await claimDailySlot(userRef, userData, decision);
  if (!claimed) return false;

  const locale = resolveUserLocale(userData);
  const localized = typeof buildCopy === "function" ?
    buildCopy(locale) :
    {title, body};
  const resolvedTitle = (localized && localized.title) || title || "";
  const resolvedBody = (localized && localized.body) || body || "";

  try {
    const sendRes = await sendNotification(token, resolvedTitle, resolvedBody, {
      type,
      route: payload,
      related_entity: relatedEntity,
    });
    if (!sendRes || sendRes.success !== true) {
      await releaseDailySlot(userRef, decision);
      return false;
    }
    await db.collection(NOTIFICATION_EVENTS_COL).add({
      family_id: uid,
      user_id: uid,
      type,
      scheduled_at: admin.firestore.Timestamp.fromDate(now),
      sent_at: admin.firestore.Timestamp.fromDate(now),
      opened_at: null,
      related_entity: relatedEntity,
      dedupe_key: dedupeKey,
    });
    return true;
  } catch (error) {
    await releaseDailySlot(userRef, decision);
    logger.warn("Care partner push delivery failed", {
      uid,
      type,
      error: String(error),
    });
    return false;
  }
}

module.exports = {
  previewPartnerCode,
  validateAndRedeemPartnerCode,
  activatePersonalCarePass,
  unlinkClinicPartner,
  resolveVaccinationSchedule,
  syncChildCareEvents,
  updateCareEventStatus,
  updateCareVisitAndDoses,
  createExpertBooking,
  completeExpertBooking,
  processCarePartnerNotifications,
};
