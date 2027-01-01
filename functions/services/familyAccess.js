/**
 * Pure helpers and Admin-SDK membership operations for co-parent invites
 * and child access. Callables live in familyController.js.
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
const {buildBrevoInvitationBody} = require("../utils/emailTemplate");
const {resolveUserLocale, getPushCopy} = require("../utils/localization");
const {
  normalizeInviteCode,
  isShortPartnerCode,
  generatePartnerInviteCode,
  normalizeEmail,
  normalizePhone,
  isEmailRecipient,
  maskEmail,
  maskRecipient,
  resolvePrimaryParentUid,
  permissionsForRole,
  resolvePermissionsForInvite,
  buildChildrenCsv,
  nextDefaultChild,
  inviteOpenBlockReason,
} = require("./familyAccessHelpers");

const INVITE_COLLECTION = "co-parent-invitation";
const USERS_COLLECTION = "users";
const CHILDREN_COLLECTION = "children";
const SHARED_EVENT_COLLECTION = "shared_event";
const STATUS_REQUESTED = "REQUESTED";
const STATUS_ACCEPTED = "ACCEPTED";
const STATUS_REJECTED = "REJECTED";
const STATUS_CANCELLED = "CANCELLED";
const INVITE_TTL_MS = 14 * 24 * 60 * 60 * 1000;
const SENDER_EMAIL = "hardikkoladiya107@gmail.com";
const SENDER_NAME = "Loving Brain";
const BREVO_API_URL = "https://api.brevo.com/v3/smtp/email";
const INVITE_BASE_URL = "https://www.lovingbrain.com/invite";
const INVITE_LINK_EXPIRED_MESSAGE =
  "This invitation link is invalid or has expired.";

const CHILD_SUBCOLLECTIONS = [
  "sleep_logs",
  "feeding_logs",
  "behaviours",
  "events",
  "states",
  "tantrum_logs",
  "mood_logs",
  "health_logs",
  "milestone_observations",
  "quick_notes",
  "experiments",
  "caregiver_permissions",
];

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} email
 * @return {Promise<{uid: string, data: object}|null>}
 */
async function findUserByEmail(db, email) {
  const clean = normalizeEmail(email);
  if (!clean) return null;
  const snap = await db
      .collection(USERS_COLLECTION)
      .where("email", "==", clean)
      .limit(1)
      .get();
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
async function findUserByPhone(db, phone) {
  const clean = normalizePhone(phone);
  if (!clean) return null;
  const snap = await db
      .collection(USERS_COLLECTION)
      .where("phone_number", "==", clean)
      .limit(1)
      .get();
  if (!snap.empty) {
    return {uid: snap.docs[0].id, data: snap.docs[0].data() || {}};
  }
  const raw = String(phone || "").trim();
  if (raw && raw !== clean) {
    const rawSnap = await db
        .collection(USERS_COLLECTION)
        .where("phone_number", "==", raw)
        .limit(1)
        .get();
    if (!rawSnap.empty) {
      return {uid: rawSnap.docs[0].id, data: rawSnap.docs[0].data() || {}};
    }
  }
  return null;
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} childId
 * @return {Promise<void>}
 */
async function deleteChildSubcollections(db, childId) {
  const childRef = db.collection(CHILDREN_COLLECTION).doc(childId);
  if (typeof db.recursiveDelete === "function" &&
      typeof childRef.listCollections === "function") {
    try {
      const cols = await childRef.listCollections();
      for (const colRef of cols) {
        await db.recursiveDelete(colRef);
      }
    } catch (e) {
      logger.warn("recursive child subcollection cleanup", {
        childId,
        error: String(e),
      });
    }
  } else {
    for (const name of CHILD_SUBCOLLECTIONS) {
      const snap = await childRef.collection(name).get();
      const batchSize = 400;
      let batch = db.batch();
      let count = 0;
      for (const doc of snap.docs) {
        batch.delete(doc.ref);
        count += 1;
        if (count >= batchSize) {
          await batch.commit();
          batch = db.batch();
          count = 0;
        }
      }
      if (count > 0) await batch.commit();
    }
  }
  try {
    await db.collection("energy_bridge").doc(childId).delete();
  } catch (e) {
    logger.warn("energy_bridge delete skipped", {childId, error: String(e)});
  }

  // Delete top-level Care Partner & child-scoped collections linked to childId.
  for (const [col, field] of [
    ["child_care_events", "child_id"],
    ["clinic_visits", "child_id"],
    ["pre_opd_briefs", "child_id"],
    ["optional_child_vaccines", "child_id"],
    ["enrolled_programs", "childId"],
    ["enrolled_programs", "child_id"],
    ["post_session_plans", "childId"],
    ["post_session_plans", "child_id"],
    ["mentorship_requests", "childId"],
    ["mentorship_requests", "child_id"],
    ["mentorship_waitlist", "childId"],
    ["mentorship_waitlist", "child_id"],
    ["milestones", "child_id"],
    ["milestones", "childId"],
  ]) {
    try {
      const snap = await db.collection(col).where(field, "==", childId).get();
      let batch = db.batch();
      let count = 0;
      for (const doc of snap.docs) {
        batch.delete(doc.ref);
        count += 1;
        if (count >= 400) {
          await batch.commit();
          batch = db.batch();
          count = 0;
        }
      }
      if (count > 0) await batch.commit();
    } catch (e) {
      logger.warn("child collection cleanup skipped", {
        col,
        childId,
        error: String(e),
      });
    }
  }
}

/**
 * Deletes invitations referencing a removed child without full-collection scan.
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} childId
 * @param {Array<string>} parentUids
 * @return {Promise<Set<string>>}
 */
async function deleteInvitesForChild(db, childId, parentUids = []) {
  const deleted = new Set();
  try {
    const byArray = await db
        .collection(INVITE_COLLECTION)
        .where("child_ids", "array-contains", childId)
        .get();
    for (const doc of byArray.docs) {
      await doc.ref.delete();
      deleted.add(doc.id);
    }
  } catch (e) {
    logger.warn("invite array cleanup failed", {childId, error: String(e)});
  }

  // Also check legacy invites sent by any linked parent using CSV child list.
  const uniqueParents = [...new Set(parentUids.filter(Boolean))];
  for (let i = 0; i < uniqueParents.length; i += 10) {
    const chunk = uniqueParents.slice(i, i + 10);
    try {
      const bySender = await db
          .collection(INVITE_COLLECTION)
          .where("from_uid", "in", chunk)
          .get();
      for (const doc of bySender.docs) {
        if (deleted.has(doc.id)) continue;
        const data = doc.data() || {};
        const ids = Array.isArray(data.child_ids) ?
          data.child_ids.map(String) :
          String(data.children || "")
              .split(",")
              .map((s) => s.trim())
              .filter(Boolean);
        if (ids.includes(childId)) {
          await doc.ref.delete();
          deleted.add(doc.id);
        }
      }
    } catch (e) {
      logger.warn("invite sender cleanup failed", {childId, error: String(e)});
    }
  }
  return deleted;
}

/**
 * Unlink one caregiver from one child and promote default_child when needed.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<void>}
 */
async function unlinkCaregiverFromChild(db, params) {
  const {childId, targetUid} = params;
  const childRef = db.collection(CHILDREN_COLLECTION).doc(childId);
  const userRef = db.collection(USERS_COLLECTION).doc(targetUid);
  const [childSnap, userSnap] = await Promise.all([
    childRef.get(),
    userRef.get(),
  ]);
  if (!childSnap.exists) {
    throw new HttpsError("not-found", "Child not found.");
  }
  const childData = childSnap.data() || {};
  const primaryUid = resolvePrimaryParentUid(childData);
  if (primaryUid === targetUid) {
    throw new HttpsError(
        "failed-precondition",
        "The primary parent cannot be removed from their own child.",
    );
  }
  const parentIds = Array.isArray(childData.parent_reference_ids) ?
    childData.parent_reference_ids.map(String) :
    [];
  if (!parentIds.includes(targetUid)) {
    throw new HttpsError(
        "failed-precondition",
        "User is not linked to this child.",
    );
  }

  const batch = db.batch();
  batch.update(childRef, {
    parent_reference_ids: admin.firestore.FieldValue.arrayRemove(targetUid),
  });
  batch.delete(childRef.collection("caregiver_permissions").doc(targetUid));

  if (userSnap.exists) {
    const userData = userSnap.data() || {};
    const updates = {
      children: admin.firestore.FieldValue.arrayRemove(childRef),
    };
    const defaultId =
      userData.default_child && userData.default_child.id ?
        userData.default_child.id :
        null;
    if (defaultId === childId) {
      const next = nextDefaultChild(userData, childRef);
      updates.default_child = next || admin.firestore.FieldValue.delete();
    }
    if (
      params.clearPartnerAgainstUid &&
      userData.partner_user_id === params.clearPartnerAgainstUid
    ) {
      updates.partner_user_id = admin.firestore.FieldValue.delete();
    }
    batch.update(userRef, updates);
  }

  await batch.commit();
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<{invitationId: string, emailSent: boolean}>}
 */
async function createCoParentInvitation(db, params) {
  const {
    fromUid,
    toEmail,
    role,
    childIds,
    fromParentName,
    permissions = null,
    language = "",
  } = params;
  const targetIsEmail = isEmailRecipient(toEmail);
  const cleanRecipient = targetIsEmail ?
    normalizeEmail(toEmail) :
    normalizePhone(toEmail);
  const uniqueChildIds = [...new Set((childIds || []).map(String).filter(Boolean))];

  if (!fromUid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  if (!cleanRecipient) {
    throw new HttpsError(
        "invalid-argument",
        "Provide a valid email address or mobile number.",
    );
  }
  if (uniqueChildIds.length === 0) {
    throw new HttpsError("invalid-argument", "Select at least one child.");
  }

  const fromUserSnap = await db.collection(USERS_COLLECTION).doc(fromUid).get();
  if (!fromUserSnap.exists) {
    throw new HttpsError("failed-precondition", "User profile not found.");
  }
  const fromUser = fromUserSnap.data() || {};
  const fromEmail = normalizeEmail(fromUser.email);
  const fromPhone = normalizePhone(fromUser.phone_number);
  if ((targetIsEmail && fromEmail && fromEmail === cleanRecipient) ||
      (!targetIsEmail && fromPhone && fromPhone === cleanRecipient)) {
    throw new HttpsError("invalid-argument", "Cannot invite yourself.");
  }

  const invitee = targetIsEmail ?
    await findUserByEmail(db, cleanRecipient) :
    await findUserByPhone(db, cleanRecipient);

  const childNames = [];
  for (const childId of uniqueChildIds) {
    const childSnap = await db.collection(CHILDREN_COLLECTION).doc(childId).get();
    if (!childSnap.exists) {
      throw new HttpsError("not-found", `Child ${childId} not found.`);
    }
    const childData = childSnap.data() || {};
    const primary = resolvePrimaryParentUid(childData);
    if (primary !== fromUid) {
      throw new HttpsError(
          "permission-denied",
          "Only the primary parent can invite caregivers for this child.",
      );
    }
    const parentIds = Array.isArray(childData.parent_reference_ids) ?
      childData.parent_reference_ids.map(String) :
      [];
    if (invitee && parentIds.includes(invitee.uid)) {
      throw new HttpsError(
          "already-exists",
          "This person is already linked to that child.",
      );
    }
    if (childData.child_name) childNames.push(String(childData.child_name));
  }

  const pendingSnap = await db
      .collection(INVITE_COLLECTION)
      .where("to_parent", "==", cleanRecipient)
      .where("status", "==", STATUS_REQUESTED)
      .get();
  for (const doc of pendingSnap.docs) {
    const data = doc.data() || {};
    const existingIds = Array.isArray(data.child_ids) ?
      data.child_ids.map(String) :
      String(data.children || "")
          .split(",")
          .map((s) => s.trim())
          .filter(Boolean);
    const overlap = uniqueChildIds.some((id) => existingIds.includes(id));
    if (overlap && data.from_uid === fromUid) {
      throw new HttpsError(
          "already-exists",
          "A pending invitation already exists for this recipient and child.",
      );
    }
  }

  const resolvedPermissions = resolvePermissionsForInvite(role, permissions);
  const now = Date.now();
  const invitePayload = {
    from_parent: fromEmail || normalizeEmail(fromUser.parent_email) || fromPhone || "",
    from_uid: fromUid,
    to_parent: cleanRecipient,
    recipient_type: targetIsEmail ? "email" : "phone",
    to_uid: invitee ? invitee.uid : null,
    role: (role || "Co-Parent").trim() || "Co-Parent",
    permissions: resolvedPermissions,
    child_ids: uniqueChildIds,
    children: buildChildrenCsv(uniqueChildIds),
    status: STATUS_REQUESTED,
    created_at: new Date(now).toISOString(),
    expires_at: new Date(now + INVITE_TTL_MS).toISOString(),
    calender_events: true,
  };

  const inviteRef = await db.collection(INVITE_COLLECTION).add(invitePayload);
  const invitationId = inviteRef.id;
  const displayName =
    (fromParentName && String(fromParentName).trim()) ||
    fromUser.parent_name ||
    fromUser.display_name ||
    "A parent";
  const childrenNames =
    childNames.length > 0 ? childNames.join(" & ") : "your child";

  let emailSent = false;
  const invitationLocale =
    (typeof language === "string" && language.trim()) ?
      resolveUserLocale(invitee ? invitee.data : null, language) :
      resolveUserLocale(invitee ? invitee.data : fromUser);
  if (targetIsEmail) {
    const apiKey = process.env.BREVO_API_KEY;
    if (apiKey) {
      try {
        const invitationLink = `${INVITE_BASE_URL}/${invitationId}`;
        const response = await fetch(BREVO_API_URL, {
          method: "POST",
          headers: {
            "api-key": apiKey,
            "Content-Type": "application/json",
            "Accept": "application/json",
          },
          body: JSON.stringify(buildBrevoInvitationBody({
            toEmail: cleanRecipient,
            fromParentName: displayName,
            childrenNames,
            invitationId,
            invitationLink,
            language: invitationLocale,
            sender: {name: SENDER_NAME, email: SENDER_EMAIL},
          })),
        });
        emailSent = response.ok;
        if (!response.ok) {
          const errorText = await response.text();
          logger.error("Brevo invite email failed", {
            status: response.status,
            errorText,
          });
        }
      } catch (error) {
        logger.error("Brevo invite email exception", {error: String(error)});
      }
    } else {
      logger.error("BREVO_API_KEY missing; invitation email not sent.");
    }
  }

  if (invitee) {
    const notifRef = db
        .collection(USERS_COLLECTION)
        .doc(invitee.uid)
        .collection("notifications")
        .doc(invitationId);
    await notifRef.set({
      type: "co_parent_invitation",
      invitation_id: invitationId,
      from_uid: fromUid,
      from_name: displayName,
      child_names: childrenNames,
      status: STATUS_REQUESTED,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      read: false,
    });
    const rawToken = invitee.data.fcm_token;
    const token = typeof rawToken === "string" ? rawToken.trim() : "";
    const decision = evaluateDelivery(
        invitee.data,
        "co_parent_invitation",
        new Date(),
    );
    const userRef = db.collection(USERS_COLLECTION).doc(invitee.uid);
    const claimed = token && decision.allow ?
      await claimDailySlot(userRef, invitee.data, decision) :
      false;
    if (token && decision.allow && claimed) {
      const pushCopy = getPushCopy(
          "co_parent_invitation",
          resolveUserLocale(invitee.data, invitationLocale),
          {fromName: displayName, childrenNames},
      );
      const result = await sendNotification(
          token,
          pushCopy.title,
          pushCopy.body,
          {
            type: "co_parent_invitation",
            invitationId,
          },
      );
      if (!result || result.success === false) {
        await releaseDailySlot(userRef, decision);
      }
    }
  }

  return {
    invitationId,
    emailSent,
    deliveryChannel: targetIsEmail ? "email" : "share_link",
  };
}

/**
 * Resolves an invitation DocumentSnapshot from either its Firestore doc ID or
 * its 6-character uppercase `invite_code`.
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} idOrCode
 * @return {Promise<FirebaseFirestore.DocumentSnapshot|null>}
 */
async function resolveInvitationByIdOrCode(db, idOrCode) {
  const raw = String(idOrCode || "").trim();
  if (!raw) return null;
  if (isShortPartnerCode(raw)) {
    const code = normalizeInviteCode(raw);
    const codeSnap = await db
        .collection(INVITE_COLLECTION)
        .where("invite_code", "==", code)
        .limit(20)
        .get();
    if (!codeSnap.empty) {
      const requestedDoc = codeSnap.docs.find(
          (doc) => (doc.data() || {}).status === STATUS_REQUESTED,
      );
      return requestedDoc || codeSnap.docs[0];
    }
  }
  const directSnap = await db.collection(INVITE_COLLECTION).doc(raw).get();
  if (directSnap.exists) {
    return directSnap;
  }
  return null;
}

/**
 * Generates or reuses an active 6-character Partner Share Code invite so a
 * parent can copy/share it via WhatsApp/SMS without typing partner email/phone.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function createOrReusePartnerInviteCode(db, params) {
  const {
    fromUid,
    role = "Partner",
    childIds = [],
    fromParentName = "",
    permissions = null,
    forceNew = false,
  } = params;
  const uniqueChildIds = [...new Set(
      (childIds || []).map((id) => String(id || "").trim()).filter(Boolean),
  )];
  if (!fromUid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  if (uniqueChildIds.length === 0) {
    throw new HttpsError("invalid-argument", "Select at least one child.");
  }

  const fromUserSnap = await db.collection(USERS_COLLECTION).doc(fromUid).get();
  if (!fromUserSnap.exists) {
    throw new HttpsError("failed-precondition", "User profile not found.");
  }
  const fromUser = fromUserSnap.data() || {};
  const fromEmail = normalizeEmail(fromUser.email);
  const fromPhone = normalizePhone(fromUser.phone_number);

  const childNames = [];
  for (const childId of uniqueChildIds) {
    const childSnap = await db.collection(CHILDREN_COLLECTION).doc(childId).get();
    if (!childSnap.exists) {
      throw new HttpsError("not-found", `Child ${childId} not found.`);
    }
    const childData = childSnap.data() || {};
    if (resolvePrimaryParentUid(childData) !== fromUid) {
      throw new HttpsError(
          "permission-denied",
          "Only the primary parent can create a partner code for this child.",
      );
    }
    if (childData.child_name) childNames.push(String(childData.child_name));
  }

  const resolvedPermissions = resolvePermissionsForInvite(role, permissions);
  const cleanRole = (role || "Partner").trim() || "Partner";
  const now = Date.now();
  const targetSorted = [...uniqueChildIds].sort().join(",");

  const pendingSenderSnap = await db
      .collection(INVITE_COLLECTION)
      .where("from_uid", "==", fromUid)
      .where("status", "==", STATUS_REQUESTED)
      .get();

  let reusableDoc = null;
  for (const doc of pendingSenderSnap.docs) {
    const data = doc.data() || {};
    if (data.invite_mode !== "share_code" || !data.invite_code) continue;
    const docChildIds = Array.isArray(data.child_ids) ?
      data.child_ids.map(String) :
      [];
    if ([...docChildIds].sort().join(",") !== targetSorted) continue;
    if (forceNew) {
      await doc.ref.update({
        status: STATUS_CANCELLED,
        cancelled_at: new Date(now).toISOString(),
      });
      continue;
    }
    if (!inviteOpenBlockReason(data, now)) {
      reusableDoc = doc;
      break;
    }
  }

  if (reusableDoc) {
    const existingData = reusableDoc.data() || {};
    const existingExpiryMs = Date.parse(existingData.expires_at || "");
    const expiresAt =
      !Number.isNaN(existingExpiryMs) && existingExpiryMs - now > 24 * 60 * 60 * 1000 ?
        existingData.expires_at :
        new Date(now + 7 * 24 * 60 * 60 * 1000).toISOString();
    await reusableDoc.ref.update({
      role: cleanRole,
      permissions: resolvedPermissions,
      expires_at: expiresAt,
      updated_at: new Date(now).toISOString(),
    });
    return {
      invitationId: reusableDoc.id,
      inviteCode: String(existingData.invite_code),
      role: cleanRole,
      permissions: resolvedPermissions,
      expiresAt,
      childNames,
      reused: true,
    };
  }

  let inviteCode = "";
  for (let attempt = 0; attempt < 8; attempt++) {
    const candidate = generatePartnerInviteCode(6);
    const collisionSnap = await db
        .collection(INVITE_COLLECTION)
        .where("invite_code", "==", candidate)
        .limit(20)
        .get();
    const hasOpenCollision = collisionSnap.docs.some(
        (doc) => (doc.data() || {}).status === STATUS_REQUESTED,
    );
    if (!hasOpenCollision) {
      inviteCode = candidate;
      break;
    }
  }
  if (!inviteCode) {
    inviteCode = generatePartnerInviteCode(8);
  }

  const expiresAt = new Date(now + 7 * 24 * 60 * 60 * 1000).toISOString();
  const displayName =
    (fromParentName && String(fromParentName).trim()) ||
    fromUser.parent_name ||
    fromUser.display_name ||
    "A parent";
  const inviteRef = await db.collection(INVITE_COLLECTION).add({
    from_parent: fromEmail || normalizeEmail(fromUser.parent_email) || fromPhone || displayName,
    from_uid: fromUid,
    to_parent: "",
    recipient_type: "share_code",
    invite_mode: "share_code",
    invite_code: inviteCode,
    to_uid: null,
    role: cleanRole,
    permissions: resolvedPermissions,
    child_ids: uniqueChildIds,
    children: buildChildrenCsv(uniqueChildIds),
    status: STATUS_REQUESTED,
    created_at: new Date(now).toISOString(),
    expires_at: expiresAt,
    calender_events: true,
  });

  return {
    invitationId: inviteRef.id,
    inviteCode,
    role: cleanRole,
    permissions: resolvedPermissions,
    expiresAt,
    childNames,
    reused: false,
  };
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} invitationId
 * @param {string|null} requesterUid
 * @return {Promise<object>}
 */
async function getInvitationPreview(db, invitationId, requesterUid) {
  if (!invitationId) {
    throw new HttpsError("invalid-argument", "invitationId is required.");
  }
  const snap = await resolveInvitationByIdOrCode(db, invitationId);
  if (!snap || !snap.exists) {
    throw new HttpsError("not-found", "Invitation not found.");
  }
  const resolvedId = snap.id;
  const data = snap.data() || {};
  if (inviteOpenBlockReason(data)) {
    throw new HttpsError("failed-precondition", INVITE_LINK_EXPIRED_MESSAGE);
  }
  let inviterName = "A parent";
  if (data.from_uid) {
    const fromSnap = await db.collection(USERS_COLLECTION).doc(data.from_uid).get();
    if (fromSnap.exists) {
      const fromData = fromSnap.data() || {};
      inviterName =
        fromData.parent_name || fromData.display_name || inviterName;
    }
  }
  const childIds = Array.isArray(data.child_ids) ?
    data.child_ids.map(String) :
    String(data.children || "")
        .split(",")
        .map((s) => s.trim())
        .filter(Boolean);
  const childNames = [];
  for (const childId of childIds) {
    const childSnap = await db.collection(CHILDREN_COLLECTION).doc(childId).get();
    if (childSnap.exists) {
      const name = (childSnap.data() || {}).child_name;
      if (name) childNames.push(String(name));
    }
  }
  const isShareCode =
    data.invite_mode === "share_code" || !String(data.to_parent || "").trim();
  const preview = {
    invitationId: resolvedId,
    inviteCode: data.invite_code || null,
    inviteMode: data.invite_mode || (isShareCode ? "share_code" : "targeted"),
    status: data.status || "",
    expiresAt: data.expires_at || null,
    fromParentName: requesterUid ? inviterName : "A parent",
    childNames: requesterUid ? childNames : [],
    invitedEmailMasked: isShareCode && data.invite_code ?
      `Partner code ${data.invite_code}` :
      maskRecipient(data.to_parent),
    recipientType:
      data.recipient_type ||
      (isShareCode ? "share_code" : (isEmailRecipient(data.to_parent) ? "email" : "phone")),
    role: data.role || "Co-Parent",
  };
  if (requesterUid) {
    preview.toParent = data.to_parent || "";
    if (requesterUid === data.from_uid || requesterUid === data.to_uid) {
      preview.childIds = childIds;
    }
  }
  return preview;
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function acceptInvitation(db, params) {
  const {invitationId: rawIdOrCode, uid, userEmail, userPhone} = params;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  if (!rawIdOrCode) {
    throw new HttpsError("invalid-argument", "invitationId is required.");
  }

  const inviteSnap = await resolveInvitationByIdOrCode(db, rawIdOrCode);
  if (!inviteSnap || !inviteSnap.exists) {
    throw new HttpsError("not-found", "Invitation not found.");
  }
  const inviteRef = inviteSnap.ref;
  const invitationId = inviteSnap.id;
  const invite = inviteSnap.data() || {};
  if (invite.from_uid && invite.from_uid === uid) {
    throw new HttpsError(
        "invalid-argument",
        "You cannot accept your own invitation code.",
    );
  }
  if (invite.status === STATUS_ACCEPTED) {
    if (
      invite.accepted_by_uid === uid ||
      (invite.to_uid && invite.to_uid === uid)
    ) {
      return {status: STATUS_ACCEPTED, invitationId};
    }
  }
  if (inviteOpenBlockReason(invite)) {
    throw new HttpsError("failed-precondition", INVITE_LINK_EXPIRED_MESSAGE);
  }

  const isShareCodeInvite =
    invite.invite_mode === "share_code" ||
    !String(invite.to_parent || "").trim();
  const inviteIsEmail = !isShareCodeInvite && isEmailRecipient(invite.to_parent);
  const invitedEmail = inviteIsEmail ? normalizeEmail(invite.to_parent) : "";
  const loggedEmail = normalizeEmail(userEmail);
  const invitedPhone =
    !isShareCodeInvite && !inviteIsEmail ? normalizePhone(invite.to_parent) : "";
  const loggedPhone = normalizePhone(userPhone);
  const emailMatch = invitedEmail && loggedEmail && invitedEmail === loggedEmail;
  const phoneMatch = invitedPhone && loggedPhone && invitedPhone === loggedPhone;
  const uidMatch = invite.to_uid && invite.to_uid === uid;
  if (!isShareCodeInvite && !emailMatch && !phoneMatch && !uidMatch) {
    throw new HttpsError(
        "permission-denied",
        "This invitation is not for your account.",
    );
  }

  const childIds = Array.isArray(invite.child_ids) ?
    invite.child_ids.map(String) :
    String(invite.children || "")
        .split(",")
        .map((s) => s.trim())
        .filter(Boolean);
  if (childIds.length === 0) {
    throw new HttpsError("failed-precondition", "Invitation has no children.");
  }

  const userRef = db.collection(USERS_COLLECTION).doc(uid);
  const userSnap = await userRef.get();
  const userData = userSnap.exists ? userSnap.data() || {} : {};
  const hasDefault =
    userData.default_child != null &&
    (userData.default_child.id || String(userData.default_child).length > 0);

  const inviterUid = invite.from_uid || null;
  const rolePerms = resolvePermissionsForInvite(invite.role, invite.permissions);
  const resolvedCaregiverEmail =
    loggedEmail || invitedEmail || normalizeEmail(userData.email) || "";
  const resolvedCaregiverPhone =
    loggedPhone || invitedPhone || normalizePhone(userData.phone_number) || "";
  const batch = db.batch();
  const childRefs = [];

  for (const childId of childIds) {
    const childRef = db.collection(CHILDREN_COLLECTION).doc(childId);
    const childSnap = await childRef.get();
    if (!childSnap.exists) {
      throw new HttpsError("not-found", `Child ${childId} not found.`);
    }
    const childData = childSnap.data() || {};
    const primary = resolvePrimaryParentUid(childData);
    const updates = {
      parent_reference_ids: admin.firestore.FieldValue.arrayUnion(uid),
    };
    if (!childData.primary_parent_uid && primary) {
      updates.primary_parent_uid = primary;
    }
    batch.update(childRef, updates);
    batch.set(
        childRef.collection("caregiver_permissions").doc(uid),
        {
          ...rolePerms,
          caregiver_uid: uid,
          caregiver_email: resolvedCaregiverEmail,
          caregiver_phone: resolvedCaregiverPhone,
          name: userData.parent_name || userData.display_name || "",
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
    );
    if (invite.to_parent && String(invite.to_parent) !== uid) {
      batch.delete(
          childRef
              .collection("caregiver_permissions")
              .doc(String(invite.to_parent)),
      );
    }
    childRefs.push(childRef);
  }

  const userUpdates = {
    children: admin.firestore.FieldValue.arrayUnion(...childRefs),
  };
  if (resolvedCaregiverEmail) {
    userUpdates.email = resolvedCaregiverEmail;
  }
  if (resolvedCaregiverPhone) {
    userUpdates.phone_number = resolvedCaregiverPhone;
  }
  if (!hasDefault && childRefs.length > 0) {
    userUpdates.default_child = childRefs[0];
  }
  if (inviterUid) {
    userUpdates.linked_user_ids = admin.firestore.FieldValue.arrayUnion(inviterUid);
  }
  batch.set(userRef, userUpdates, {merge: true});

  if (inviterUid) {
    const inviterRef = db.collection(USERS_COLLECTION).doc(inviterUid);
    batch.set(
        inviterRef,
        {linked_user_ids: admin.firestore.FieldValue.arrayUnion(uid)},
        {merge: true},
    );
  }

  batch.update(inviteRef, {
    status: STATUS_ACCEPTED,
    accepted_by_uid: uid,
    accepted_at: new Date().toISOString(),
    to_uid: uid,
  });

  if (invite.to_uid || uid) {
    const notifUid = invite.to_uid || uid;
    const notifRef = db
        .collection(USERS_COLLECTION)
        .doc(notifUid)
        .collection("notifications")
        .doc(invitationId);
    batch.set(notifRef, {status: STATUS_ACCEPTED, read: true}, {merge: true});
  }

  await batch.commit();
  return {status: STATUS_ACCEPTED, invitationId, childIds};
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function rejectInvitation(db, params) {
  const {invitationId: rawIdOrCode, uid, userEmail, userPhone} = params;
  const snap = await resolveInvitationByIdOrCode(db, rawIdOrCode);
  if (!snap || !snap.exists) {
    throw new HttpsError("not-found", "Invitation not found.");
  }
  const inviteRef = snap.ref;
  const invitationId = snap.id;
  const invite = snap.data() || {};
  if (inviteOpenBlockReason(invite)) {
    throw new HttpsError("failed-precondition", INVITE_LINK_EXPIRED_MESSAGE);
  }
  const isShareCodeInvite =
    invite.invite_mode === "share_code" ||
    !String(invite.to_parent || "").trim();
  if (isShareCodeInvite) {
    // Do not let an external user burn an active share code just by declining preview.
    return {status: "DECLINED", invitationId};
  }
  const inviteIsEmail = isEmailRecipient(invite.to_parent);
  const invitedEmail = inviteIsEmail ? normalizeEmail(invite.to_parent) : "";
  const loggedEmail = normalizeEmail(userEmail);
  const invitedPhone = !inviteIsEmail ? normalizePhone(invite.to_parent) : "";
  const loggedPhone = normalizePhone(userPhone);
  const allowed =
    (invite.to_uid && invite.to_uid === uid) ||
    (invitedEmail && loggedEmail && invitedEmail === loggedEmail) ||
    (invitedPhone && loggedPhone && invitedPhone === loggedPhone);
  if (!allowed) {
    throw new HttpsError("permission-denied", "Not allowed to reject this invite.");
  }
  await inviteRef.update({
    status: STATUS_REJECTED,
    rejected_by_uid: uid,
    rejected_at: new Date().toISOString(),
  });
  if (invite.to_uid || uid) {
    await db
        .collection(USERS_COLLECTION)
        .doc(invite.to_uid || uid)
        .collection("notifications")
        .doc(invitationId)
        .set({status: STATUS_REJECTED, read: true}, {merge: true});
  }
  return {status: STATUS_REJECTED, invitationId};
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function cancelInvitation(db, params) {
  const {invitationId, uid} = params;
  const inviteRef = db.collection(INVITE_COLLECTION).doc(invitationId);
  const snap = await inviteRef.get();
  if (!snap.exists) throw new HttpsError("not-found", "Invitation not found.");
  const invite = snap.data() || {};
  if (invite.from_uid !== uid) {
    throw new HttpsError("permission-denied", "Only the inviter can cancel.");
  }
  if (invite.status !== STATUS_REQUESTED) {
    throw new HttpsError("failed-precondition", "Invitation is not pending.");
  }
  await inviteRef.update({
    status: STATUS_CANCELLED,
    cancelled_at: new Date().toISOString(),
  });
  if (invite.to_uid) {
    await db
        .collection(USERS_COLLECTION)
        .doc(invite.to_uid)
        .collection("notifications")
        .doc(invitationId)
        .set({status: STATUS_CANCELLED, read: true}, {merge: true});
  }
  return {status: STATUS_CANCELLED, invitationId};
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function revokeCaregiver(db, params) {
  const {childId, targetUid, callerUid} = params;
  if (!childId || !targetUid || !callerUid) {
    throw new HttpsError("invalid-argument", "childId and targetUid are required.");
  }
  const childSnap = await db.collection(CHILDREN_COLLECTION).doc(childId).get();
  if (!childSnap.exists) throw new HttpsError("not-found", "Child not found.");
  const childData = childSnap.data() || {};
  const primary = resolvePrimaryParentUid(childData);
  if (primary !== callerUid) {
    throw new HttpsError(
        "permission-denied",
        "Only the primary parent can revoke access.",
    );
  }
  if (targetUid === primary) {
    throw new HttpsError(
        "failed-precondition",
        "Cannot revoke the primary parent's access.",
    );
  }
  await unlinkCaregiverFromChild(db, {
    childId,
    targetUid,
    clearPartnerAgainstUid: callerUid,
  });
  // Also clear partner on primary if it pointed at target
  const primaryRef = db.collection(USERS_COLLECTION).doc(callerUid);
  const primarySnap = await primaryRef.get();
  if (primarySnap.exists) {
    const data = primarySnap.data() || {};
    if (data.partner_user_id === targetUid) {
      await primaryRef.update({
        partner_user_id: admin.firestore.FieldValue.delete(),
      });
    }
  }
  return {success: true, childId, targetUid};
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function leaveChild(db, params) {
  const {childId, callerUid} = params;
  if (!childId || !callerUid) {
    throw new HttpsError("invalid-argument", "childId is required.");
  }
  const childSnap = await db.collection(CHILDREN_COLLECTION).doc(childId).get();
  if (!childSnap.exists) throw new HttpsError("not-found", "Child not found.");
  const childData = childSnap.data() || {};
  const primary = resolvePrimaryParentUid(childData);
  if (primary === callerUid) {
    throw new HttpsError(
        "failed-precondition",
        "The primary parent cannot leave their own child profile.",
    );
  }
  await unlinkCaregiverFromChild(db, {
    childId,
    targetUid: callerUid,
    clearPartnerAgainstUid: primary,
  });
  if (primary) {
    const primaryRef = db.collection(USERS_COLLECTION).doc(primary);
    const primarySnap = await primaryRef.get();
    if (primarySnap.exists) {
      const data = primarySnap.data() || {};
      if (data.partner_user_id === callerUid) {
        await primaryRef.update({
          partner_user_id: admin.firestore.FieldValue.delete(),
        });
      }
    }
  }
  return {success: true, childId};
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} childId
 * @return {Promise<void>}
 */
async function deleteSharedEventsForChild(db, childId) {
  for (const field of ["child_id", "childId"]) {
    try {
      const snap = await db
          .collection(SHARED_EVENT_COLLECTION)
          .where(field, "==", childId)
          .get();
      for (const doc of snap.docs) {
        await doc.ref.delete();
      }
    } catch (e) {
      logger.warn("shared event cleanup", {field, childId, error: String(e)});
    }
  }
}

/**
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function removeChild(db, params) {
  const {childId, callerUid} = params;
  if (!childId || !callerUid) {
    throw new HttpsError("invalid-argument", "childId is required.");
  }
  const childRef = db.collection(CHILDREN_COLLECTION).doc(childId);
  const childSnap = await childRef.get();
  if (!childSnap.exists) throw new HttpsError("not-found", "Child not found.");
  const childData = childSnap.data() || {};
  const primary = resolvePrimaryParentUid(childData);
  if (primary !== callerUid) {
    throw new HttpsError(
        "permission-denied",
        "Only the primary parent can remove this child.",
    );
  }
  const parentIds = Array.isArray(childData.parent_reference_ids) ?
    childData.parent_reference_ids.map(String) :
    [];

  await deleteChildSubcollections(db, childId);
  await deleteSharedEventsForChild(db, childId);

  for (const parentUid of parentIds) {
    const userRef = db.collection(USERS_COLLECTION).doc(parentUid);
    const userSnap = await userRef.get();
    if (!userSnap.exists) continue;
    const userData = userSnap.data() || {};
    const updates = {
      children: admin.firestore.FieldValue.arrayRemove(childRef),
    };
    const defaultId =
      userData.default_child && userData.default_child.id ?
        userData.default_child.id :
        null;
    if (defaultId === childId) {
      const next = nextDefaultChild(userData, childRef);
      updates.default_child = next || admin.firestore.FieldValue.delete();
    }
    await userRef.update(updates);
  }

  // Delete invites that reference this child (indexed queries only).
  await deleteInvitesForChild(db, childId, parentIds);

  await childRef.delete();
  return {success: true, childId};
}

/**
 * Permanently deletes a user account and all associated Firestore documents,
 * owned children and child subcollections, invitations, Storage uploads, and
 * Firebase Auth credentials.
 * @param {FirebaseFirestore.Firestore} db
 * @param {string} uid
 * @param {object=} opts
 * @return {Promise<object>}
 */
async function deleteMyAccount(db, uid, opts = {}) {
  const cleanUid = String(uid || "").trim();
  if (!cleanUid) throw new HttpsError("unauthenticated", "Sign in required.");
  const {blockIfAdmin = false} = opts || {};

  if (blockIfAdmin) {
    const adminDoc = await db.collection("admins").doc(cleanUid).get();
    if (adminDoc.exists) {
      throw new HttpsError(
          "permission-denied",
          "Protected admin accounts cannot be deleted.",
      );
    }
  }

  const userRef = db.collection(USERS_COLLECTION).doc(cleanUid);
  const userSnap = await userRef.get();
  const userData = userSnap.exists ? userSnap.data() || {} : {};
  let authEmail = "";
  try {
    const authRec = await admin.auth().getUser(cleanUid);
    authEmail = normalizeEmail(authRec && authRec.email);
  } catch (_) {
    // Auth record may already be deleted.
  }
  const email = normalizeEmail(userData.email) || authEmail;
  const phone = normalizePhone(userData.phone_number);

  const childIds = new Set();
  if (Array.isArray(userData.children)) {
    for (const ref of userData.children) {
      if (ref && ref.id) childIds.add(ref.id);
    }
  }
  try {
    const linked = await db
        .collection(CHILDREN_COLLECTION)
        .where("parent_reference_ids", "array-contains", cleanUid)
        .get();
    for (const doc of linked.docs) childIds.add(doc.id);
  } catch (e) {
    logger.warn("child query during delete", {error: String(e)});
  }

  const deletedChildIds = [];
  for (const childId of childIds) {
    const childRef = db.collection(CHILDREN_COLLECTION).doc(childId);
    const childSnap = await childRef.get();
    if (!childSnap.exists) continue;
    const childData = childSnap.data() || {};
    const primary = resolvePrimaryParentUid(childData);
    const parentIds = Array.isArray(childData.parent_reference_ids) ?
      childData.parent_reference_ids.map(String) :
      [];
    const remainingParents = parentIds.filter((id) => id && id !== cleanUid);
    if (primary === cleanUid || remainingParents.length === 0) {
      await deleteChildSubcollections(db, childId);
      await deleteSharedEventsForChild(db, childId);
      for (const parentUid of parentIds) {
        if (parentUid === cleanUid) continue;
        const otherRef = db.collection(USERS_COLLECTION).doc(parentUid);
        const otherSnap = await otherRef.get();
        if (!otherSnap.exists) continue;
        const otherData = otherSnap.data() || {};
        const updates = {
          children: admin.firestore.FieldValue.arrayRemove(childRef),
        };
        if (otherData.default_child && otherData.default_child.id === childId) {
          const next = nextDefaultChild(otherData, childRef);
          updates.default_child = next || admin.firestore.FieldValue.delete();
        }
        if (otherData.partner_user_id === cleanUid) {
          updates.partner_user_id = admin.firestore.FieldValue.delete();
        }
        await otherRef.update(updates);
      }
      await childRef.delete();
      deletedChildIds.push(childId);
    } else {
      await childRef.update({
        parent_reference_ids: admin.firestore.FieldValue.arrayRemove(cleanUid),
      });
      try {
        await childRef.collection("caregiver_permissions").doc(cleanUid).delete();
      } catch (_) {
        // ignore
      }
      if (primary) {
        const primaryRef = db.collection(USERS_COLLECTION).doc(primary);
        const primarySnap = await primaryRef.get();
        if (primarySnap.exists) {
          const pdata = primarySnap.data() || {};
          if (pdata.partner_user_id === cleanUid) {
            await primaryRef.update({
              partner_user_id: admin.firestore.FieldValue.delete(),
            });
          }
        }
      }
    }
  }

  // Delete invitations by uid, email, and phone
  const inviteQueries = [];
  inviteQueries.push(
      db.collection(INVITE_COLLECTION).where("from_uid", "==", cleanUid).get(),
  );
  inviteQueries.push(
      db.collection(INVITE_COLLECTION).where("to_uid", "==", cleanUid).get(),
  );
  if (email) {
    inviteQueries.push(
        db.collection(INVITE_COLLECTION).where("from_parent", "==", email).get(),
    );
    inviteQueries.push(
        db.collection(INVITE_COLLECTION).where("to_parent", "==", email).get(),
    );
  }
  if (phone) {
    inviteQueries.push(
        db.collection(INVITE_COLLECTION).where("from_parent", "==", phone).get(),
    );
    inviteQueries.push(
        db.collection(INVITE_COLLECTION).where("to_parent", "==", phone).get(),
    );
  }
  const inviteResults = await Promise.all(inviteQueries);
  const deletedInviteIds = new Set();
  for (const snap of inviteResults) {
    for (const doc of snap.docs) {
      if (!deletedInviteIds.has(doc.id)) {
        await doc.ref.delete();
        deletedInviteIds.add(doc.id);
      }
    }
  }
  for (const childId of deletedChildIds) {
    await deleteInvitesForChild(db, childId, [cleanUid]);
  }

  // Clear UID from linked_user_ids and partner_user_id on connected profiles.
  try {
    const [linkedUsersSnap, partnerUsersSnap] = await Promise.all([
      db
          .collection(USERS_COLLECTION)
          .where("linked_user_ids", "array-contains", cleanUid)
          .get(),
      db
          .collection(USERS_COLLECTION)
          .where("partner_user_id", "==", cleanUid)
          .get(),
    ]);
    for (const doc of linkedUsersSnap.docs) {
      await doc.ref.update({
        linked_user_ids: admin.firestore.FieldValue.arrayRemove(cleanUid),
      });
    }
    for (const doc of partnerUsersSnap.docs) {
      if (doc.id === cleanUid) continue;
      await doc.ref.update({
        partner_user_id: admin.firestore.FieldValue.delete(),
      });
    }
  } catch (e) {
    logger.warn("linked_user_ids cleanup", {uid: cleanUid, error: String(e)});
  }

  // Delete Care Partner, mentorship, analytics, OTP, and milestone documents owned by user.
  try {
    await db.collection("care_passes").doc(cleanUid).delete();
  } catch (e) {
    logger.warn("care_passes cleanup", {uid: cleanUid, error: String(e)});
  }
  if (email) {
    try {
      await db.collection("otps").doc(email).delete();
    } catch (e) {
      logger.warn("otps cleanup", {uid: cleanUid, error: String(e)});
    }
  }
  for (const [col, field] of [
    ["program_entitlements", "family_id"],
    ["program_progress", "family_id"],
    ["child_care_events", "family_id"],
    ["clinic_visits", "family_id"],
    ["pre_opd_briefs", "family_id"],
    ["optional_child_vaccines", "family_id"],
    ["expert_bookings", "family_id"],
    ["payment_orders", "family_id"],
    ["payment_receipts", "family_id"],
    ["expert_questions", "uid"],
    ["expert_questions", "user_id"],
    ["pilot_satisfaction_responses", "family_id"],
    ["pilot_satisfaction_responses", "user_id"],
    ["safety_privacy_incidents", "family_id"],
    ["safety_privacy_incidents", "user_id"],
    ["analytics_events", "user_id"],
    ["analytics_events", "family_id"],
    ["notification_events", "user_id"],
    ["notification_events", "family_id"],
    ["mentorship_requests", "userId"],
    ["mentorship_requests", "parent_id"],
    ["mentorship_waitlist", "userId"],
    ["mentorship_waitlist", "user_id"],
    ["enrolled_programs", "userId"],
    ["enrolled_programs", "family_id"],
    ["post_session_plans", "userId"],
    ["post_session_plans", "user_id"],
    ["milestones", "userId"],
    ["milestones", "logged_by"],
  ]) {
    try {
      const snap = await db.collection(col).where(field, "==", cleanUid).get();
      for (const doc of snap.docs) await doc.ref.delete();
    } catch (e) {
      logger.warn("user collection cleanup", {col, field, error: String(e)});
    }
  }

  // Best-effort Firebase Storage cleanup for user uploads.
  for (const prefix of [
    `users/${cleanUid}/`,
    `brainy/${cleanUid}/`,
    `uploads/${cleanUid}/`,
    `profile-images/${cleanUid}/`,
    `essential-documents/${cleanUid}/`,
    `ai-chat-images/${cleanUid}/`,
    `ai-chat-audio/${cleanUid}/`,
    `shared-event-documents/${cleanUid}/`,
  ]) {
    try {
      await admin.storage().bucket().deleteFiles({prefix});
    } catch (_) {
      // ignore if bucket unconfigured or no matching objects
    }
  }

  // Shared events by user
  for (const field of ["created_by", "userId"]) {
    try {
      const snap = await db
          .collection(SHARED_EVENT_COLLECTION)
          .where(field, "==", cleanUid)
          .get();
      for (const doc of snap.docs) await doc.ref.delete();
    } catch (e) {
      logger.warn("shared event user cleanup", {field, error: String(e)});
    }
  }

  // User subcollections (recursiveDelete removes phantom parents like conversations/{id}/chats).
  if (typeof db.recursiveDelete === "function") {
    try {
      await db.recursiveDelete(userRef);
    } catch (e) {
      logger.warn("user recursiveDelete cleanup", {uid: cleanUid, error: String(e)});
    }
  } else {
    for (const name of [
      "conversations",
      "saved_guidance",
      "journals",
      "mood",
      "connect_prompt_history",
      "notifications",
      "brainy_quota",
    ]) {
      try {
        const snap = await userRef.collection(name).get();
        for (const doc of snap.docs) {
          if (name === "conversations") {
            const chats = await doc.ref.collection("chats").get();
            for (const chat of chats.docs) await chat.ref.delete();
          }
          await doc.ref.delete();
        }
      } catch (e) {
        logger.warn("user subcollection cleanup", {name, error: String(e)});
      }
    }
    if (userSnap.exists) {
      await userRef.delete();
    }
  }

  try {
    await admin.auth().deleteUser(cleanUid);
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      throw new HttpsError(
          "internal",
          error.message || "Failed to delete auth user.",
      );
    }
  }

  return {success: true, deletedUid: cleanUid, deletedChildIds};
}

/**
 * Transfers active-logger ownership between linked co-parents via Admin SDK
 * because partner_user_id and is_active_logger are server-protected fields.
 * @param {FirebaseFirestore.Firestore} db
 * @param {object} params
 * @return {Promise<object>}
 */
async function transferActiveLogger(db, {callerUid, partnerUid}) {
  const fromUid = String(callerUid || "").trim();
  const toUid = String(partnerUid || "").trim();
  if (!fromUid || !toUid || fromUid === toUid) {
    throw new HttpsError(
        "invalid-argument",
        "A valid linked partner UID is required.",
    );
  }

  const fromRef = db.collection(USERS_COLLECTION).doc(fromUid);
  const toRef = db.collection(USERS_COLLECTION).doc(toUid);
  const [fromSnap, toSnap, sharedChildrenSnap] = await Promise.all([
    fromRef.get(),
    toRef.get(),
    db
        .collection(CHILDREN_COLLECTION)
        .where("parent_reference_ids", "array-contains", fromUid)
        .get(),
  ]);

  if (!fromSnap.exists || !toSnap.exists) {
    throw new HttpsError("not-found", "User profile not found.");
  }

  const fromData = fromSnap.data() || {};
  const toData = toSnap.data() || {};
  const fromLinked = Array.isArray(fromData.linked_user_ids) ?
    fromData.linked_user_ids :
    [];
  const toLinked = Array.isArray(toData.linked_user_ids) ?
    toData.linked_user_ids :
    [];
  const shareChild = sharedChildrenSnap.docs.some((doc) => {
    const refs = (doc.data() || {}).parent_reference_ids;
    return Array.isArray(refs) && refs.includes(toUid);
  });
  const isLinked =
    fromData.partner_user_id === toUid ||
    toData.partner_user_id === fromUid ||
    fromLinked.includes(toUid) ||
    toLinked.includes(fromUid) ||
    shareChild;

  if (!isLinked) {
    throw new HttpsError(
        "permission-denied",
        "Partner is not linked to your family.",
    );
  }

  const batch = db.batch();
  batch.set(
      fromRef,
      {is_active_logger: false, partner_user_id: toUid},
      {merge: true},
  );
  batch.set(
      toRef,
      {is_active_logger: true, partner_user_id: fromUid},
      {merge: true},
  );
  await batch.commit();

  return {success: true, activeLoggerUid: toUid};
}

module.exports = {
  normalizeInviteCode,
  isShortPartnerCode,
  generatePartnerInviteCode,
  normalizeEmail,
  normalizePhone,
  isEmailRecipient,
  maskEmail,
  maskRecipient,
  resolvePrimaryParentUid,
  permissionsForRole,
  resolvePermissionsForInvite,
  buildChildrenCsv,
  findUserByEmail,
  findUserByPhone,
  nextDefaultChild,
  unlinkCaregiverFromChild,
  createCoParentInvitation,
  createOrReusePartnerInviteCode,
  resolveInvitationByIdOrCode,
  getInvitationPreview,
  acceptInvitation,
  rejectInvitation,
  cancelInvitation,
  revokeCaregiver,
  leaveChild,
  removeChild,
  deleteMyAccount,
  transferActiveLogger,
  STATUS_REQUESTED,
  STATUS_ACCEPTED,
  STATUS_REJECTED,
  STATUS_CANCELLED,
};
