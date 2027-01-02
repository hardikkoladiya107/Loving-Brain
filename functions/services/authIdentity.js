/**
 * Account identity helpers: OTP hashing and resolving one parent profile per email/phone.
 */
const admin = require("firebase-admin");
const {HttpsError} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const helpers = require("./authIdentityHelpers");
const {normalizePhone} = require("./familyAccessHelpers");

const {
  OTP_MAX_ATTEMPTS,
  OTP_TTL_MS,
  OTP_SEND_COOLDOWN_MS,
  getAppReviewConfig,
  normalizeEmail,
  isAppReviewEmail,
  isAppReviewOtp,
  generateOtpCode,
  hashOtp,
  createSalt,
  evaluateOtpAttempt,
} = helpers;

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} email
 * @return {Promise<{uid: string, data: object}|null>}
 */
async function findUserDocByEmail(db, email) {
  const clean = normalizeEmail(email);
  if (!clean) return null;
  const snap = await db.collection("users").where("email", "==", clean).limit(1).get();
  if (!snap.empty) {
    return {uid: snap.docs[0].id, data: snap.docs[0].data() || {}};
  }
  return null;
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} phone
 * @return {Promise<{uid: string, data: object}|null>}
 */
async function findUserDocByPhone(db, phone) {
  const clean = (phone || "").trim();
  if (!clean) return null;
  const snap = await db
      .collection("users")
      .where("phone_number", "==", clean)
      .limit(1)
      .get();
  if (!snap.empty) {
    return {uid: snap.docs[0].id, data: snap.docs[0].data() || {}};
  }
  return null;
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} email
 * @return {Promise<string>}
 */
async function resolveUidForEmail(db, email) {
  const clean = normalizeEmail(email);
  if (!clean) {
    throw new HttpsError("invalid-argument", "Email is required.");
  }

  const existingDoc = await findUserDocByEmail(db, clean);
  if (existingDoc) {
    try {
      await admin.auth().getUser(existingDoc.uid);
      try {
        await admin.auth().updateUser(existingDoc.uid, {
          email: clean,
          emailVerified: true,
        });
      } catch (e) {
        if (e.code !== "auth/email-already-exists") {
          logger.warn("updateUser email attach", {error: String(e)});
        }
      }
      return existingDoc.uid;
    } catch (error) {
      if (error.code !== "auth/user-not-found") {
        throw new HttpsError("internal", "Error resolving existing user.");
      }
      await admin.auth().createUser({
        uid: existingDoc.uid,
        email: clean,
        emailVerified: true,
      });
      return existingDoc.uid;
    }
  }

  try {
    const byEmail = await admin.auth().getUserByEmail(clean);
    return byEmail.uid;
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      throw new HttpsError("internal", "Error authenticating user.");
    }
  }

  const created = await admin.auth().createUser({
    email: clean,
    emailVerified: true,
  });
  return created.uid;
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<{merged: boolean, canonicalUid: string}>}
 */
async function mergeProfileOntoAuthUid(db, params) {
  const {authUid, email, phone} = params;
  const cleanEmail = normalizeEmail(email);
  const cleanPhone = (phone || "").trim();

  let legacy = null;
  if (cleanEmail) legacy = await findUserDocByEmail(db, cleanEmail);
  if (!legacy && cleanPhone) legacy = await findUserDocByPhone(db, cleanPhone);

  if (!legacy || legacy.uid === authUid) {
    return {merged: false, canonicalUid: authUid};
  }

  const legacyUid = legacy.uid;
  const legacyData = legacy.data || {};
  const authRef = db.collection("users").doc(authUid);
  const legacyRef = db.collection("users").doc(legacyUid);
  const authSnap = await authRef.get();
  const authData = authSnap.exists ? authSnap.data() || {} : {};

  // Do not let an empty newly created auth stub overwrite legacy progress.
  const mergedChildren = Array.isArray(legacyData.children) &&
    legacyData.children.length > 0 ?
    legacyData.children :
    (Array.isArray(authData.children) ? authData.children : []);
  const merged = {
    ...authData,
    ...legacyData,
    uid: authUid,
    email: cleanEmail || legacyData.email || authData.email || "",
    phone_number:
      cleanPhone || legacyData.phone_number || authData.phone_number || "",
    is_onboarding_completed: Boolean(
        legacyData.is_onboarding_completed || authData.is_onboarding_completed,
    ),
    streak: Math.max(
        Number(legacyData.streak || 0),
        Number(authData.streak || 0),
    ),
    children: mergedChildren,
    default_child: legacyData.default_child || authData.default_child || null,
    fcm_token: authData.fcm_token || legacyData.fcm_token || "",
  };
  await authRef.set(merged, {merge: true});

  const childIds = new Set();
  if (Array.isArray(legacyData.children)) {
    for (const ref of legacyData.children) {
      if (ref && ref.id) childIds.add(ref.id);
    }
  }
  try {
    const linked = await db
        .collection("children")
        .where("parent_reference_ids", "array-contains", legacyUid)
        .get();
    for (const doc of linked.docs) childIds.add(doc.id);
  } catch (e) {
    logger.warn("merge child query", {error: String(e)});
  }

  for (const childId of childIds) {
    const childRef = db.collection("children").doc(childId);
    const childSnap = await childRef.get();
    if (!childSnap.exists) continue;
    const childData = childSnap.data() || {};
    const parents = Array.isArray(childData.parent_reference_ids) ?
      childData.parent_reference_ids.map(String) :
      [];
    // Replace legacyUid in place so primary parent ordering stays intact.
    const nextParents = [];
    let replaced = false;
    for (const id of parents) {
      const candidate = id === legacyUid ? authUid : id;
      if (id === legacyUid) replaced = true;
      if (!nextParents.includes(candidate)) {
        nextParents.push(candidate);
      }
    }
    if (!replaced && !nextParents.includes(authUid)) {
      nextParents.push(authUid);
    }
    const updates = {parent_reference_ids: nextParents};
    if (childData.primary_parent_uid === legacyUid) {
      updates.primary_parent_uid = authUid;
    }
    await childRef.update(updates);

    try {
      const permLegacyRef = childRef
          .collection("caregiver_permissions")
          .doc(legacyUid);
      const permSnap = await permLegacyRef.get();
      if (permSnap.exists) {
        const permData = permSnap.data() || {};
        await childRef
            .collection("caregiver_permissions")
            .doc(authUid)
            .set(
                {...permData, caregiver_uid: authUid},
                {merge: true},
            );
        await permLegacyRef.delete();
      }
    } catch (e) {
      logger.warn("merge caregiver_permissions", {childId, error: String(e)});
    }
  }

  for (const field of ["from_uid", "to_uid"]) {
    const snap = await db
        .collection("co-parent-invitation")
        .where(field, "==", legacyUid)
        .get();
    for (const doc of snap.docs) {
      await doc.ref.update({[field]: authUid});
    }
  }

  // Migrate user subcollections (including chats inside conversations).
  for (const sub of [
    "conversations",
    "saved_guidance",
    "journals",
    "mood",
    "connect_prompt_history",
    "notifications",
  ]) {
    try {
      const snap = await legacyRef.collection(sub).get();
      for (const doc of snap.docs) {
        const targetDocRef = authRef.collection(sub).doc(doc.id);
        await targetDocRef.set(doc.data() || {}, {merge: true});
        if (sub === "conversations") {
          const chatsSnap = await doc.ref.collection("chats").get();
          for (const chatDoc of chatsSnap.docs) {
            await targetDocRef
                .collection("chats")
                .doc(chatDoc.id)
                .set(chatDoc.data() || {}, {merge: true});
            await chatDoc.ref.delete();
          }
        }
        await doc.ref.delete();
      }
    } catch (e) {
      logger.warn("merge subcollection", {sub, error: String(e)});
    }
  }

  // Migrate Care Partner pass, entitlements, events, and shared events.
  try {
    const legacyPassSnap = await db
        .collection("care_passes")
        .doc(legacyUid)
        .get();
    if (legacyPassSnap.exists) {
      await db
          .collection("care_passes")
          .doc(authUid)
          .set(
              {...(legacyPassSnap.data() || {}), family_id: authUid},
              {merge: true},
          );
      await legacyPassSnap.ref.delete();
    }
  } catch (e) {
    logger.warn("merge care_passes", {error: String(e)});
  }

  for (const [col, field] of [
    ["child_care_events", "family_id"],
    ["clinic_visits", "family_id"],
    ["pre_opd_briefs", "family_id"],
    ["optional_child_vaccines", "family_id"],
    ["expert_bookings", "family_id"],
    ["program_progress", "family_id"],
    ["notification_events", "user_id"],
    ["shared_event", "created_by"],
    ["shared_event", "userId"],
    ["mentorship_requests", "userId"],
    ["mentorship_requests", "parent_id"],
    ["mentorship_waitlist", "userId"],
    ["mentorship_waitlist", "user_id"],
    ["enrolled_programs", "userId"],
    ["post_session_plans", "userId"],
    ["milestones", "logged_by"],
    ["milestones", "userId"],
  ]) {
    try {
      const snap = await db.collection(col).where(field, "==", legacyUid).get();
      for (const doc of snap.docs) {
        await doc.ref.update({[field]: authUid});
      }
    } catch (e) {
      logger.warn("merge collection ref", {col, field, error: String(e)});
    }
  }

  try {
    const entSnap = await db
        .collection("program_entitlements")
        .where("family_id", "==", legacyUid)
        .get();
    for (const doc of entSnap.docs) {
      const d = doc.data() || {};
      const pid = String(d.program_id || "");
      const nextId = pid ? `${authUid}_${pid}` : doc.id;
      await db
          .collection("program_entitlements")
          .doc(nextId)
          .set({...d, family_id: authUid}, {merge: true});
      await doc.ref.delete();
    }
  } catch (e) {
    logger.warn("merge program_entitlements", {error: String(e)});
  }

  try {
    const sharedAssigned = await db
        .collection("shared_event")
        .where("assigned_to", "array-contains", legacyUid)
        .get();
    for (const doc of sharedAssigned.docs) {
      const data = doc.data() || {};
      const nextAssigned = Array.isArray(data.assigned_to) ?
        data.assigned_to.map((u) => (u === legacyUid ? authUid : u)) :
        [authUid];
      await doc.ref.update({assigned_to: [...new Set(nextAssigned)]});
    }
  } catch (e) {
    logger.warn("merge shared_event assigned_to", {error: String(e)});
  }

  await legacyRef.delete();
  try {
    await admin.auth().deleteUser(legacyUid);
  } catch (e) {
    if (e.code !== "auth/user-not-found") {
      logger.warn("legacy auth delete", {error: String(e)});
    }
  }

  return {merged: true, canonicalUid: authUid};
}

/**
 * Attach the signed-in uid to every pending invite for that email or phone.
 * Needed when the invite was created before the invitee had an account.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<number>}
 */
async function backfillInvitationToUid(db, params) {
  const cleanEmail = normalizeEmail(params.email);
  const cleanPhone = normalizePhone(params.phone);
  const uid = params.uid || "";
  if ((!cleanEmail && !cleanPhone) || !uid) return 0;

  const queries = [];
  if (cleanEmail) {
    queries.push(
        db
            .collection("co-parent-invitation")
            .where("to_parent", "==", cleanEmail)
            .where("status", "==", "REQUESTED")
            .get(),
    );
  }
  if (cleanPhone) {
    queries.push(
        db
            .collection("co-parent-invitation")
            .where("to_parent", "==", cleanPhone)
            .where("status", "==", "REQUESTED")
            .get(),
    );
  }

  const snaps = await Promise.all(queries);
  const seen = new Set();
  let count = 0;
  for (const snap of snaps) {
    for (const doc of snap.docs) {
      if (seen.has(doc.id)) continue;
      seen.add(doc.id);
      const data = doc.data() || {};
      if (data.to_uid === uid) continue;
      await doc.ref.update({to_uid: uid});
      count += 1;
    }
  }
  return count;
}

/**
 * Give the App Review account a finished parent profile and one sample child
 * so reviewers open Today instead of onboarding.
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} uid
 * @return {Promise<void>}
 */
async function ensureAppReviewProfile(db, uid) {
  const userRef = db.collection("users").doc(uid);
  const snap = await userRef.get();
  const data = snap.exists ? (snap.data() || {}) : {};
  const children = Array.isArray(data.children) ? data.children : [];
  const ready = data.is_onboarding_completed === true &&
    Boolean(data.parent_name) &&
    (Boolean(data.default_child) || children.length > 0);
  if (ready) return;

  const childRef = db.collection("children").doc();
  const childDob = admin.firestore.Timestamp.fromDate(
      new Date("2024-06-15T00:00:00.000Z"),
  );
  await childRef.set({
    child_name: "Mia",
    child_gender: "Girl",
    child_age: "2 years",
    child_dob: childDob,
    relationship_to_child: "Mother",
    parent_reference_ids: [uid],
    primary_parent_uid: uid,
    concerns: ["Sleep"],
    primary_concern: "Sleep",
    success_goal: "Easier bedtimes",
    usual_wake_time: "7:00 AM",
    usual_bedtime: "7:30 PM",
    usual_naps: "1",
    night_wakings: "1-2",
    difficult_times: ["Bedtime"],
    possible_triggers: ["Tired"],
  });

  const reviewCfg = getAppReviewConfig();
  await userRef.set({
    uid,
    email: reviewCfg.email,
    display_name: "Apple Review",
    parent_name: "Apple Review",
    relationship_to_child: "Mother",
    preferred_language: "English",
    is_onboarding_completed: true,
    is_google_sign_in: false,
    is_apple_in: false,
    is_notification: data.is_notification !== false,
    streak: 0,
    children: admin.firestore.FieldValue.arrayUnion(childRef),
    default_child: childRef,
  }, {merge: true});
}

module.exports = {
  OTP_MAX_ATTEMPTS,
  OTP_TTL_MS,
  OTP_SEND_COOLDOWN_MS,
  getAppReviewConfig,
  normalizeEmail,
  isAppReviewEmail,
  isAppReviewOtp,
  generateOtpCode,
  hashOtp,
  createSalt,
  evaluateOtpAttempt,
  findUserDocByEmail,
  findUserDocByPhone,
  resolveUidForEmail,
  mergeProfileOntoAuthUid,
  backfillInvitationToUid,
  ensureAppReviewProfile,
};
