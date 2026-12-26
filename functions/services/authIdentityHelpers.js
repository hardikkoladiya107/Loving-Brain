/**
 * Pure OTP and identity helpers (no Firebase Admin dependency).
 */
const crypto = require("crypto");

const OTP_MAX_ATTEMPTS = 5;
const OTP_TTL_MS = 10 * 60 * 1000;
const OTP_SEND_COOLDOWN_MS = 60 * 1000;

/**
 * @param {string|null|undefined} email
 * @return {string}
 */
function normalizeEmail(email) {
  return (email || "").trim().toLowerCase();
}

/**
 * Resolves runtime App Review sign-in configuration from environment variables
 * so no review credentials or static passwords are committed to source control.
 * @return {{enabled: boolean, email: string, otp: string}}
 */
function getAppReviewConfig() {
  const email = normalizeEmail(process.env.APP_REVIEW_EMAIL);
  const otp = String(process.env.APP_REVIEW_OTP || "").trim();
  const enabledFlag = process.env.APP_REVIEW_AUTH_ENABLED !== "false";
  const enabled = enabledFlag && Boolean(email) && otp.length >= 6;
  return {enabled, email, otp};
}

/**
 * @param {string|null|undefined} email
 * @return {boolean}
 */
function isAppReviewEmail(email) {
  const cfg = getAppReviewConfig();
  if (!cfg.enabled) {
    return false;
  }
  return normalizeEmail(email) === cfg.email;
}

/**
 * Fixed code comparison for the runtime-configured App Review account only.
 * Uses constant-time comparison.
 * @param {string|null|undefined} email
 * @param {string|null|undefined} otp
 * @return {boolean}
 */
function isAppReviewOtp(email, otp) {
  const cfg = getAppReviewConfig();
  if (!cfg.enabled || normalizeEmail(email) !== cfg.email) {
    return false;
  }
  const code = String(otp || "").trim();
  const expectedBuf = Buffer.from(cfg.otp, "utf8");
  const actualBuf = Buffer.from(code, "utf8");
  if (expectedBuf.length !== actualBuf.length) {
    return false;
  }
  return crypto.timingSafeEqual(expectedBuf, actualBuf);
}

/**
 * @return {string}
 */
function generateOtpCode() {
  return String(crypto.randomInt(100000, 1000000));
}

/**
 * @param {string} otp
 * @param {string} salt
 * @return {string}
 */
function hashOtp(otp, salt) {
  return crypto
      .createHash("sha256")
      .update(`${salt}:${otp}`)
      .digest("hex");
}

/**
 * @return {string}
 */
function createSalt() {
  return crypto.randomBytes(16).toString("hex");
}

/**
 * Evaluate a verification attempt against stored OTP metadata.
 * @param {?object} stored Stored OTP metadata document.
 * @param {string} submittedOtp Submitted 6-digit code.
 * @param {number} nowMs Current epoch timestamp in milliseconds.
 * @return {object} Evaluation status object.
 */
function evaluateOtpAttempt(stored, submittedOtp, nowMs) {
  if (!stored || !stored.hash || !stored.salt) {
    return {ok: false, reason: "missing"};
  }
  const expiresAt = Number(stored.expires_at || 0);
  if (expiresAt && expiresAt < (nowMs || Date.now())) {
    return {ok: false, reason: "expired"};
  }
  const attempts = Number(stored.attempts || 0);
  if (attempts >= OTP_MAX_ATTEMPTS) {
    return {ok: false, reason: "locked", locked: true, attempts};
  }
  const expected = hashOtp(String(submittedOtp || "").trim(), stored.salt);
  if (expected !== stored.hash) {
    const nextAttempts = attempts + 1;
    return {
      ok: false,
      reason: nextAttempts >= OTP_MAX_ATTEMPTS ? "locked" : "mismatch",
      attempts: nextAttempts,
      locked: nextAttempts >= OTP_MAX_ATTEMPTS,
    };
  }
  return {ok: true, attempts};
}

/**
 * Decide which uid a verified email/phone should resolve to.
 * Prefer an existing Firestore user document uid over a newly created Auth uid.
 * @param {object} opts Resolution inputs.
 * @return {object} Resolved uid decision.
 */
function resolveTargetUid(opts) {
  const {existingUserUid, authUid} = opts;
  if (existingUserUid && existingUserUid !== authUid) {
    return {uid: existingUserUid};
  }
  if (existingUserUid) {
    return {uid: existingUserUid};
  }
  return {uid: authUid};
}

/**
 * For Google/Apple: if email already belongs to another uid, merge that
 * profile onto the current auth uid.
 * @param {object} opts Merge inputs.
 * @return {object} Merge decision object.
 */
function resolveSocialIdentityMerge(opts) {
  const {existingUserUid, authUid} = opts;
  if (!existingUserUid || existingUserUid === authUid) {
    return {action: "keep", keepUid: authUid};
  }
  return {
    action: "merge-onto-auth",
    keepUid: authUid,
    deleteUid: existingUserUid,
  };
}

/**
 * Normalizes a phone string into digits-only `+` E.164 basic format when valid.
 * @param {string} phone
 * @return {string}
 */
function normalizePhoneBasic(phone) {
  const raw = String(phone || "").trim();
  if (!raw) return "";
  const cleaned = raw.replace(/[^+\d]/g, "");
  const digits = cleaned.replace(/\D/g, "");
  if (digits.length < 7) return "";
  return cleaned.startsWith("+") ? `+${digits}` : `+${digits}`;
}

/**
 * Which pending invites should receive to_uid for this signed-in user.
 * @param {Array<object>} invites
 * @param {string} identifier Email or phone number
 * @param {string} uid
 * @return {Array<string>} invitation document ids
 */
function invitesNeedingToUidBackfill(invites, identifier, uid) {
  const raw = String(identifier || "").trim();
  const cleanEmail = raw.includes("@") ? normalizeEmail(raw) : "";
  const cleanPhone = !raw.includes("@") ? normalizePhoneBasic(raw) : "";
  if ((!cleanEmail && !cleanPhone) || !uid) return [];
  return (invites || [])
      .filter((invite) => {
        if (!invite || (invite.status || "") !== "REQUESTED") return false;
        const toParent = String(invite.to_parent || "").trim();
        const match = cleanEmail ?
          normalizeEmail(toParent) === cleanEmail :
          normalizePhoneBasic(toParent) === cleanPhone;
        if (!match) return false;
        return invite.to_uid !== uid;
      })
      .map((invite) => String(invite.id || ""))
      .filter((id) => id.length > 0);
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
  resolveTargetUid,
  resolveSocialIdentityMerge,
  invitesNeedingToUidBackfill,
};
