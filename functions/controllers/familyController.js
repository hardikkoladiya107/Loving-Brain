/**
 * Callable Cloud Functions for co-parent invites and child membership.
 * All privileged cross-account writes run here with the Admin SDK.
 */
const {onCall, onRequest, HttpsError} = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const familyAccess = require("../services/familyAccess");
const {verifyAdminHttpRequest} = require("../utils/requestAuth");
const {
  normalizeEmail,
  normalizePhone,
  isEmailRecipient,
} = require("../services/familyAccessHelpers");
const {normalizeLanguageCode, resolveUserLocale} = require("../utils/localization");

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

/**
 * Ensures the callable request has an authenticated Firebase user.
 * @param {object} request Callable request payload.
 * @return {string} Authenticated user UID.
 */
function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  return request.auth.uid;
}

/**
 * Resolves caller normalized email and phone from auth token or user doc.
 * @param {object} request Callable request payload.
 * @param {string} uid Authenticated user UID.
 * @return {Promise<{userEmail: string, userPhone: string}>}
 */
async function resolveCallerIdentity(request, uid) {
  const token = (request.auth && request.auth.token) || {};
  let userEmail = normalizeEmail(token.email ? String(token.email) : "");
  let userPhone = normalizePhone(
      token.phone_number ? String(token.phone_number) : "",
  );
  if (!userEmail || !userPhone) {
    const userSnap = await db.collection("users").doc(uid).get();
    if (userSnap.exists) {
      const data = userSnap.data() || {};
      if (!userEmail) {
        userEmail = normalizeEmail(data.email || data.parent_email);
      }
      if (!userPhone) userPhone = normalizePhone(data.phone_number);
    }
  }
  if (!userEmail || !userPhone) {
    try {
      const authRecord = await admin.auth().getUser(uid);
      if (!userEmail && authRecord.email) {
        userEmail = normalizeEmail(authRecord.email);
      }
      if (!userPhone && authRecord.phoneNumber) {
        userPhone = normalizePhone(authRecord.phoneNumber);
      }
    } catch (_) {
      // Ignore auth user lookup misses in unit/mock environments.
    }
  }
  return {userEmail, userPhone};
}

exports.createCoParentInvitation = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const toEmail = typeof data.toEmail === "string" ? data.toEmail : "";
  const role = typeof data.role === "string" ? data.role : "Co-Parent";
  const fromParentName =
    typeof data.fromParentName === "string" ? data.fromParentName : "";
  const permissions =
    data.permissions && typeof data.permissions === "object" ?
      data.permissions :
      null;
  const language =
    typeof data.language === "string" && data.language.trim() ?
      data.language.trim() :
      "";
  let childIds = [];
  if (Array.isArray(data.childIds)) {
    childIds = data.childIds.map(String);
  } else if (typeof data.childId === "string" && data.childId.trim()) {
    childIds = [data.childId.trim()];
  }
  return familyAccess.createCoParentInvitation(db, {
    fromUid: uid,
    toEmail,
    role,
    childIds,
    fromParentName,
    permissions,
    language,
  });
});

exports.createCoParentCode = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const role = typeof data.role === "string" ? data.role : "Partner";
  const fromParentName =
    typeof data.fromParentName === "string" ? data.fromParentName : "";
  const forceNew = data.forceNew === true;
  const permissions =
    data.permissions && typeof data.permissions === "object" ?
      data.permissions :
      null;
  let childIds = [];
  if (Array.isArray(data.childIds)) {
    childIds = data.childIds.map(String);
  } else if (typeof data.childId === "string" && data.childId.trim()) {
    childIds = [data.childId.trim()];
  }
  return familyAccess.createOrReusePartnerInviteCode(db, {
    fromUid: uid,
    role,
    childIds,
    fromParentName,
    permissions,
    forceNew,
  });
});

exports.getInvitationPreview = onCall(async (request) => {
  const data = request.data || {};
  const invitationId =
    typeof data.invitationId === "string" ? data.invitationId.trim() : "";
  const requesterUid =
    request.auth && request.auth.uid ? request.auth.uid : null;
  return familyAccess.getInvitationPreview(db, invitationId, requesterUid);
});

exports.acceptInvitation = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const invitationId =
    typeof data.invitationId === "string" ? data.invitationId.trim() : "";
  const {userEmail, userPhone} = await resolveCallerIdentity(request, uid);
  return familyAccess.acceptInvitation(db, {
    invitationId,
    uid,
    userEmail,
    userPhone,
  });
});

exports.rejectInvitation = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const invitationId =
    typeof data.invitationId === "string" ? data.invitationId.trim() : "";
  const {userEmail, userPhone} = await resolveCallerIdentity(request, uid);
  return familyAccess.rejectInvitation(db, {
    invitationId,
    uid,
    userEmail,
    userPhone,
  });
});

exports.cancelInvitation = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const invitationId =
    typeof data.invitationId === "string" ? data.invitationId.trim() : "";
  return familyAccess.cancelInvitation(db, {invitationId, uid});
});

exports.revokeCaregiver = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const childId = typeof data.childId === "string" ? data.childId.trim() : "";
  const targetUid =
    typeof data.targetUid === "string" ? data.targetUid.trim() : "";
  return familyAccess.revokeCaregiver(db, {
    childId,
    targetUid,
    callerUid: uid,
  });
});

exports.leaveChild = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const childId = typeof data.childId === "string" ? data.childId.trim() : "";
  return familyAccess.leaveChild(db, {childId, callerUid: uid});
});

exports.removeChild = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const childId = typeof data.childId === "string" ? data.childId.trim() : "";
  return familyAccess.removeChild(db, {childId, callerUid: uid});
});

exports.deleteMyAccount = onCall(async (request) => {
  const uid = requireAuth(request);
  return familyAccess.deleteMyAccount(db, uid);
});

exports.adminDeleteUser = onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, DELETE, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");

  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }
  if (req.method !== "POST" && req.method !== "DELETE") {
    return res.status(405).send({success: false, error: "Method not allowed"});
  }

  const adminCheck = await verifyAdminHttpRequest(req, admin, db);
  if (!adminCheck.ok) {
    return res.status(adminCheck.status || 403).send({
      success: false,
      error: adminCheck.error || "Forbidden",
    });
  }

  const targetUid = typeof (req.body && req.body.uid) === "string" ?
    req.body.uid.trim() :
    "";
  if (!targetUid) {
    return res.status(400).send({
      success: false,
      error: "Target user uid is required.",
    });
  }
  if (targetUid === adminCheck.uid) {
    return res.status(400).send({
      success: false,
      error: "Cannot delete the currently signed-in admin account.",
    });
  }

  try {
    const result = await familyAccess.deleteMyAccount(db, targetUid, {
      blockIfAdmin: true,
    });
    return res.status(200).send(result);
  } catch (err) {
    const status = err && err.code === "permission-denied" ? 403 : 500;
    return res.status(status).send({
      success: false,
      error: (err && err.message) || "Failed to delete user.",
    });
  }
});

exports.transferActiveLogger = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const partnerUid =
    typeof data.partnerUid === "string" ? data.partnerUid.trim() : "";
  return familyAccess.transferActiveLogger(db, {callerUid: uid, partnerUid});
});

/**
 * Resend invitation email for a pending invite created by the caller.
 */
exports.resendInvitationEmail = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const invitationId =
    typeof data.invitationId === "string" ? data.invitationId.trim() : "";
  if (!invitationId) {
    throw new HttpsError("invalid-argument", "invitationId is required.");
  }
  const inviteRef = db.collection("co-parent-invitation").doc(invitationId);
  const snap = await inviteRef.get();
  if (!snap.exists) throw new HttpsError("not-found", "Invitation not found.");
  const invite = snap.data() || {};
  if (invite.from_uid !== uid) {
    throw new HttpsError("permission-denied", "Only the inviter can resend.");
  }
  if (invite.status !== familyAccess.STATUS_REQUESTED) {
    throw new HttpsError("failed-precondition", "Invitation is not pending.");
  }
  const expiresAt = new Date(Date.now() + 14 * 24 * 60 * 60 * 1000).toISOString();
  await inviteRef.update({expires_at: expiresAt});

  if (invite.recipient_type === "phone" || !isEmailRecipient(invite.to_parent)) {
    return {
      success: true,
      invitationId,
      expiresAt,
      deliveryChannel: "share_link",
    };
  }

  const fromSnap = await db.collection("users").doc(uid).get();
  const fromData = fromSnap.exists ? fromSnap.data() || {} : {};
  const fromParentName =
    fromData.parent_name || fromData.display_name || "A parent";
  const childIds = Array.isArray(invite.child_ids) ?
    invite.child_ids :
    String(invite.children || "")
        .split(",")
        .map((s) => s.trim())
        .filter(Boolean);
  const names = [];
  for (const childId of childIds) {
    const childSnap = await db.collection("children").doc(childId).get();
    if (childSnap.exists && (childSnap.data() || {}).child_name) {
      names.push(String((childSnap.data() || {}).child_name));
    }
  }
  const apiKey = process.env.BREVO_API_KEY;
  if (!apiKey) {
    throw new HttpsError("failed-precondition", "Email service is unconfigured.");
  }
  const {buildBrevoInvitationBody} = require("../utils/emailTemplate");
  const invitationLink = `https://www.lovingbrain.com/invite/${invitationId}`;
  const language = (data.language && String(data.language).trim()) ?
    normalizeLanguageCode(data.language) :
    resolveUserLocale(fromData);
  const response = await fetch("https://api.brevo.com/v3/smtp/email", {
    method: "POST",
    headers: {
      "api-key": apiKey,
      "Content-Type": "application/json",
      "Accept": "application/json",
    },
    body: JSON.stringify(buildBrevoInvitationBody({
      toEmail: invite.to_parent,
      fromParentName,
      childrenNames: names.length ? names.join(" & ") : "your child",
      invitationId,
      invitationLink,
      language,
      sender: {name: "Loving Brain", email: "hardikkoladiya107@gmail.com"},
    })),
  });
  if (!response.ok) {
    throw new HttpsError("internal", "Failed to resend invitation email.");
  }
  return {success: true, invitationId, expiresAt, deliveryChannel: "email"};
});
