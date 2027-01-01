/**
 * Callable and scheduled Cloud Functions for Clinic Care Partner ARR Layer.
 */
const {onCall, onRequest, HttpsError} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");
const carePartnerService = require("../services/carePartnerService");
const pilotConfigService = require("../services/pilotConfigService");
const {verifyAdminHttpRequest} = require("../utils/requestAuth");

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

/**
 * Ensures request has an authenticated user.
 * @param {object} request
 * @return {string}
 */
function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  return request.auth.uid;
}

exports.previewPartnerCode = onCall(async (request) => {
  const data = request.data || {};
  const code = typeof data.code === "string" ? data.code : "";
  const requesterUid = request.auth && request.auth.uid ?
    request.auth.uid :
    null;
  return carePartnerService.previewPartnerCode(db, {code, requesterUid});
});

exports.validateAndRedeemPartnerCode = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const code = typeof data.code === "string" ? data.code : "";
  const childId = typeof data.childId === "string" ? data.childId.trim() : "";
  return carePartnerService.validateAndRedeemPartnerCode(db, {
    uid,
    code,
    childId,
  });
});

exports.activatePersonalCarePass = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const paymentRef =
    typeof data.paymentRef === "string" ? data.paymentRef.trim() : "";
  const durationDays =
    typeof data.durationDays === "number" ? data.durationDays : 180;
  return carePartnerService.activatePersonalCarePass(db, {
    uid,
    paymentRef,
    durationDays,
  });
});

exports.unlinkClinicPartner = onCall(async (request) => {
  const uid = requireAuth(request);
  return carePartnerService.unlinkClinicPartner(db, {uid});
});

exports.syncChildCareEvents = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  const childId = typeof data.childId === "string" ? data.childId.trim() : "";
  return carePartnerService.syncChildCareEvents(db, {uid, childId});
});

exports.updateCareEventStatus = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return carePartnerService.updateCareEventStatus(db, {
    uid,
    childId: typeof data.childId === "string" ? data.childId.trim() : "",
    careEventId:
      typeof data.careEventId === "string" ? data.careEventId.trim() : "",
    status: typeof data.status === "string" ? data.status.trim() : "",
    confirmedDate: data.confirmedDate || null,
    notes: typeof data.notes === "string" ? data.notes : "",
  });
});

exports.updateCareVisitAndDoses = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return carePartnerService.updateCareVisitAndDoses(db, {
    uid,
    childId: typeof data.childId === "string" ? data.childId.trim() : "",
    stageId: typeof data.stageId === "string" ?
      data.stageId.trim() :
      (typeof data.careEventId === "string" ? data.careEventId.trim() : ""),
    visitStatus:
      typeof data.visitStatus === "string" ? data.visitStatus.trim() : "",
    visitAttendedAt: data.visitAttendedAt || null,
    confirmedAppointmentAt: data.confirmedAppointmentAt || null,
    doseUpdates: Array.isArray(data.doseUpdates) ? data.doseUpdates : [],
    clinicConfirmedFollowupAt: data.clinicConfirmedFollowupAt || null,
    clearFollowupDate: Boolean(data.clearFollowupDate),
    notes: typeof data.notes === "string" ? data.notes : "",
    clearNotes: Boolean(data.clearNotes || data.clear_notes),
    visitSource: "parent_reported",
  });
});

exports.getPilotConfig = onCall(async () => {
  return pilotConfigService.getPilotConfig(db);
});

exports.getAdminPilotConfig = onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");
  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }
  if (req.method !== "GET" && req.method !== "POST") {
    return res.status(405).send({ok: false, error: "Method not allowed"});
  }
  const adminCheck = await verifyAdminHttpRequest(req, admin, db);
  if (!adminCheck.ok) {
    return res.status(adminCheck.status || 403).send({
      ok: false,
      error: adminCheck.error || "Forbidden",
    });
  }
  const config = await pilotConfigService.getPilotConfig(db);
  return res.status(200).send({
    ok: true,
    config,
    toggleKeys: pilotConfigService.PILOT_BOOLEAN_KEYS,
  });
});

exports.updatePilotConfig = onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, PATCH, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");
  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }
  if (req.method !== "POST" && req.method !== "PATCH") {
    return res.status(405).send({ok: false, error: "Method not allowed"});
  }
  const adminCheck = await verifyAdminHttpRequest(req, admin, db);
  if (!adminCheck.ok) {
    return res.status(adminCheck.status || 403).send({
      ok: false,
      error: adminCheck.error || "Forbidden",
    });
  }
  try {
    const config = await pilotConfigService.updatePilotConfigRecord(
        db,
        req.body || {},
        adminCheck.uid || "",
    );
    return res.status(200).send({ok: true, config});
  } catch (err) {
    const status = err && err.code === "invalid-argument" ? 400 : 500;
    return res.status(status).send({
      ok: false,
      error: (err && err.message) || "Failed to update pilot config.",
    });
  }
});

exports.createExpertBooking = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return carePartnerService.createExpertBooking(db, {
    uid,
    childId: typeof data.childId === "string" ? data.childId.trim() : "",
    specialistId:
      typeof data.specialistId === "string" ? data.specialistId.trim() : "",
    specialistName:
      typeof data.specialistName === "string" ? data.specialistName.trim() : "",
    category: typeof data.category === "string" ? data.category.trim() : "",
    language:
      typeof data.language === "string" ? data.language.trim() : "English",
    durationMinutes:
      typeof data.durationMinutes === "number" ? data.durationMinutes : 45,
    slotLabel: typeof data.slotLabel === "string" ? data.slotLabel.trim() : "",
    slotAt: data.slotAt || null,
    bookingUrl:
      typeof data.bookingUrl === "string" ? data.bookingUrl.trim() : "",
    amount: typeof data.amount === "number" ? data.amount : 0,
    currency: typeof data.currency === "string" ? data.currency.trim() : "INR",
    paymentStatus:
      typeof data.paymentStatus === "string" ?
        data.paymentStatus.trim() :
        "external_checkout",
    paymentRef:
      typeof data.paymentRef === "string" ? data.paymentRef.trim() : "",
    notes: typeof data.notes === "string" ? data.notes : "",
  });
});

exports.completeExpertBooking = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = request.data || {};
  return carePartnerService.completeExpertBooking(db, {
    uid,
    bookingId: typeof data.bookingId === "string" ? data.bookingId.trim() : "",
    agreedNonMedicalPlan:
      typeof data.agreedNonMedicalPlan === "string" ?
        data.agreedNonMedicalPlan :
        "",
  });
});

exports.processCarePartnerNotifications = onSchedule(
    "every day 09:00",
    async () => {
      await carePartnerService.processCarePartnerNotifications(db);
    },
);
