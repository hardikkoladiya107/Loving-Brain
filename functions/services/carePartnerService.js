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
const {
  DAY_MS,
  DEFAULT_COMMISSION_RATE,
  DEFAULT_SPONSORED_PROGRAMS,
  DEFAULT_VACCINATION_MILESTONES,
  normalizePartnerCode,
  toDateOrNull,
  validatePartnerCodeRecord,
  computeChildCareEvents,
  calculateExpertCommission,
} = require("./carePartnerHelpers");

const CLINIC_PARTNERS_COL = "clinic_partners";
const PARTNER_CODES_COL = "partner_codes";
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
    const codeSnap = await tx.get(codeRef);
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

    const existingPassSnap = await tx.get(passRef);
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
    const baseTimeMs =
      existingPass &&
      existingPass.clinic_partner_id === clinicPartnerId &&
      existingExpiry &&
      existingExpiry.getTime() > now.getTime() &&
      !alreadyRedeemedSameCode ?
        existingExpiry.getTime() :
        now.getTime();
    const expiresAt = new Date(baseTimeMs + durationDays * DAY_MS);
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
  const now = new Date();
  const expiresAt = new Date(
      now.getTime() + Math.max(30, Number(durationDays) || 180) * DAY_MS,
  );
  const passRef = db.collection(CARE_PASSES_COL).doc(uid);
  const userRef = db.collection(USERS_COL).doc(uid);

  const existingSnap = await passRef.get();
  const existing = existingSnap.exists ? existingSnap.data() || {} : {};
  const preservedClinicId = existing.clinic_partner_id || null;

  const passPayload = {
    family_id: uid,
    clinic_partner_id: preservedClinicId,
    pass_type: "personal_pass",
    payer_type: "parent_personal",
    payment_reference: paymentRef || `personal_${Date.now()}`,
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
  if (clinicPartnerId) {
    const clinicOverride = await db
        .collection(VACCINATION_SCHEDULES_COL)
        .doc(`clinic_${clinicPartnerId}`)
        .get();
    if (clinicOverride.exists) {
      const data = clinicOverride.data() || {};
      if (data.active !== false && Array.isArray(data.milestones)) {
        return {
          scheduleRegion: String(data.schedule_region || scheduleRegion),
          milestones: data.milestones,
        };
      }
    }
  }

  const regionKey = String(scheduleRegion || "DEFAULT").toUpperCase();
  const regionSnap = await db
      .collection(VACCINATION_SCHEDULES_COL)
      .doc(regionKey)
      .get();
  if (regionSnap.exists) {
    const data = regionSnap.data() || {};
    if (data.active !== false && Array.isArray(data.milestones)) {
      return {
        scheduleRegion: regionKey,
        milestones: data.milestones,
      };
    }
  }

  const defaultRef = db.collection(VACCINATION_SCHEDULES_COL).doc("DEFAULT");
  const defaultSnap = await defaultRef.get();
  if (defaultSnap.exists) {
    const data = defaultSnap.data() || {};
    if (Array.isArray(data.milestones) && data.milestones.length > 0) {
      return {
        scheduleRegion: String(data.schedule_region || "DEFAULT"),
        milestones: data.milestones,
      };
    }
  } else {
    await defaultRef.set({
      schedule_region: "DEFAULT",
      title: "Standard 0-36 Month Pediatric & Vaccination Schedule",
      active: true,
      milestones: DEFAULT_VACCINATION_MILESTONES,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  return {
    scheduleRegion: "DEFAULT",
    milestones: DEFAULT_VACCINATION_MILESTONES,
  };
}

/**
 * Syncs vaccination & routine care windows for a child based on DOB/EDD.
 * @param {object} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function syncChildCareEvents(db, {uid, childId}) {
  const childData = await assertLinkedChild(db, uid, childId);
  const dob = toDateOrNull(childData.child_dob);
  const edd = toDateOrNull(childData.expected_due_date);
  const dobOrEdd = dob || edd;
  const isExpectedDueDate = !dob && Boolean(edd);
  if (!dobOrEdd) {
    return {ok: true, events: []};
  }

  const userSnap = await db.collection(USERS_COL).doc(uid).get();
  const userData = userSnap.exists ? userSnap.data() || {} : {};
  const clinicPartnerId = userData.clinic_partner_id || null;

  let clinicPartner = null;
  if (clinicPartnerId) {
    const clinicSnap = await db
        .collection(CLINIC_PARTNERS_COL)
        .doc(String(clinicPartnerId))
        .get();
    if (clinicSnap.exists) {
      clinicPartner = {
        clinic_partner_id: clinicSnap.id,
        ...(clinicSnap.data() || {}),
      };
    }
  }

  const rawRegion =
    childData.schedule_region ||
    (clinicPartner && clinicPartner.schedule_region) ||
    "DEFAULT";
  const schedule = await resolveVaccinationSchedule(db, {
    scheduleRegion: rawRegion,
    clinicPartnerId,
  });

  const existingSnap = await db
      .collection(CHILD_CARE_EVENTS_COL)
      .where("child_id", "==", childId)
      .get();
  const existingById = {};
  for (const doc of existingSnap.docs) {
    const d = doc.data() || {};
    if (d.care_event_id) {
      existingById[String(d.care_event_id)] = d;
    }
  }

  const now = new Date();
  const computed = computeChildCareEvents({
    childId,
    familyId: uid,
    dobOrEdd,
    isExpectedDueDate,
    scheduleRegion: schedule.scheduleRegion,
    milestones: schedule.milestones,
    existingEventsById: existingById,
    clinicPartner,
    now,
  });

  if (computed.length > 0) {
    const batch = db.batch();
    for (const ev of computed) {
      const ref = db
          .collection(CHILD_CARE_EVENTS_COL)
          .doc(`${childId}_${ev.care_event_id}`);
      const dobOrEddDate = toDateOrNull(ev.dob_or_edd);
      const windowStartDate = toDateOrNull(ev.recommended_window_start);
      const windowEndDate = toDateOrNull(ev.recommended_window_end);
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
            next_reminder_at: nextReminderDate ?
              admin.firestore.Timestamp.fromDate(nextReminderDate) :
              null,
            updated_at: admin.firestore.Timestamp.fromDate(now),
          },
          {merge: true},
      );
    }
    await batch.commit();
  }

  return {
    ok: true,
    count: computed.length,
  };
}

/**
 * Updates a child care event status (booked, completed, postponed, unknown)
 * and logs/updates the Care Timeline `clinic_visits` entry.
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
  ]);
  if (!allowed.has(status)) {
    throw new HttpsError("invalid-argument", "Invalid care event status.");
  }

  const now = new Date();
  const parsedDate = confirmedDate ? toDateOrNull(confirmedDate) : null;
  const eventRef = db
      .collection(CHILD_CARE_EVENTS_COL)
      .doc(`${childId}_${careEventId}`);
  const eventSnap = await eventRef.get();
  const eventData = eventSnap.exists ? eventSnap.data() || {} : {};

  const updatePayload = {
    child_id: childId,
    family_id: uid,
    care_event_id: careEventId,
    status,
    confirmation_source: "parent",
    updated_at: admin.firestore.Timestamp.fromDate(now),
  };
  if (parsedDate) {
    updatePayload.confirmed_date =
      admin.firestore.Timestamp.fromDate(parsedDate);
  } else if (
    status === "unknown" ||
    status === "upcoming" ||
    status === "postponed"
  ) {
    updatePayload.confirmed_date = null;
  }
  if (notes) {
    updatePayload.notes = String(notes);
  }
  if (status === "postponed") {
    updatePayload.next_reminder_at = admin.firestore.Timestamp.fromDate(
        new Date(now.getTime() + 7 * DAY_MS),
    );
  }
  await eventRef.set(updatePayload, {merge: true});

  // Keep Care Timeline (`clinic_visits`) synchronized.
  const visitId = `visit_${childId}_${careEventId}`;
  const visitRef = db.collection(CLINIC_VISITS_COL).doc(visitId);
  await visitRef.set(
      {
        visit_id: visitId,
        family_id: uid,
        child_id: childId,
        clinic_partner_id: eventData.partner_clinic_id || null,
        visit_type: eventData.care_event_type || "routine_check",
        title: eventData.display_label || careEventId,
        due_at: parsedDate ?
          admin.firestore.Timestamp.fromDate(parsedDate) :
          (eventData.recommended_window_start || null),
        booked_at: status === "booked" ?
          admin.firestore.Timestamp.fromDate(parsedDate || now) :
          (eventData.booked_at || null),
        completed_at: status === "completed" ?
          admin.firestore.Timestamp.fromDate(parsedDate || now) :
          null,
        status,
        source: "parent",
        notes: String(notes || ""),
        updated_at: admin.firestore.Timestamp.fromDate(now),
      },
      {merge: true},
  );

  // Recalculate next care window cleanly after completion/update.
  await syncChildCareEvents(db, {uid, childId});
  return {ok: true, status};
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
    notes = "",
  } = params;
  if (!specialistId || !category) {
    throw new HttpsError(
        "invalid-argument",
        "Specialist and category are required.",
    );
  }

  const now = new Date();
  const parsedSlot = slotAt ? toDateOrNull(slotAt) : null;
  const {commissionRate, commissionAmount} = calculateExpertCommission({
    amount,
    commissionRate: DEFAULT_COMMISSION_RATE,
  });

  const bookingRef = db.collection(EXPERT_BOOKINGS_COL).doc();
  const payload = {
    booking_id: bookingRef.id,
    family_id: uid,
    child_id: childId || "",
    specialist_id: String(specialistId),
    specialist_name: String(specialistName || "LovingBrain Specialist"),
    category: String(category),
    language: String(language),
    session_duration_minutes: Number(durationMinutes) || 45,
    slot_label: String(slotLabel),
    slot_at: parsedSlot ? admin.firestore.Timestamp.fromDate(parsedSlot) : null,
    booking_url: String(bookingUrl || ""),
    amount: Number(amount) || 0,
    currency: String(currency || "INR"),
    commission_rate: commissionRate,
    commission_amount: commissionAmount,
    payment_status: String(paymentStatus || "external_checkout"),
    status: paymentStatus === "paid" ? "confirmed" : "requested",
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
      title: "Your Care Pass is expiring soon",
      body:
        stage === "final" ?
          "Your sponsored Care Pass ends in a few days. Review renewal " +
          "or continue with a Personal Care Pass." :
          "15 days left on your Care Pass. Renew through your clinic or " +
          "switch to a Personal Care Pass anytime.",
      payload: "care_partner",
      relatedEntity: uid,
      dedupeKey,
      now,
    });
    if (delivered) sent += 1;
    else skipped += 1;
  }

  // 2. Due-soon, booked, or postponed-due child care events
  const eventsSnap = await db
      .collection(CHILD_CARE_EVENTS_COL)
      .where("status", "in", ["due_soon", "booked", "postponed"])
      .get();

  const childNameCache = {};
  const clinicNameCache = {};

  for (const doc of eventsSnap.docs) {
    const ev = doc.data() || {};
    const uid = String(ev.family_id || "");
    if (!uid) continue;

    if (ev.status === "postponed") {
      const nextRem = toDateOrNull(ev.next_reminder_at);
      if (!nextRem || nextRem.getTime() > now.getTime()) {
        skipped += 1;
        continue;
      }
      await doc.ref.set(
          {
            status: "due_soon",
            next_reminder_at: admin.firestore.Timestamp.fromDate(now),
          },
          {merge: true},
      );
      ev.status = "due_soon";
    }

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

    const isBooked = ev.status === "booked";
    if (isBooked) {
      const confirmed = toDateOrNull(ev.confirmed_date);
      if (!confirmed) continue;
      const hoursUntil =
        (confirmed.getTime() - now.getTime()) / (60 * 60 * 1000);
      if (hoursUntil < 0 || hoursUntil > 48) continue;

      const stage = hoursUntil <= 6 ? "dayof" : "advance";
      const visitDedupeKey =
        `care_${childId}_${ev.care_event_id}_booked_${stage}`;
      const existingVisit = await db
          .collection(NOTIFICATION_EVENTS_COL)
          .where("dedupe_key", "==", visitDedupeKey)
          .limit(1)
          .get();
      if (existingVisit.empty) {
        const bodyText = clinicName ?
          `Return to ${clinicName} for ${childName}: ` +
            `${ev.display_label || "your upcoming clinic visit"}.` :
          `Reminder for ${childName}: ` +
            `${ev.display_label || "your upcoming care visit"}.`;
        const ok = await _deliverDeduplicatedUserPush(db, {
          uid,
          deliveryKind: "upcoming_clinic_visit",
          type: "upcoming_clinic_visit",
          title: stage === "dayof" ?
            "Clinic visit today" :
            "Upcoming clinic visit",
          body: bodyText,
          payload: "care_partner",
          relatedEntity: `${childId}_${ev.care_event_id}`,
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

      // Section 15: Prepare for visit prompt when appointment is approaching
      // and no Pre-OPD brief exists yet (max 1 prompt per appointment).
      const prepDedupeKey = `prepare_${childId}_${ev.care_event_id}`;
      const existingPrep = await db
          .collection(NOTIFICATION_EVENTS_COL)
          .where("dedupe_key", "==", prepDedupeKey)
          .limit(1)
          .get();
      if (existingPrep.empty) {
        const briefsSnap = await db
            .collection("pre_opd_briefs")
            .where("family_id", "==", uid)
            .limit(1)
            .get();
        if (briefsSnap.empty) {
          const okPrep = await _deliverDeduplicatedUserPush(db, {
            uid,
            deliveryKind: "prepare_for_visit",
            type: "prepare_for_visit",
            title: "Prepare for your clinic visit",
            body:
              `Jot down 3 quick notes for ${childName} in under a minute ` +
              "before you go.",
            payload: "prepare_for_visit",
            relatedEntity: `${childId}_${ev.care_event_id}`,
            dedupeKey: prepDedupeKey,
            now,
          });
          if (okPrep) sent += 1;
        }
      }
      continue;
    }

    // Due soon vaccination / routine care window
    const lastSent = toDateOrNull(ev.last_reminder_sent_at);
    if (lastSent && now.getTime() - lastSent.getTime() < 7 * DAY_MS) {
      skipped += 1;
      continue;
    }
    const dedupeKey = `care_${childId}_${ev.care_event_id}_due_soon`;
    const existing = await db
        .collection(NOTIFICATION_EVENTS_COL)
        .where("dedupe_key", "==", dedupeKey)
        .limit(1)
        .get();
    if (!existing.empty) {
      skipped += 1;
      continue;
    }

    const dueBody = clinicName ?
      `${ev.display_label || "Routine care"} may be coming up around this ` +
        `stage. Book a visit with ${clinicName}.` :
      `${ev.display_label || "A routine care window"} may be coming up ` +
        "around this stage.";

    const delivered = await _deliverDeduplicatedUserPush(db, {
      uid,
      deliveryKind: "vaccination_due",
      type: "vaccination_due",
      title: `A routine care visit may be coming up for ${childName}`,
      body: dueBody,
      payload: "care_partner",
      relatedEntity: `${childId}_${ev.care_event_id}`,
      dedupeKey,
      now,
    });
    if (delivered) {
      await doc.ref.set(
          {last_reminder_sent_at: admin.firestore.Timestamp.fromDate(now)},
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

  try {
    const sendRes = await sendNotification(token, title, body, {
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
  validateAndRedeemPartnerCode,
  activatePersonalCarePass,
  unlinkClinicPartner,
  resolveVaccinationSchedule,
  syncChildCareEvents,
  updateCareEventStatus,
  createExpertBooking,
  completeExpertBooking,
  processCarePartnerNotifications,
};
