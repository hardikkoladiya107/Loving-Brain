/**
 * Request authentication helpers for HTTP (onRequest) Cloud Functions.
 * Verifies Google Cloud Tasks OIDC tokens (or shared secret) for internal
 * task workers, and Firebase Admin ID tokens for admin dashboard endpoints.
 */
const crypto = require("crypto");

const GOOGLE_CERTS_URL = "https://www.googleapis.com/oauth2/v3/certs";
const ISSUERS = new Set([
  "accounts.google.com",
  "https://accounts.google.com",
]);

let cachedCerts = null;
let cachedCertsExpiryMs = 0;

/**
 * Fetches Google public JWKS keys with Cache-Control caching.
 * @return {Promise<Array<object>>}
 */
async function getGoogleJwks() {
  const nowMs = Date.now();
  if (cachedCerts && nowMs < cachedCertsExpiryMs) {
    return cachedCerts;
  }
  const resp = await fetch(GOOGLE_CERTS_URL);
  if (!resp.ok) {
    throw new Error(`Failed to fetch Google JWKS (${resp.status})`);
  }
  const cacheControl = resp.headers.get("cache-control") || "";
  const maxAgeMatch = /max-age=(\d+)/i.exec(cacheControl);
  const maxAgeSec = maxAgeMatch ? Number(maxAgeMatch[1]) : 300;
  const body = await resp.json();
  cachedCerts = Array.isArray(body.keys) ? body.keys : [];
  cachedCertsExpiryMs = nowMs + Math.max(60, maxAgeSec) * 1000;
  return cachedCerts;
}

/**
 * Decodes base64url segment into Buffer.
 * @param {string} segment
 * @return {Buffer}
 */
function base64UrlToBuffer(segment) {
  const padded = segment
      .replace(/-/g, "+")
      .replace(/_/g, "/")
      .padEnd(Math.ceil(segment.length / 4) * 4, "=");
  return Buffer.from(padded, "base64");
}

/**
 * Cryptographically verifies a Google OIDC RS256 JWT.
 * @param {string} token
 * @param {object} [opts]
 * @return {Promise<object>} Verified payload claims.
 */
async function verifyGoogleOidcJwt(token, opts = {}) {
  const parts = String(token || "").split(".");
  if (parts.length !== 3) {
    throw new Error("Malformed OIDC token");
  }
  const [headerB64, payloadB64, sigB64] = parts;
  const header = JSON.parse(base64UrlToBuffer(headerB64).toString("utf8"));
  const payload = JSON.parse(base64UrlToBuffer(payloadB64).toString("utf8"));
  if (header.alg !== "RS256" || !header.kid) {
    throw new Error("Unsupported JWT algorithm");
  }

  const nowSec = Math.floor(Date.now() / 1000);
  if (!payload.exp || Number(payload.exp) <= nowSec - 30) {
    throw new Error("OIDC token expired");
  }
  if (!ISSUERS.has(String(payload.iss || ""))) {
    throw new Error("Invalid OIDC issuer");
  }

  const keys = await getGoogleJwks();
  const jwk = keys.find((k) => k.kid === header.kid);
  if (!jwk) {
    cachedCertsExpiryMs = 0;
    throw new Error("Signing key not found");
  }

  const publicKey = crypto.createPublicKey({key: jwk, format: "jwk"});
  const ok = crypto.verify(
      "RSA-SHA256",
      Buffer.from(`${headerB64}.${payloadB64}`),
      publicKey,
      base64UrlToBuffer(sigB64),
  );
  if (!ok) {
    throw new Error("Invalid OIDC signature");
  }

  const expectedAud = opts.expectedAudience || "";
  if (expectedAud && payload.aud !== expectedAud) {
    throw new Error("OIDC audience mismatch");
  }

  const allowedServiceAccount = opts.expectedEmail || "";
  const tokenEmail = String(payload.email || "").toLowerCase();
  if (!payload.email_verified || !tokenEmail) {
    throw new Error("Unverified service account email");
  }
  if (allowedServiceAccount &&
      tokenEmail !== allowedServiceAccount.toLowerCase()) {
    throw new Error("Unauthorized OIDC service account");
  }
  if (!allowedServiceAccount && opts.projectId) {
    const pid = String(opts.projectId).toLowerCase();
    const validSuffix =
      tokenEmail === `${pid}@appspot.gserviceaccount.com` ||
      tokenEmail.endsWith(`@${pid}.iam.gserviceaccount.com`);
    if (!validSuffix) {
      throw new Error("OIDC email outside project");
    }
  }

  return payload;
}

/**
 * Verifies an internal Cloud Tasks HTTP request via shared secret or OIDC JWT.
 * @param {object} req Express request object.
 * @return {Promise<object>} Verification outcome.
 */
async function verifyCloudTasksRequest(req) {
  const secret = process.env.CLOUD_TASKS_SHARED_SECRET || "";
  const headerSecret = req.get("x-cloudtasks-secret") || "";
  if (secret && headerSecret) {
    const a = Buffer.from(secret);
    const b = Buffer.from(String(headerSecret));
    if (a.length === b.length && crypto.timingSafeEqual(a, b)) {
      return {ok: true};
    }
    return {ok: false, status: 403, error: "Invalid task secret"};
  }

  const authHeader = String(req.get("authorization") || "");
  if (!authHeader.startsWith("Bearer ")) {
    return {ok: false, status: 401, error: "Missing task authorization"};
  }
  const token = authHeader.slice(7).trim();
  if (!token) {
    return {ok: false, status: 401, error: "Empty task token"};
  }

  try {
    const projectId = process.env.GCLOUD_PROJECT || "";
    const expectedAud = projectId ?
      `https://us-central1-${projectId}.cloudfunctions.net/sendScheduledNotification` :
      "";
    await verifyGoogleOidcJwt(token, {
      projectId,
      expectedAudience: expectedAud,
      expectedEmail: process.env.CLOUD_TASKS_SERVICE_ACCOUNT || "",
    });
    return {ok: true};
  } catch (err) {
    return {ok: false, status: 403, error: err.message || "Unauthorized task"};
  }
}

/**
 * Verifies a Firebase ID token belongs to an active user in `admins/{uid}`.
 * @param {object} req Express request object.
 * @param {object} adminSdk Initialized firebase-admin module.
 * @param {object} db Firestore instance.
 * @return {Promise<object>} Verification outcome with admin uid when valid.
 */
async function verifyAdminHttpRequest(req, adminSdk, db) {
  const authHeader = String(req.get("authorization") || "");
  if (!authHeader.startsWith("Bearer ")) {
    return {ok: false, status: 401, error: "Missing Bearer token"};
  }
  const idToken = authHeader.slice(7).trim();
  if (!idToken) {
    return {ok: false, status: 401, error: "Empty Bearer token"};
  }

  try {
    const decoded = await adminSdk.auth().verifyIdToken(idToken);
    const uid = decoded && decoded.uid ? String(decoded.uid) : "";
    if (!uid) {
      return {ok: false, status: 401, error: "Invalid user token"};
    }
    const adminDoc = await db.collection("admins").doc(uid).get();
    if (!adminDoc.exists) {
      return {ok: false, status: 403, error: "Admin access required"};
    }
    return {ok: true, uid};
  } catch (err) {
    return {ok: false, status: 401, error: "Invalid or expired token"};
  }
}

module.exports = {
  verifyGoogleOidcJwt,
  verifyCloudTasksRequest,
  verifyAdminHttpRequest,
};
