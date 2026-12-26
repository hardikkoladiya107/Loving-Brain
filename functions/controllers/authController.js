const {onCall, HttpsError} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const {
  buildBrevoOtpBody,
  buildBrevoInvitationBody,
} = require("../utils/emailTemplate");
const authIdentity = require("../services/authIdentity");
const {normalizeLanguageCode, resolveUserLocale} = require("../utils/localization");

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

const SENDER_EMAIL = "hardikkoladiya107@gmail.com";
const SENDER_NAME = "Loving Brain";
const BREVO_API_URL = "https://api.brevo.com/v3/smtp/email";

/**
 * sendEmailOtp
 * Generates a 6-digit OTP, stores a hash in Firestore, and emails via Brevo.
 */
exports.sendEmailOtp = onCall(async (request) => {
  const data = request.data || {};
  const email = authIdentity.normalizeEmail(data.email);
  let language = normalizeLanguageCode(data.language || data.locale || "");

  if (!email) {
    throw new HttpsError("invalid-argument", "Email is required.");
  }

  if (authIdentity.isAppReviewEmail(email)) {
    const otpDocRef = db.collection("otps").doc(email);
    const existing = await otpDocRef.get();
    if (existing.exists) {
      const existingData = existing.data() || {};
      const lockedUntil = existingData.lockedUntil;
      if (lockedUntil && typeof lockedUntil.toMillis === "function" &&
          lockedUntil.toMillis() > Date.now()) {
        throw new HttpsError(
            "resource-exhausted",
            "Too many invalid attempts. Please wait before trying again.",
        );
      }
      const createdAt = existingData.createdAt;
      if (createdAt && typeof createdAt.toMillis === "function") {
        const age = Date.now() - createdAt.toMillis();
        if (age < authIdentity.OTP_SEND_COOLDOWN_MS) {
          throw new HttpsError(
              "resource-exhausted",
              "Please wait before requesting another code.",
          );
        }
      }
    }
    await otpDocRef.set(
        {createdAt: admin.firestore.FieldValue.serverTimestamp()},
        {merge: true},
    );
    return {success: true, message: "OTP sent successfully."};
  }

  const apiKey = process.env.BREVO_API_KEY;
  if (!apiKey) {
    logger.error("BREVO_API_KEY configuration is missing at runtime.");
    throw new HttpsError("failed-precondition", "Email service is unconfigured.");
  }

  const otpDocRef = db.collection("otps").doc(email);
  const existing = await otpDocRef.get();
  if (existing.exists) {
    const existingData = existing.data() || {};
    const createdAt = existingData.createdAt;
    if (createdAt && typeof createdAt.toMillis === "function") {
      const age = Date.now() - createdAt.toMillis();
      if (age < authIdentity.OTP_SEND_COOLDOWN_MS) {
        throw new HttpsError(
            "resource-exhausted",
            "Please wait before requesting another code.",
        );
      }
    }
  }

  const otpCode = authIdentity.generateOtpCode();
  const salt = authIdentity.createSalt();
  const otpHash = authIdentity.hashOtp(otpCode, salt);
  const expiresAt = admin.firestore.Timestamp.fromMillis(
      Date.now() + authIdentity.OTP_TTL_MS,
  );

  await otpDocRef.set({
    otpHash,
    salt,
    attempts: 0,
    expiresAt,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  if (!data.language && !data.locale) {
    try {
      const existingUsers = await db
          .collection("users")
          .where("email", "==", email)
          .limit(1)
          .get();
      if (!existingUsers.empty) {
        language = resolveUserLocale(existingUsers.docs[0].data());
      }
    } catch (_) {
      // Keep default/requested locale if profile lookup fails.
    }
  }

  try {
    const response = await fetch(BREVO_API_URL, {
      method: "POST",
      headers: {
        "api-key": apiKey,
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: JSON.stringify(buildBrevoOtpBody({
        toEmail: email,
        otpCode,
        language,
        sender: {name: SENDER_NAME, email: SENDER_EMAIL},
      })),
    });

    if (!response.ok) {
      const errorText = await response.text();
      logger.error(
          `Brevo email failed with status ${response.status}: ${errorText}`,
      );
      throw new HttpsError("internal", "Failed to send OTP email via Brevo.");
    }
  } catch (error) {
    try {
      await otpDocRef.delete();
    } catch (_) {
      // ignore cleanup failure
    }
    logger.error("Error sending OTP email:", error);
    if (error instanceof HttpsError) throw error;
    throw new HttpsError("internal", "Failed to send OTP email.");
  }

  return {success: true, message: "OTP sent successfully."};
});

/**
 * verifyEmailOtp
 * Verifies the OTP hash and returns a Custom Auth Token for the canonical uid.
 */
exports.verifyEmailOtp = onCall(async (request) => {
  const data = request.data || {};
  const email = authIdentity.normalizeEmail(data.email);
  const otpCode = data.otp ? String(data.otp).trim() : "";

  if (!email || !otpCode) {
    throw new HttpsError("invalid-argument", "Email and OTP are required.");
  }

  if (authIdentity.isAppReviewEmail(email)) {
    const reviewOtpDocRef = db.collection("otps").doc(email);
    const reviewAttemptOutcome = await db.runTransaction(async (tx) => {
      const snap = await tx.get(reviewOtpDocRef);
      const existing = snap.exists ? snap.data() || {} : {};
      const nowMs = Date.now();
      const lockedUntilMs = existing.lockedUntil &&
        typeof existing.lockedUntil.toMillis === "function" ?
        existing.lockedUntil.toMillis() :
        0;
      if (lockedUntilMs > nowMs) {
        return {
          ok: false,
          code: "resource-exhausted",
          message: "Too many invalid attempts. Request a new code.",
        };
      }
      if (authIdentity.isAppReviewOtp(email, otpCode)) {
        if (snap.exists) {
          tx.delete(reviewOtpDocRef);
        }
        return {ok: true};
      }
      const prevAttempts = lockedUntilMs > 0 && lockedUntilMs <= nowMs ?
        0 :
        Number(existing.attempts || 0);
      const nextAttempts = prevAttempts + 1;
      if (nextAttempts >= authIdentity.OTP_MAX_ATTEMPTS) {
        tx.set(reviewOtpDocRef, {
          attempts: nextAttempts,
          lockedUntil: admin.firestore.Timestamp.fromMillis(
              nowMs + authIdentity.OTP_TTL_MS,
          ),
        }, {merge: true});
        return {
          ok: false,
          code: "resource-exhausted",
          message: "Too many invalid attempts. Request a new code.",
        };
      }
      tx.set(reviewOtpDocRef, {attempts: nextAttempts}, {merge: true});
      return {ok: false, code: "permission-denied", message: "Invalid OTP."};
    });
    if (!reviewAttemptOutcome.ok) {
      throw new HttpsError(
          reviewAttemptOutcome.code,
          reviewAttemptOutcome.message,
      );
    }
    const reviewUid = await authIdentity.resolveUidForEmail(db, email);
    await authIdentity.ensureAppReviewProfile(db, reviewUid);
    try {
      const reviewToken = await admin.auth().createCustomToken(reviewUid);
      return {success: true, token: reviewToken, uid: reviewUid};
    } catch (error) {
      logger.error("Error generating custom token:", error);
      throw new HttpsError(
          "internal",
          "Error generating authentication token.",
      );
    }
  }

  const otpDocRef = db.collection("otps").doc(email);

  const txOutcome = await db.runTransaction(async (tx) => {
    const otpDoc = await tx.get(otpDocRef);
    if (!otpDoc.exists) {
      return {
        ok: false,
        code: "not-found",
        message: "No pending OTP found for this email.",
      };
    }

    const otpData = otpDoc.data() || {};
    const evaluation = authIdentity.evaluateOtpAttempt(
        {
          hash: otpData.otpHash,
          salt: otpData.salt || "",
          attempts: Number(otpData.attempts || 0),
          expires_at: otpData.expiresAt && otpData.expiresAt.toMillis ?
            otpData.expiresAt.toMillis() :
            0,
        },
        otpCode,
        Date.now(),
    );

    if (!evaluation.ok) {
      if (evaluation.reason === "expired") {
        tx.delete(otpDocRef);
        return {
          ok: false,
          code: "permission-denied",
          message: "OTP has expired.",
        };
      }
      if (evaluation.locked) {
        tx.delete(otpDocRef);
        return {
          ok: false,
          code: "resource-exhausted",
          message: "Too many invalid attempts. Request a new code.",
        };
      }
      tx.update(otpDocRef, {attempts: evaluation.attempts});
      return {
        ok: false,
        code: "permission-denied",
        message: "Invalid OTP.",
      };
    }

    tx.delete(otpDocRef);
    return {ok: true};
  });

  if (!txOutcome.ok) {
    throw new HttpsError(txOutcome.code, txOutcome.message);
  }

  const uid = await authIdentity.resolveUidForEmail(db, email);
  const backfillPromise = authIdentity
      .backfillInvitationToUid(db, {email, uid})
      .catch((error) => {
        logger.warn("Invitation to_uid backfill skipped", {
          error: String(error),
        });
      });
  try {
    const [, token] = await Promise.all([
      backfillPromise,
      admin.auth().createCustomToken(uid),
    ]);
    return {success: true, token, uid};
  } catch (error) {
    logger.error("Error generating custom token:", error);
    throw new HttpsError("internal", "Error generating authentication token.");
  }
});

/**
 * resolveAuthIdentity
 * After Google/Apple/phone sign-in, merge any legacy profile for the same
 * email/phone onto the authenticated uid.
 */
exports.resolveAuthIdentity = onCall(async (request) => {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  const uid = request.auth.uid;
  const data = request.data || {};
  const email = authIdentity.normalizeEmail(
      data.email || (request.auth.token && request.auth.token.email) || "",
  );
  const phone =
    typeof data.phone === "string" ?
      data.phone.trim() :
      (request.auth.token && request.auth.token.phone_number) || "";

  const result = await authIdentity.mergeProfileOntoAuthUid(db, {
    authUid: uid,
    email,
    phone,
  });

  if (email || phone) {
    try {
      await authIdentity.backfillInvitationToUid(db, {email, phone, uid});
    } catch (error) {
      logger.warn("Invitation to_uid backfill skipped", {error: String(error)});
    }
  }

  const userRef = db.collection("users").doc(uid);
  const snap = await userRef.get();
  if (!snap.exists) {
    await userRef.set(
        {
          uid,
          email: email || "",
          phone_number: phone || "",
          display_name:
          (request.auth.token && request.auth.token.name) || "Parent",
          is_notification: true,
          streak: 0,
          last_opened: admin.firestore.FieldValue.serverTimestamp(),
          is_onboarding_completed: false,
        },
        {merge: true},
    );
  } else {
    const updates = {};
    if (email) updates.email = email;
    if (phone) updates.phone_number = phone;
    if (Object.keys(updates).length > 0) {
      await userRef.set(updates, {merge: true});
    }
  }

  return {success: true, ...result};
});

/**
 * sendInvitationEmail
 * Kept for backward compatibility; prefer createCoParentInvitation.
 */
exports.sendInvitationEmail = onCall(async (request) => {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  const data = request.data || {};
  const toEmail = data.toEmail ?
    authIdentity.normalizeEmail(data.toEmail) :
    "";
  const fromParentName = data.fromParentName ?
    data.fromParentName.trim() :
    "A parent";
  const childrenNames = data.childrenNames ?
    data.childrenNames.trim() :
    "your child";
  const invitationId = data.invitationId ? data.invitationId.trim() : "";

  if (!toEmail || !invitationId) {
    throw new HttpsError(
        "invalid-argument",
        "toEmail and invitationId are required.",
    );
  }

  const inviteSnap = await db
      .collection("co-parent-invitation")
      .doc(invitationId)
      .get();
  if (!inviteSnap.exists) {
    throw new HttpsError("not-found", "Invitation not found.");
  }
  const invite = inviteSnap.data() || {};
  if (invite.from_uid && invite.from_uid !== request.auth.uid) {
    throw new HttpsError("permission-denied", "Not allowed to send this invite.");
  }

  const apiKey = process.env.BREVO_API_KEY;
  if (!apiKey) {
    logger.error("BREVO_API_KEY configuration is missing at runtime.");
    throw new HttpsError("failed-precondition", "Email service is unconfigured.");
  }

  const invitationLink = `https://www.lovingbrain.com/invite/${invitationId}`;
  let language = normalizeLanguageCode(data.language || data.locale || "");
  if (!data.language && !data.locale && invite.from_uid) {
    try {
      const inviterSnap = await db.collection("users").doc(invite.from_uid).get();
      if (inviterSnap.exists) {
        language = resolveUserLocale(inviterSnap.data());
      }
    } catch (_) {
      // Keep default/requested locale if inviter lookup fails.
    }
  }
  const mail = buildBrevoInvitationBody({
    toEmail,
    fromParentName,
    childrenNames,
    invitationId,
    invitationLink,
    language,
    sender: {name: SENDER_NAME, email: SENDER_EMAIL},
  });

  try {
    const response = await fetch(BREVO_API_URL, {
      method: "POST",
      headers: {
        "api-key": apiKey,
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: JSON.stringify(mail),
    });

    if (!response.ok) {
      const errorText = await response.text();
      logger.error(
          `Brevo invite email failed with status ${response.status}: ${errorText}`,
      );
      throw new HttpsError(
          "internal",
          "Failed to send invitation email via Brevo.",
      );
    }
    return {success: true, message: "Invitation email sent successfully."};
  } catch (error) {
    logger.error("Error sending invitation email:", error);
    if (error instanceof HttpsError) throw error;
    throw new HttpsError("internal", "Failed to send invitation email.");
  }
});
