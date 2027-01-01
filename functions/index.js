/**
 * Firebase Cloud Functions â€“ entry point.
 *
 * Exports:
 * - Triggers: onRoutineWrite, onSharedEventWrite (Firestore â†’ Cloud Tasks)
 * - HTTP: sendScheduledNotification (Tasks â†’ FCM), sendNotificationToAll,
 *   sendPushNotification
 *
 * See functions/README.md for folder structure and flow.
 */
const {setGlobalOptions} = require("firebase-functions/v2");

// Double Gen-2 CPU/memory defaults to eliminate cold-start stalls across
// auth, care-partner, and family callables while preserving us-central1 URLs.
setGlobalOptions({
  memory: "512MiB",
  timeoutSeconds: 60,
});

const {
  sendScheduledNotification,
  sendNotificationToAll,
  sendPushNotification,
} = require("./controllers/notificationController");
const {onRoutineWrite} = require("./triggers/routineTriggers");
const {onSharedEventWrite} = require("./triggers/eventTriggers");
const {onEnergyBridgeWrite} = require("./triggers/energyBridgeTriggers");
const {onEnergyBridgeSchedule} = require(
    "./triggers/energyBridgeSchedulerTriggers",
);
const {onUserDelete} = require("./triggers/userTriggers");
const {
  sendEmailOtp,
  verifyEmailOtp,
  sendInvitationEmail,
  resolveAuthIdentity,
} = require("./controllers/authController");
const {
  brainyChat,
  transcribeAudio,
  brainySpeak,
  purgeExpiredBrainyConversations,
} = require("./controllers/brainyController");
const {
  createCoParentInvitation,
  createCoParentCode,
  getInvitationPreview,
  acceptInvitation,
  rejectInvitation,
  cancelInvitation,
  revokeCaregiver,
  leaveChild,
  removeChild,
  deleteMyAccount,
  adminDeleteUser,
  resendInvitationEmail,
  transferActiveLogger,
} = require("./controllers/familyController");
const {
  previewPartnerCode,
  validateAndRedeemPartnerCode,
  activatePersonalCarePass,
  unlinkClinicPartner,
  syncChildCareEvents,
  updateCareEventStatus,
  updateCareVisitAndDoses,
  createExpertBooking,
  completeExpertBooking,
  processCarePartnerNotifications,
  getPilotConfig,
  getAdminPilotConfig,
  updatePilotConfig,
} = require("./controllers/carePartnerController");
const {
  createPaymentOrder,
  verifyPaymentAndActivate,
  restoreMembershipEntitlements,
  updatePlusRenewalPreference,
  paymentWebhook,
} = require("./controllers/paymentController");

exports.sendScheduledNotification = sendScheduledNotification;
exports.sendNotificationToAll = sendNotificationToAll;
exports.sendPushNotification = sendPushNotification;
exports.onRoutineWrite = onRoutineWrite;
exports.onSharedEventWrite = onSharedEventWrite;
exports.onEnergyBridgeWrite = onEnergyBridgeWrite;
exports.onEnergyBridgeSchedule = onEnergyBridgeSchedule;
exports.onUserDelete = onUserDelete;
exports.sendEmailOtp = sendEmailOtp;
exports.verifyEmailOtp = verifyEmailOtp;
exports.sendInvitationEmail = sendInvitationEmail;
exports.resolveAuthIdentity = resolveAuthIdentity;
exports.brainyChat = brainyChat;
exports.transcribeAudio = transcribeAudio;
exports.brainySpeak = brainySpeak;
exports.purgeExpiredBrainyConversations = purgeExpiredBrainyConversations;
exports.createCoParentInvitation = createCoParentInvitation;
exports.createCoParentCode = createCoParentCode;
exports.getInvitationPreview = getInvitationPreview;
exports.acceptInvitation = acceptInvitation;
exports.rejectInvitation = rejectInvitation;
exports.cancelInvitation = cancelInvitation;
exports.revokeCaregiver = revokeCaregiver;
exports.leaveChild = leaveChild;
exports.removeChild = removeChild;
exports.deleteMyAccount = deleteMyAccount;
exports.adminDeleteUser = adminDeleteUser;
exports.resendInvitationEmail = resendInvitationEmail;
exports.transferActiveLogger = transferActiveLogger;
exports.previewPartnerCode = previewPartnerCode;
exports.validateAndRedeemPartnerCode = validateAndRedeemPartnerCode;
exports.activatePersonalCarePass = activatePersonalCarePass;
exports.unlinkClinicPartner = unlinkClinicPartner;
exports.syncChildCareEvents = syncChildCareEvents;
exports.updateCareEventStatus = updateCareEventStatus;
exports.updateCareVisitAndDoses = updateCareVisitAndDoses;
exports.createExpertBooking = createExpertBooking;
exports.completeExpertBooking = completeExpertBooking;
exports.processCarePartnerNotifications = processCarePartnerNotifications;
exports.getPilotConfig = getPilotConfig;
exports.getAdminPilotConfig = getAdminPilotConfig;
exports.updatePilotConfig = updatePilotConfig;
exports.createPaymentOrder = createPaymentOrder;
exports.verifyPaymentAndActivate = verifyPaymentAndActivate;
exports.restoreMembershipEntitlements = restoreMembershipEntitlements;
exports.updatePlusRenewalPreference = updatePlusRenewalPreference;
exports.paymentWebhook = paymentWebhook;

