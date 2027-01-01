/**
 * Pilot rollout configuration, telemetry sanitization, and measurement summary
 * helpers per the LovingBrain MVP UI and flow handoff.
 */

const DEFAULT_DOCTOR_VIDEO_URL =
  "https://firebasestorage.googleapis.com/v0/b/" +
  "hugsand-heart-u86wap.firebasestorage.app/o/" +
  "app_assets%2Flovingbrain_doctor_welcome.mp4" +
  "?alt=media&token=9c089b4a-78a0-4860-8a9f-b1e15a7bbc9f";

const DEFAULT_DOCTOR_THUMB_URL =
  "https://firebasestorage.googleapis.com/v0/b/" +
  "hugsand-heart-u86wap.firebasestorage.app/o/" +
  "app_assets%2Flovingbrain_doctor_welcome_thumb.jpg" +
  "?alt=media&token=40a05f8a-5442-4d2e-b333-8bc762cebb12";

const DEFAULT_PILOT_CONFIG = {
  enableProgramsTab: true,
  enableRestTogetherRecommendations: true,
  enableShortPrograms: false,
  enableAskAnExpert: false,
  enablePaidSubscriptions: false,
  enableOneOnOneExperts: false,
  enableMilestones: false,
  showSubscriptionUi: true,
  doctorIntroEnabled: true,
  doctorIntroTitle: "A welcome from our doctor",
  doctorIntroSubtitle: "Get to know LovingBrain in 10 seconds.",
  doctorIntroDoctorName: "",
  doctorIntroDurationLabel: "0:10",
  doctorIntroThumbnailUrl: DEFAULT_DOCTOR_THUMB_URL,
  doctorIntroVideoUrl: DEFAULT_DOCTOR_VIDEO_URL,
  plusMonthlyPriceInr: 499,
  restTogetherPriceInr: 5499,
  monthlyQuestionAllowance: 2,
  expectedReplyWindow: "One working day",
  cohortStatusLabel: "Schedule to be confirmed",
  brainyDailyLimitFree: 5,
  brainyDailyLimitCarePass: 10,
  brainyDailyLimitPlus: 40,
  supportedReplyLanguages: ["English", "Malayalam", "Hindi", "Tamil"],
};

const FORBIDDEN_TELEMETRY_KEYS = new Set([
  "message",
  "chat",
  "prompt",
  "symptom",
  "symptoms",
  "temperature",
  "temp",
  "note",
  "notes",
  "medication",
  "medications",
  "allergy",
  "allergies",
  "questiontext",
  "email",
  "phone",
  "phonenumber",
  "childname",
  "parentname",
  "dob",
  "diagnosis",
  "rawtext",
  "feedbacktext",
  "summary",
  "body",
  "content",
  "advice",
  "answer",
  "comment",
]);

const EMAIL_VALUE_RE = /[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}/i;
const PHONE_VALUE_RE = /(?:\+?\d[\s\-().–—]?){8,}/;
const URL_VALUE_RE = /(https?:\/\/|www\.|wa\.me\/|bit\.ly\/|t\.me\/)/i;

/**
 * @param {string} key Telemetry key name.
 * @return {boolean}
 */
function _isForbiddenKey(key) {
  const raw = String(key || "").trim();
  if (!raw) return true;
  const collapsed = raw.toLowerCase().replace(/[\s_.-]+/g, "");
  if (FORBIDDEN_TELEMETRY_KEYS.has(collapsed)) {
    return true;
  }
  const tokens = raw
      .replace(/([a-z0-9])([A-Z])/g, "$1_$2")
      .toLowerCase()
      .split(/[\s_.-]+/)
      .filter(Boolean);
  return tokens.some((tok) => FORBIDDEN_TELEMETRY_KEYS.has(tok));
}

/**
 * @param {*} value Telemetry field value.
 * @param {number} depth Current recursion depth.
 * @return {*}
 */
function _sanitizeValue(value, depth = 0) {
  if (depth > 3 || value == null) return undefined;
  if (typeof value === "boolean") return value;
  if (typeof value === "number") {
    return Number.isFinite(value) ? value : undefined;
  }
  if (typeof value === "string") {
    if (value.length > 64) return undefined;
    if (
      EMAIL_VALUE_RE.test(value) ||
      PHONE_VALUE_RE.test(value) ||
      URL_VALUE_RE.test(value)
    ) {
      return undefined;
    }
    return value;
  }
  if (Array.isArray(value)) {
    const out = [];
    for (const item of value.slice(0, 12)) {
      const cleaned = _sanitizeValue(item, depth + 1);
      if (cleaned !== undefined) out.push(cleaned);
    }
    return out;
  }
  if (typeof value === "object") {
    return sanitizeTelemetryPayload(value, depth + 1);
  }
  return undefined;
}

/**
 * Strips private chat content, symptom details, and PII before analytics writes.
 * @param {object} params
 * @param {number} depth
 * @return {object}
 */
function sanitizeTelemetryPayload(params, depth = 0) {
  if (!params || typeof params !== "object" || depth > 3) {
    return {};
  }
  const clean = {};
  for (const [key, value] of Object.entries(params)) {
    if (_isForbiddenKey(key)) {
      continue;
    }
    const safeVal = _sanitizeValue(value, depth);
    if (safeVal !== undefined) {
      clean[key] = safeVal;
    }
  }
  return clean;
}

/**
 * Computes pilot KPI summary while keeping counts alongside percentages
 * and separating clinic_confirmed vs parent_reported follow-up visits.
 * @param {object} metrics
 * @return {object}
 */
function buildPilotSummary(metrics = {}) {
  const safeRate = (num, den) => {
    const n = Number(num) || 0;
    const d = Number(den) || 0;
    if (d <= 0) return 0;
    return Number(((n / d) * 100).toFixed(1));
  };

  const invitedCount = Number(metrics.invitedCount) || 0;
  const activatedCount = Number(metrics.activatedCount) || 0;
  const firstActionWithin24hCount =
    Number(metrics.firstActionWithin24hCount) || 0;
  const d7Eligible = Number(metrics.d7Eligible) || 0;
  const d7Retained = Number(metrics.d7Retained) || 0;
  const d30Eligible = Number(metrics.d30Eligible) || 0;
  const d30Retained = Number(metrics.d30Retained) || 0;
  const followupsDue = Number(metrics.followupsDue) || 0;
  const followupsClinicConfirmed = Number(metrics.followupsClinicConfirmed) || 0;
  const followupsParentReported = Number(metrics.followupsParentReported) || 0;
  const paidOffers = Number(metrics.paidOffers) || 0;
  const paidEnrolled = Number(metrics.paidEnrolled) || 0;
  const surveySum = Number(metrics.surveySum) || 0;
  const surveyCount = Number(metrics.surveyCount) || 0;
  const safetyIncidentCount = Number(metrics.safetyIncidentCount) || 0;

  const totalFollowupsCompleted =
    followupsClinicConfirmed + followupsParentReported;

  return {
    accountActivation: {
      activatedCount,
      invitedCount,
      percent: safeRate(activatedCount, invitedCount),
    },
    firstMeaningfulAction24h: {
      completedCount: firstActionWithin24hCount,
      activatedCount,
      percent: safeRate(firstActionWithin24hCount, activatedCount),
    },
    retention: {
      day7: {
        retained: d7Retained,
        eligible: d7Eligible,
        percent: safeRate(d7Retained, d7Eligible),
      },
      day30: {
        retained: d30Retained,
        eligible: d30Eligible,
        percent: safeRate(d30Retained, d30Eligible),
      },
    },
    followupCompletion: {
      dueCount: followupsDue,
      clinicConfirmedCount: followupsClinicConfirmed,
      parentReportedCount: followupsParentReported,
      totalCompletedCount: totalFollowupsCompleted,
      clinicConfirmedPercent: safeRate(followupsClinicConfirmed, followupsDue),
      overallPercent: safeRate(totalFollowupsCompleted, followupsDue),
    },
    paidProgramEnrolment: {
      enrolledCount: paidEnrolled,
      offeredCount: paidOffers,
      percent: safeRate(paidEnrolled, paidOffers),
    },
    parentSatisfaction: {
      average: surveyCount > 0 ? Number((surveySum / surveyCount).toFixed(2)) : 0,
      responseCount: surveyCount,
    },
    safetyIncidentCount,
  };
}

const {HttpsError} = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

const PILOT_BOOLEAN_KEYS = [
  "enableProgramsTab",
  "enableRestTogetherRecommendations",
  "enableShortPrograms",
  "enableAskAnExpert",
  "enablePaidSubscriptions",
  "enableOneOnOneExperts",
  "enableMilestones",
  "showSubscriptionUi",
  "doctorIntroEnabled",
];

const PILOT_NUMBER_BOUNDS = {
  plusMonthlyPriceInr: [1, 100000],
  restTogetherPriceInr: [1, 500000],
  monthlyQuestionAllowance: [0, 50],
  brainyDailyLimitFree: [1, 500],
  brainyDailyLimitCarePass: [1, 500],
  brainyDailyLimitPlus: [1, 500],
};

const PILOT_STRING_LIMITS = {
  doctorIntroTitle: 80,
  doctorIntroSubtitle: 140,
  doctorIntroDoctorName: 80,
  doctorIntroDurationLabel: 20,
  expectedReplyWindow: 80,
  cohortStatusLabel: 80,
};

const PILOT_URL_KEYS = new Set([
  "doctorIntroThumbnailUrl",
  "doctorIntroVideoUrl",
]);

/**
 * Validates and sanitizes an admin patch for `app_config/pilot`.
 * Rejects unknown/unrecognized shapes cleanly while allowing partial updates.
 * @param {object} rawInput Partial pilot config fields.
 * @return {object} Sanitized patch ready to merge into `app_config/pilot`.
 */
function sanitizePilotConfigPatch(rawInput) {
  if (!rawInput || typeof rawInput !== "object" || Array.isArray(rawInput)) {
    throw new HttpsError("invalid-argument", "Config payload must be an object.");
  }
  const patch = {};

  for (const key of PILOT_BOOLEAN_KEYS) {
    if (rawInput[key] !== undefined) {
      if (typeof rawInput[key] !== "boolean") {
        throw new HttpsError("invalid-argument", `${key} must be a boolean.`);
      }
      patch[key] = rawInput[key];
    }
  }

  for (const [key, bounds] of Object.entries(PILOT_NUMBER_BOUNDS)) {
    if (rawInput[key] !== undefined) {
      const val = Number(rawInput[key]);
      if (!Number.isFinite(val) || val < bounds[0] || val > bounds[1]) {
        throw new HttpsError(
            "invalid-argument",
            `${key} must be between ${bounds[0]} and ${bounds[1]}.`,
        );
      }
      patch[key] = Math.trunc(val);
    }
  }

  for (const [key, maxLen] of Object.entries(PILOT_STRING_LIMITS)) {
    if (rawInput[key] !== undefined) {
      if (typeof rawInput[key] !== "string") {
        throw new HttpsError("invalid-argument", `${key} must be a string.`);
      }
      patch[key] = rawInput[key].trim().slice(0, maxLen);
    }
  }

  for (const key of PILOT_URL_KEYS) {
    if (rawInput[key] !== undefined) {
      const raw = String(rawInput[key] || "").trim();
      if (raw === "") {
        patch[key] = "";
      } else {
        let parsed = null;
        try {
          parsed = new URL(raw);
        } catch (_) {
          parsed = null;
        }
        if (!parsed ||
            (parsed.protocol !== "https:" && parsed.protocol !== "http:")) {
          throw new HttpsError(
              "invalid-argument",
              `${key} must be an http/https URL or empty.`,
          );
        }
        patch[key] = raw;
      }
    }
  }

  if (rawInput.supportedReplyLanguages !== undefined) {
    if (!Array.isArray(rawInput.supportedReplyLanguages)) {
      throw new HttpsError(
          "invalid-argument",
          "supportedReplyLanguages must be an array of language strings.",
      );
    }
    const cleanLangs = rawInput.supportedReplyLanguages
        .map((item) => String(item || "").trim())
        .filter((s) => s.length > 0)
        .slice(0, 12);
    if (cleanLangs.length === 0) {
      throw new HttpsError(
          "invalid-argument",
          "supportedReplyLanguages cannot be empty.",
      );
    }
    patch.supportedReplyLanguages = cleanLangs;
  }

  if (Object.keys(patch).length === 0) {
    throw new HttpsError(
        "invalid-argument",
        "No valid pilot configuration fields were provided.",
    );
  }
  return patch;
}

/**
 * Fetches remotely configurable pilot flags & pricing merged over Priority 1 defaults.
 * @param {object} db
 * @return {Promise<object>}
 */
async function getPilotConfig(db) {
  try {
    const snap = await db.collection("app_config").doc("pilot").get();
    if (!snap.exists) {
      return {...DEFAULT_PILOT_CONFIG};
    }
    const raw = snap.data() || {};
    return {
      ...DEFAULT_PILOT_CONFIG,
      ...Object.fromEntries(
          Object.entries(raw).filter(([, val]) => val !== undefined),
      ),
    };
  } catch (_) {
    return {...DEFAULT_PILOT_CONFIG};
  }
}

/**
 * Applies a validated admin update to `app_config/pilot` and returns the
 * effective merged config so admin dashboards reflect persisted state cleanly.
 * @param {object} db Firestore handle.
 * @param {object} rawPatch Requested partial update fields.
 * @param {string} adminUid Authenticated admin UID for audit attribution.
 * @return {Promise<object>} Merged pilot config after update.
 */
async function updatePilotConfigRecord(db, rawPatch, adminUid = "") {
  const patch = sanitizePilotConfigPatch(rawPatch);
  const now = new Date();
  await db
      .collection("app_config")
      .doc("pilot")
      .set(
          {
            ...patch,
            updated_at: admin.firestore.Timestamp.fromDate(now),
            updated_by_uid: String(adminUid || ""),
          },
          {merge: true},
      );
  return getPilotConfig(db);
}

module.exports = {
  DEFAULT_PILOT_CONFIG,
  PILOT_BOOLEAN_KEYS,
  sanitizeTelemetryPayload,
  sanitizePilotConfigPatch,
  buildPilotSummary,
  getPilotConfig,
  updatePilotConfigRecord,
};
