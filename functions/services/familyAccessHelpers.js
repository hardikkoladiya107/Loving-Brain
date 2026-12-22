const crypto = require("node:crypto");

const INVITE_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

/**
 * Pure helpers for co-parent membership (no Firebase Admin dependency).
 */

/**
 * Normalizes a 6-8 character partner invite code cleanly (strips spaces/dashes/URLs).
 * @param {string|null|undefined} input
 * @return {string}
 */
function normalizeInviteCode(input) {
  let clean = String(input || "").trim();
  if (!clean) return "";
  if (clean.includes("?partnerCode=")) {
    const match = clean.match(/[?&]partnerCode=([^&#]+)/i);
    if (match && match[1]) clean = match[1];
  } else if (clean.includes("/")) {
    clean = clean.split("/").filter(Boolean).pop() || clean;
  }
  return clean.replace(/[\s-]+/g, "").toUpperCase();
}

/**
 * Returns true when input looks like a short alphanumeric partner invite code.
 * @param {string|null|undefined} input
 * @return {boolean}
 */
function isShortPartnerCode(input) {
  const raw = String(input || "").trim();
  if (!raw || raw.includes("@")) return false;
  const code = normalizeInviteCode(raw);
  return /^[A-Z0-9]{6,8}$/.test(code);
}

/**
 * Generates an unambiguous uppercase 6-character partner share code.
 * @param {number} [length]
 * @return {string}
 */
function generatePartnerInviteCode(length = 6) {
  const bytes = crypto.randomBytes(length);
  let out = "";
  for (let i = 0; i < length; i++) {
    out += INVITE_CODE_ALPHABET[bytes[i] % INVITE_CODE_ALPHABET.length];
  }
  return out;
}

/**
 * @param {string|null|undefined} email
 * @return {string}
 */
function normalizeEmail(email) {
  return (email || "").trim().toLowerCase();
}

/**
 * Normalizes a phone number input into compact E.164 format when possible.
 * @param {string|null|undefined} raw
 * @return {string}
 */
function normalizePhone(raw) {
  const trimmed = (raw || "").trim();
  if (!trimmed) return "";
  const cleaned = trimmed.replace(/[\s\-().]/g, "");
  if (/^\+[1-9]\d{6,14}$/.test(cleaned)) {
    return cleaned;
  }
  if (/^[6-9]\d{9}$/.test(cleaned)) {
    return `+91${cleaned}`;
  }
  if (/^\d{8,15}$/.test(cleaned)) {
    return `+${cleaned}`;
  }
  return "";
}

/**
 * @param {string|null|undefined} raw
 * @return {boolean}
 */
function isEmailRecipient(raw) {
  const clean = normalizeEmail(raw);
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(clean);
}

/**
 * @param {string} email
 * @return {string}
 */
function maskEmail(email) {
  const clean = normalizeEmail(email);
  const at = clean.indexOf("@");
  if (at <= 1) return "***";
  return `${clean[0]}***${clean.slice(at)}`;
}

/**
 * @param {string|null|undefined} recipient
 * @return {string}
 */
function maskRecipient(recipient) {
  if (isEmailRecipient(recipient)) {
    return maskEmail(recipient);
  }
  const phone = normalizePhone(recipient);
  if (phone.length >= 4) {
    return `***${phone.slice(-4)}`;
  }
  return "***";
}

/**
 * @param {object|null|undefined} childData
 * @return {string|null}
 */
function resolvePrimaryParentUid(childData) {
  if (!childData) return null;
  if (
    typeof childData.primary_parent_uid === "string" &&
    childData.primary_parent_uid.trim()
  ) {
    return childData.primary_parent_uid.trim();
  }
  const ids = Array.isArray(childData.parent_reference_ids) ?
    childData.parent_reference_ids :
    [];
  if (ids.length === 0) return null;
  return String(ids[0] || "").trim() || null;
}

/**
 * @param {string} role
 * @return {object}
 */
function permissionsForRole(role) {
  const clean = (role || "").trim().toLowerCase();
  const isGrandparent = clean === "grandparent";
  return {
    role: role || "Co-Parent",
    can_view_sleep: true,
    can_view_feeding: !isGrandparent,
    can_view_behaviour: !isGrandparent,
    can_view_health_notes: false,
    can_view_vaccination: false,
    can_view_plans: true,
    can_view_child_essentials: false,
    can_view_family_notes: true,
    can_view_mentor_summaries: false,
  };
}

/**
 * Merges requested pre-invite permissions with explicit role defaults.
 * @param {string} role
 * @param {object|null|undefined} requested
 * @return {object}
 */
function resolvePermissionsForInvite(role, requested) {
  const defaults = permissionsForRole(role);
  if (!requested || typeof requested !== "object") {
    return defaults;
  }
  const boolOr = (val, fallback) =>
    typeof val === "boolean" ? val : fallback;
  return {
    role: defaults.role,
    can_view_sleep: boolOr(
        requested.can_view_sleep ?? requested.canViewSleep,
        defaults.can_view_sleep,
    ),
    can_view_feeding: boolOr(
        requested.can_view_feeding ?? requested.canViewFeeding,
        defaults.can_view_feeding,
    ),
    can_view_behaviour: boolOr(
        requested.can_view_behaviour ?? requested.canViewBehaviour,
        defaults.can_view_behaviour,
    ),
    can_view_health_notes: boolOr(
        requested.can_view_health_notes ?? requested.canViewHealthNotes,
        defaults.can_view_health_notes,
    ),
    can_view_vaccination: boolOr(
        requested.can_view_vaccination ?? requested.canViewVaccination,
        defaults.can_view_vaccination,
    ),
    can_view_plans: boolOr(
        requested.can_view_plans ?? requested.canViewPlans,
        defaults.can_view_plans,
    ),
    can_view_child_essentials: boolOr(
        requested.can_view_child_essentials ??
        requested.canViewChildEssentials,
        defaults.can_view_child_essentials,
    ),
    can_view_family_notes: boolOr(
        requested.can_view_family_notes ?? requested.canViewFamilyNotes,
        defaults.can_view_family_notes,
    ),
    can_view_mentor_summaries: boolOr(
        requested.can_view_mentor_summaries ??
        requested.canViewMentorSummaries,
        defaults.can_view_mentor_summaries,
    ),
  };
}

/**
 * @param {Array<string>} childIds
 * @return {string}
 */
function buildChildrenCsv(childIds) {
  return (childIds || [])
      .map((id) => String(id || "").trim())
      .filter((id) => id.length > 0)
      .join(",");
}

/**
 * @param {object} userData
 * @param {{id: string}} childRef
 * @return {{id: string}|null}
 */
function nextDefaultChild(userData, childRef) {
  const children = Array.isArray(userData.children) ? userData.children : [];
  const remaining = children.filter((ref) => {
    if (!ref) return false;
    const id = typeof ref.id === "string" ? ref.id : String(ref).split("/").pop();
    return id !== childRef.id;
  });
  return remaining.length > 0 ? remaining[0] : null;
}

/**
 * Validates create-invite preconditions (pure).
 * @param {object} input
 * @return {string|null} error code or null when ok
 */
function validateCreateInvite(input) {
  const {
    fromUid,
    fromEmail,
    fromPhone,
    toEmail,
    childIds,
    childrenById,
    pendingInvites,
  } = input;
  if (!fromUid) return "unauthenticated";
  const targetIsEmail = isEmailRecipient(toEmail);
  const cleanRecipient = targetIsEmail ?
    normalizeEmail(toEmail) :
    normalizePhone(toEmail);
  if (!cleanRecipient) return "invalid-argument";
  const uniqueChildIds = [...new Set((childIds || []).map(String).filter(Boolean))];
  if (uniqueChildIds.length === 0) return "invalid-argument";
  if (targetIsEmail && normalizeEmail(fromEmail) === cleanRecipient) {
    return "self-invite";
  }
  if (!targetIsEmail && fromPhone && normalizePhone(fromPhone) === cleanRecipient) {
    return "self-invite";
  }

  for (const childId of uniqueChildIds) {
    const childData = (childrenById && childrenById[childId]) || null;
    if (!childData) return "child-not-found";
    const primary = resolvePrimaryParentUid(childData);
    if (primary !== fromUid) return "not-primary";
    const parentIds = Array.isArray(childData.parent_reference_ids) ?
      childData.parent_reference_ids.map(String) :
      [];
    if (input.inviteeUid && parentIds.includes(input.inviteeUid)) {
      return "already-linked";
    }
  }

  for (const invite of pendingInvites || []) {
    if ((invite.status || "") !== "REQUESTED") continue;
    if (invite.from_uid !== fromUid) continue;
    const existingTarget = isEmailRecipient(invite.to_parent) ?
      normalizeEmail(invite.to_parent) :
      normalizePhone(invite.to_parent);
    if (existingTarget !== cleanRecipient) continue;
    const existingIds = Array.isArray(invite.child_ids) ?
      invite.child_ids.map(String) :
      String(invite.children || "")
          .split(",")
          .map((s) => s.trim())
          .filter(Boolean);
    const overlap = uniqueChildIds.some((id) => existingIds.includes(id));
    if (overlap) return "duplicate-invite";
  }
  return null;
}

/**
 * Why an invite link must not be opened again.
 * Accepted, rejected, cancelled, and past `expires_at` all count as expired.
 * @param {object|null|undefined} invite
 * @param {number} [nowMs]
 * @return {string|null}
 */
function inviteOpenBlockReason(invite, nowMs) {
  if (!invite) return "not-found";
  const status = String(invite.status || "");
  if (status !== "REQUESTED") return "expired";
  if (invite.expires_at) {
    const expiresMs = Date.parse(invite.expires_at);
    if (!Number.isNaN(expiresMs) && expiresMs < (nowMs || Date.now())) {
      return "expired";
    }
  }
  return null;
}

/**
 * Validates accept-invite preconditions (pure).
 * @param {object} invite
 * @param {object} opts
 * @return {string|null}
 */
function validateAcceptInvite(invite, opts) {
  const {uid, userEmail, userPhone, nowMs} = opts;
  if (!uid) return "unauthenticated";
  if (!invite) return "not-found";
  const status = invite.status || "";
  if (status === "ACCEPTED") {
    if (invite.accepted_by_uid === uid || invite.to_uid === uid) {
      return "already-accepted-self";
    }
    return "already-used";
  }
  if (status === "CANCELLED" || status === "REJECTED") {
    return "no-longer-valid";
  }
  if (status !== "REQUESTED") return "no-longer-valid";
  if (invite.expires_at) {
    const expiresMs = Date.parse(invite.expires_at);
    if (!Number.isNaN(expiresMs) && expiresMs < (nowMs || Date.now())) {
      return "expired";
    }
  }
  if (invite.from_uid && invite.from_uid === uid) {
    return "self-invite";
  }
  const isShareCode =
    invite.invite_mode === "share_code" ||
    !String(invite.to_parent || "").trim();
  if (isShareCode) {
    return null;
  }
  const inviteIsEmail = isEmailRecipient(invite.to_parent);
  const invitedEmail = inviteIsEmail ? normalizeEmail(invite.to_parent) : "";
  const loggedEmail = normalizeEmail(userEmail);
  const invitedPhone = !inviteIsEmail ? normalizePhone(invite.to_parent) : "";
  const loggedPhone = normalizePhone(userPhone);
  const emailMatch = invitedEmail && loggedEmail && invitedEmail === loggedEmail;
  const phoneMatch = invitedPhone && loggedPhone && invitedPhone === loggedPhone;
  const uidMatch = invite.to_uid && invite.to_uid === uid;
  if (!emailMatch && !phoneMatch && !uidMatch) return "wrong-account";
  return null;
}

/**
 * Whether unlink is allowed for a target on a child.
 * @param {object} childData
 * @param {string} targetUid
 * @return {string|null} error or null
 */
function validateUnlinkCaregiver(childData, targetUid) {
  const primary = resolvePrimaryParentUid(childData);
  if (primary === targetUid) return "cannot-remove-primary";
  const parentIds = Array.isArray(childData.parent_reference_ids) ?
    childData.parent_reference_ids.map(String) :
    [];
  if (!parentIds.includes(targetUid)) return "not-linked";
  return null;
}

/**
 * Builds parent_reference_ids after accepting onto one child only.
 * Does not replace existing parents.
 * @param {Array<string>} existing
 * @param {string} newUid
 * @return {Array<string>}
 */
function parentIdsAfterAccept(existing, newUid) {
  const list = Array.isArray(existing) ? existing.map(String) : [];
  if (!list.includes(newUid)) list.push(newUid);
  return list;
}

/**
 * Whether to set default_child on accept.
 * @param {object} userData
 * @return {boolean}
 */
function shouldSetDefaultChildOnAccept(userData) {
  const def = userData && userData.default_child;
  if (def == null) return true;
  if (typeof def === "object" && def.id) return false;
  if (typeof def === "string" && def.length > 0) return false;
  return true;
}

/**
 * Whether partner_user_id should be cleared on unlink.
 * @param {object} userData
 * @param {string} removedUid
 * @return {boolean}
 */
function shouldClearPartnerUserId(userData, removedUid) {
  return !!(userData && userData.partner_user_id === removedUid);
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
  nextDefaultChild,
  validateCreateInvite,
  inviteOpenBlockReason,
  validateAcceptInvite,
  validateUnlinkCaregiver,
  parentIdsAfterAccept,
  shouldSetDefaultChildOnAccept,
  shouldClearPartnerUserId,
};
