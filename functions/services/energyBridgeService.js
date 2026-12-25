const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");
const {sendMulticastNotification} = require("../notification");
const {
  evaluateDelivery,
  claimDailySlot,
  releaseFailedDeliveries,
} = require("./notificationDelivery");
const {NOTIFICATION_COPY} = require("../config/constants");
const {resolveUserLocale, getPushCopy} = require("../utils/localization");

/**
 * Core business logic for energy bridge fired notifications.
 * Extracted for testability.
 *
 * @param {object} event Firestore trigger event
 * @param {object} deps dependency overrides for tests
 * @return {Promise<void>}
 */
async function handleEnergyBridgeWrite(event, deps = {}) {
  const db = deps.db || admin.firestore();
  const log = deps.logger || logger;
  const sendMulticast = deps.sendMulticastNotification || sendMulticastNotification;
  const notificationCopy = deps.notificationCopy || NOTIFICATION_COPY;
  const now = deps.now instanceof Date ? deps.now : new Date();

  if (!event.data) return;

  const childId = event.params.childId;
  const beforeData = event.data.before.data() || {};
  const afterData = event.data.after.data() || {};

  const wasFired = beforeData.fired === true;
  const isFired = afterData.fired === true;
  const alreadySent = !!afterData.fired_push_sent_at;
  if (wasFired || !isFired || alreadySent) return;

  try {
    const timerRef = db.collection("energy_bridge").doc(childId);
    const shouldSend = await db.runTransaction(async (transaction) => {
      const timerSnap = await transaction.get(timerRef);
      if (!timerSnap.exists) return false;
      const timerData = timerSnap.data() || {};
      if (timerData.fired !== true || timerData.fired_push_sent_at) {
        return false;
      }
      transaction.update(timerRef, {
        fired_push_sent_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      return true;
    });

    if (!shouldSend) return;

    const childDoc = await db.collection("children").doc(childId).get();
    if (!childDoc.exists) return;

    const childData = childDoc.data() || {};
    const parentUids = Array.isArray(childData.parent_reference_ids) ?
      childData.parent_reference_ids
          .filter((uid) => typeof uid === "string" && uid.trim()) :
      [];
    if (parentUids.length === 0) return;

    const deliveries = [];
    const seenTokens = new Set();
    const uidChunkSize = 10;
    for (let i = 0; i < parentUids.length; i += uidChunkSize) {
      const chunk = parentUids.slice(i, i + uidChunkSize);
      const usersSnap = await db.collection("users")
          .where("uid", "in", chunk)
          .get();
      for (const userDoc of usersSnap.docs) {
        const data = userDoc.data() || {};
        const rawToken = data.fcm_token;
        const token = typeof rawToken === "string" ? rawToken.trim() : "";
        if (!token || seenTokens.has(token)) continue;
        const decision = evaluateDelivery(data, "energy_bridge", now);
        if (!decision.allow) continue;
        const claimed = await claimDailySlot(userDoc.ref, data, decision);
        if (!claimed) continue;
        seenTokens.add(token);
        deliveries.push({
          token,
          ref: userDoc.ref,
          decision,
          locale: resolveUserLocale(data),
        });
      }
    }

    if (deliveries.length === 0) return;

    const rawChildName = (childData.child_name || "").toString().trim();
    const durationMinutes = Number(afterData.duration_minutes || 105);
    const byLocale = new Map();
    for (const item of deliveries) {
      const loc = item.locale || "en";
      if (!byLocale.has(loc)) byLocale.set(loc, []);
      byLocale.get(loc).push(item);
    }

    for (const [locale, items] of byLocale.entries()) {
      const preview = getPushCopy("energy_bridge", locale, {
        childName: rawChildName || "__CHILD__",
        minutes: durationMinutes,
      });
      const resolvedChildName = rawChildName || preview.fallbackChild || "Your child";
      const copy = getPushCopy("energy_bridge", locale, {
        childName: resolvedChildName,
        minutes: durationMinutes,
      });
      const title = (deps.notificationCopy && deps.notificationCopy.ENERGY_BRIDGE &&
          deps.notificationCopy.ENERGY_BRIDGE.TITLE && locale === "en") ?
        deps.notificationCopy.ENERGY_BRIDGE.TITLE :
        copy.title;
      const result = await sendMulticast(
          items.map((item) => item.token),
          title,
          copy.body,
          {
            type: "energy_bridge",
            child_id: childId,
            screen: "smart_moment",
          },
      );
      await releaseFailedDeliveries(items, result);
    }
    log.info("Energy bridge fired push sent", {
      childId,
      recipients: deliveries.length,
    });
  } catch (error) {
    log.error("Failed to send energy bridge fired push", {
      childId,
      error,
    });
  }
}

module.exports = {handleEnergyBridgeWrite};
