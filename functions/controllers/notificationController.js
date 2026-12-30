/**
 * HTTP handlers: sendScheduledNotification (Tasks), sendNotificationToAll,
 * sendPushNotification.
 */
const {onRequest} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const {
  sendNotification,
  sendMulticastNotification,
} = require("../notification");
const {
  FCM_MULTICAST_LIMIT,
  NOTIFICATION_COPY,
} = require("../config/constants");
const {
  evaluateDelivery,
  claimDailySlot,
  releaseDailySlot,
  releaseFailedDeliveries,
  selectDeliverableTokens,
} = require("../services/notificationDelivery");
const {
  verifyCloudTasksRequest,
  verifyAdminHttpRequest,
} = require("../utils/requestAuth");
const {getPushCopy} = require("../utils/localization");

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

/**
 * Builds notification title/body for routine.
 * @param {string} description - Optional routine description from payload.
 * @param {string} language - Target locale code.
 * @return {{title: string, body: string}}
 */
function getRoutineNotificationCopy(description, language = "en") {
  const localized = getPushCopy("routine", language, {
    description: (description || "").trim().slice(0, 80),
  });
  const title = localized.title || NOTIFICATION_COPY.ROUTINE.TITLE;
  const body = (description && description.trim()) ?
      localized.bodyWithDesc :
      localized.body;
  return {title, body};
}

/**
 * Builds notification title/body for shared event.
 * @param {string} eventTitle - Optional event title from Firestore.
 * @param {string} [language] - Target BCP-47 locale code.
 * @return {{title: string, body: string}}
 */
function getSharedEventNotificationCopy(eventTitle, language = "en") {
  const localized = getPushCopy("shared_event", language, {
    title: (eventTitle || "").trim().slice(0, 80),
  });
  const title = localized.title || NOTIFICATION_COPY.SHARED_EVENT.TITLE;
  const body = (eventTitle && eventTitle.trim()) ?
      localized.bodyWithTitle :
      localized.body;
  return {title, body};
}

exports.sendScheduledNotification = onRequest(async (req, res) => {
  try {
    if (req.method !== "POST") {
      return res.status(405).send("Method not allowed");
    }
    const authRes = await verifyCloudTasksRequest(req);
    if (!authRes.ok) {
      logger.warn("Rejected unauthenticated scheduled notification task", {
        status: authRes.status,
        error: authRes.error,
      });
      return res.status(authRes.status || 403).send(authRes.error || "Forbidden");
    }
    const body = req.body || {};
    const {
      type,
      docId,
      childId,
      description,
      expectedFireAtSeconds,
      timestamp,
    } = body;

    if (!type) {
      return res.status(400).send("Missing type");
    }
    if (type !== "routine" &&
        type !== "shared_event" &&
        type !== "energy_bridge") {
      return res.status(400).send("Invalid type");
    }

    logger.info("Received scheduled notification task", {type, docId});

    if (type === "energy_bridge") {
      if (!childId) {
        return res.status(400).send("Missing childId");
      }
      const timerRef = db.collection("energy_bridge").doc(childId);
      const timerSnap = await timerRef.get();
      if (!timerSnap.exists) {
        logger.warn("Energy bridge timer no longer exists, skipping");
        return res.status(200).send("OK");
      }
      const timerData = timerSnap.data() || {};
      if (timerData.is_active !== true || timerData.fired === true) {
        logger.info("Energy bridge timer inactive or already fired, skipping", {
          childId,
        });
        return res.status(200).send("OK");
      }
      if (
        expectedFireAtSeconds != null &&
        timerData.fire_at &&
        typeof timerData.fire_at.toDate === "function"
      ) {
        const currentFireSec = Math.floor(
            timerData.fire_at.toDate().getTime() / 1000,
        );
        if (Math.abs(currentFireSec - Number(expectedFireAtSeconds)) > 60) {
          logger.info("Skipping stale energy bridge task after reschedule", {
            childId,
            expectedFireAtSeconds,
            currentFireSec,
          });
          return res.status(200).send("OK");
        }
      }
      await timerRef.set({
        is_active: false,
        fired: true,
        fired_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      }, {merge: true});
      logger.info("Energy bridge timer marked fired by scheduler", {childId});
    } else if (type === "routine") {
      if (!childId) {
        return res.status(400).send("Missing childId");
      }
      const childDoc = await db.collection("children").doc(childId).get();
      if (!childDoc.exists) {
        logger.warn("Child document no longer exists, skipping");
        return res.status(200).send("OK");
      }

      if (timestamp != null) {
        const expectedSec = Number(timestamp);
        const childData = childDoc.data() || {};
        const routines = Array.isArray(childData.routines) ?
          childData.routines :
          [];
        const stillScheduled = routines.some((routine) => {
          const stamp = routine && routine.time_stamp;
          if (!stamp || typeof stamp.toDate !== "function") return false;
          const sec = Math.floor(stamp.toDate().getTime() / 1000);
          return Math.abs(sec - expectedSec) <= 2;
        });
        if (!stillScheduled) {
          logger.info("Skipping cancelled or rescheduled routine", {
            childId,
            expectedSec,
          });
          return res.status(200).send("OK");
        }
      }

      const childRef = db.collection("children").doc(childId);
      const usersSnapshot = await db
          .collection("users")
          .where("children", "array-contains", childRef)
          .get();

      const deliveries = await selectDeliverableTokens(
          usersSnapshot.docs,
          "routine",
          new Date(),
      );

      if (deliveries.length > 0) {
        await sendMulticastByLocale(
            deliveries,
            (locale) => getRoutineNotificationCopy(description, locale),
            {type: "routine", childId: String(childId)},
        );
      }
    } else if (type === "shared_event") {
      if (!docId) {
        return res.status(400).send("Missing docId");
      }
      const eventDoc = await db.collection("shared_event").doc(docId).get();
      if (!eventDoc.exists) {
        logger.warn("Event no longer exists, skipping");
        return res.status(200).send("OK");
      }
      const eventData = eventDoc.data();
      const assignedTo = eventData.assigned_to || [];
      const createdBy = eventData.created_by;
      const uidsToNotify = [
        ...assignedTo.filter((u) => u),
        ...(createdBy ? [createdBy] : []),
      ];
      const uniqueUids = [...new Set(uidsToNotify)];

      if (uniqueUids.length === 0) {
        return res.status(200).send("OK");
      }

      const userDocs = [];
      const uidChunkSize = 10;
      for (let i = 0; i < uniqueUids.length; i += uidChunkSize) {
        const chunk = uniqueUids.slice(i, i + uidChunkSize);
        const users = await db.collection("users")
            .where("uid", "in", chunk)
            .get();
        userDocs.push(...users.docs);
      }
      const deliveries = await selectDeliverableTokens(
          userDocs,
          "shared_event",
          new Date(),
      );
      if (deliveries.length > 0) {
        const eventTitle = eventData.title || "";
        await sendMulticastByLocale(
            deliveries,
            (locale) => getSharedEventNotificationCopy(eventTitle, locale),
            {type: "shared_event", docId: String(docId)},
        );
      }
    }

    return res.status(200).send("OK");
  } catch (error) {
    logger.error("Error in sendScheduledNotification", error);
    return res.status(500).send(error.message || "Internal error");
  }
});

/**
 * Groups recipient tokens by locale and sends batched localized multicast push
 * notifications.
 * @param {Array<object>} deliveries
 * @param {Function} copyForLocale
 * @param {object} [data]
 * @return {Promise<void>}
 */
async function sendMulticastByLocale(deliveries, copyForLocale, data = {}) {
  const byLocale = new Map();
  for (const item of deliveries) {
    const loc = item.locale || "en";
    if (!byLocale.has(loc)) byLocale.set(loc, []);
    byLocale.get(loc).push(item);
  }
  for (const [locale, items] of byLocale.entries()) {
    const {title, body} = copyForLocale(locale);
    await sendMulticastBatched(items, title, body, data);
  }
}

/**
 * Sends reserved deliveries in batches of FCM_MULTICAST_LIMIT.
 * Gives the daily slot back when a token fails.
 * @param {Array<{token: string, ref: object, decision: object}>} deliveries
 * @param {string} title - Notification title.
 * @param {string} body - Notification body.
 * @param {object} [data] - Optional FCM data payload.
 */
async function sendMulticastBatched(deliveries, title, body, data = {}) {
  for (let i = 0; i < deliveries.length; i += FCM_MULTICAST_LIMIT) {
    const chunk = deliveries.slice(i, i + FCM_MULTICAST_LIMIT);
    const tokens = chunk.map((item) => item.token);
    const result = await sendMulticastNotification(tokens, title, body, data);
    await releaseFailedDeliveries(chunk, result);
  }
}

exports.sendNotificationToAll = onRequest(async (req, res) => {
  // Set CORS headers so the admin dashboard can call this
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");

  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }
  if (req.method !== "POST") {
    return res.status(405).send({success: false, error: "Method not allowed"});
  }

  const adminCheck = await verifyAdminHttpRequest(req, admin, db);
  if (!adminCheck.ok) {
    return res.status(adminCheck.status || 403).send({
      success: false,
      error: adminCheck.error || "Forbidden",
    });
  }

  try {
    // Accept custom title/body from POST body; fall back to announcement defaults
    const {title: reqTitle, body: reqBody} = req.body || {};
    const customTitle = (reqTitle && reqTitle.trim()) ? reqTitle.trim() : "";
    const customBody = (reqBody && reqBody.trim()) ? reqBody.trim() : "";
    const hasCustomCopy = !!(customTitle && customBody);

    // Send to users with an FCM token unless they explicitly disabled push
    // (selectDeliverableTokens -> evaluateDelivery checks is_notification === false).
    const usersSnapshot = await admin.firestore()
        .collection("users")
        .get();

    const deliveries = await selectDeliverableTokens(
        usersSnapshot.docs,
        "announcement",
        new Date(),
    );

    if (deliveries.length === 0) {
      return res.status(200).send({
        success: true,
        message: "No eligible users found (no tokens or notifications disabled)",
        sent: 0,
      });
    }

    if (hasCustomCopy) {
      await sendMulticastBatched(
          deliveries,
          customTitle,
          customBody,
          {type: "announcement"},
      );
    } else {
      await sendMulticastByLocale(
          deliveries,
          (locale) => getPushCopy("announcement", locale),
          {type: "announcement"},
      );
    }
    logger.info(`Broadcast notification sent to ${deliveries.length} users.`);

    return res.status(200).send({
      success: true,
      message: "Notifications sent successfully",
      sent: deliveries.length,
    });
  } catch (error) {
    logger.error("Error sending notifications", {error});
    return res.status(500).send({
      success: false,
      error: error.message || "Internal error",
    });
  }
});


exports.sendPushNotification = onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");

  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }

  try {
    if (req.method !== "POST") {
      return res.status(405).send({error: "Only POST requests are allowed"});
    }
    const adminCheck = await verifyAdminHttpRequest(req, admin, db);
    if (!adminCheck.ok) {
      return res.status(adminCheck.status || 403).send({
        success: false,
        error: adminCheck.error || "Forbidden",
      });
    }
    const {token, title, body, data} = req.body;
    if (!token || !title || !body) {
      return res.status(400).send({
        error: "Missing required fields: token, title, and body are mandatory",
      });
    }

    const owners = await db.collection("users")
        .where("fcm_token", "==", token)
        .limit(1)
        .get();
    let reserved = null;
    if (!owners.empty) {
      const owner = owners.docs[0];
      const kind = (data && data.type) ? String(data.type) : "announcement";
      const decision = evaluateDelivery(owner.data(), kind, new Date());
      if (!decision.allow) {
        return res.status(200).send({
          success: true,
          skipped: decision.reason,
        });
      }
      const claimed = await claimDailySlot(owner.ref, owner.data(), decision);
      if (!claimed) {
        return res.status(200).send({
          success: true,
          skipped: "daily_cap",
        });
      }
      reserved = {ref: owner.ref, decision};
    }

    const result = await sendNotification(token, title, body, data);

    if (!result.success) {
      if (reserved) {
        await releaseDailySlot(reserved.ref, reserved.decision);
      }
      throw result.error;
    }

    return res.status(200).send({
      success: true,
      messageId: result.response,
    });
  } catch (error) {
    logger.error("Error sending notification", {error});
    return res.status(500).send({
      success: false,
      error: error.message,
    });
  }
});

