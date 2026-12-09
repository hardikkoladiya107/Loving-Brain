/**
 * Pure domain helpers for Clinic Care Partner ARR Layer, Care Pass
 * entitlements, Vaccination & Routine Care schedule computation,
 * and Expert Booking commissions.
 */

const DAY_MS = 24 * 60 * 60 * 1000;
const EXPIRING_SOON_WINDOW_DAYS = 15;
const DEFAULT_COMMISSION_RATE = 0.2;

const DEFAULT_SPONSORED_PROGRAMS = [
  "foundations_newborn_lactation",
  "growth_sleep_routine",
  "sleep_reset_6w",
];

/**
 * Default backend-configurable vaccination and routine care schedule (0-3y).
 * Stored in Firestore `vaccination_schedules/DEFAULT` so clinical/science
 * teams can edit labels and age windows without releasing a new app build.
 */
const DEFAULT_VACCINATION_MILESTONES = [
  {
    care_event_id: "vac_birth",
    care_event_type: "vaccination",
    display_label: "Birth vaccines & newborn check",
    description: "BCG, OPV-0, and Hep-B birth dose review with your doctor.",
    start_days: 0,
    end_days: 14,
    due_soon_days_before: 7,
  },
  {
    care_event_id: "vac_6w",
    care_event_type: "vaccination",
    display_label: "6-week routine care & vaccines",
    description:
      "6-week growth check and primary DTwP/DTaP, IPV, Hib, Hep-B, PCV, RV.",
    start_days: 38,
    end_days: 56,
    due_soon_days_before: 10,
  },
  {
    care_event_id: "vac_10w",
    care_event_type: "vaccination",
    display_label: "10-week vaccines & check-in",
    description: "Second primary dose window around 10 weeks.",
    start_days: 66,
    end_days: 84,
    due_soon_days_before: 10,
  },
  {
    care_event_id: "vac_14w",
    care_event_type: "vaccination",
    display_label: "14-week vaccines & check-in",
    description: "Third primary dose window around 14 weeks.",
    start_days: 94,
    end_days: 112,
    due_soon_days_before: 10,
  },
  {
    care_event_id: "vac_6m",
    care_event_type: "routine_check",
    display_label: "6-month developmental & feeding review",
    description:
      "Solids readiness, growth check, and influenza dose window.",
    start_days: 170,
    end_days: 205,
    due_soon_days_before: 14,
  },
  {
    care_event_id: "vac_9m",
    care_event_type: "vaccination",
    display_label: "9-month vaccines (MMR / Typhoid)",
    description: "9-month MMR-1 and routine growth review.",
    start_days: 260,
    end_days: 300,
    due_soon_days_before: 14,
  },
  {
    care_event_id: "vac_12m",
    care_event_type: "vaccination",
    display_label: "12-month check-up & Hepatitis A",
    description: "1-year milestone review and Hep-A / PCV booster window.",
    start_days: 350,
    end_days: 395,
    due_soon_days_before: 14,
  },
  {
    care_event_id: "vac_15m",
    care_event_type: "vaccination",
    display_label: "15-month MMR-2 & Varicella",
    description: "15-month immunization and toddler check-in.",
    start_days: 440,
    end_days: 485,
    due_soon_days_before: 14,
  },
  {
    care_event_id: "vac_18m",
    care_event_type: "vaccination",
    display_label: "18-month booster & developmental check",
    description: "18-month boosters and communication/sleep review.",
    start_days: 530,
    end_days: 580,
    due_soon_days_before: 14,
  },
  {
    care_event_id: "care_24m",
    care_event_type: "milestone_review",
    display_label: "2-year routine check & boosters",
    description: "Annual pediatric growth, speech, and booster review.",
    start_days: 710,
    end_days: 770,
    due_soon_days_before: 21,
  },
  {
    care_event_id: "care_36m",
    care_event_type: "milestone_review",
    display_label: "3-year routine pediatric review",
    description: "3-year growth, vision, and preschool readiness review.",
    start_days: 1075,
    end_days: 1140,
    due_soon_days_before: 21,
  },
];

/**
 * Extracts and normalizes a clinic partner code from plain text or URL/QR.
 * @param {string} rawInput
 * @return {string}
 */
function normalizePartnerCode(rawInput) {
  if (!rawInput || typeof rawInput !== "string") {
    return "";
  }
  const trimmed = rawInput.trim();
  if (!trimmed) {
    return "";
  }
  if (trimmed.includes("://") || trimmed.includes("code=")) {
    try {
      const parsed = new URL(trimmed);
      const queryCode = parsed.searchParams.get("code");
      if (queryCode && queryCode.trim()) {
        return queryCode.trim().toUpperCase();
      }
      const segments = parsed.pathname.split("/").filter(Boolean);
      if (segments.length > 0) {
        return segments[segments.length - 1].trim().toUpperCase();
      }
    } catch (_) {
      const match = trimmed.match(/code=([A-Za-z0-9_-]+)/i);
      if (match && match[1]) {
        return match[1].trim().toUpperCase();
      }
    }
  }
  return trimmed.replace(/\s+/g, "").toUpperCase();
}

/**
 * Converts Firestore Timestamp, Date, ISO string, or null to Date.
 * @param {*} raw
 * @return {Date|null}
 */
function toDateOrNull(raw) {
  if (!raw) return null;
  if (raw instanceof Date) {
    return Number.isNaN(raw.getTime()) ? null : raw;
  }
  if (typeof raw.toDate === "function") {
    const dt = raw.toDate();
    return Number.isNaN(dt.getTime()) ? null : dt;
  }
  if (typeof raw === "string" || typeof raw === "number") {
    const dt = new Date(raw);
    return Number.isNaN(dt.getTime()) ? null : dt;
  }
  return null;
}

/**
 * Validates partner code and clinic contract without throwing.
 * @param {object} params
 * @return {object}
 */
function validatePartnerCodeRecord({codeDoc, clinicDoc, now = new Date()}) {
  if (!codeDoc) {
    return {
      ok: false,
      reason: "invalid-code",
      message:
        "We could not recognize that partner code. Please check it or " +
        "continue without a code.",
    };
  }
  const codeStatus = String(codeDoc.status || "").toLowerCase();
  if (codeStatus !== "active") {
    return {
      ok: false,
      reason:
        codeStatus === "exhausted" ? "pass-exhausted" : "invalid-code",
      message:
        codeStatus === "exhausted" ?
          "All sponsored passes for this code have been claimed. You can " +
          "continue in Direct mode without any charge." :
          "This partner code is no longer active. Please check with your " +
          "clinic or continue without a code.",
    };
  }

  const codeExpiry = toDateOrNull(codeDoc.expires_at);
  if (codeExpiry && codeExpiry.getTime() <= now.getTime()) {
    return {
      ok: false,
      reason: "code-expired",
      message:
        "This partner code has expired. Please check with your clinic or " +
        "continue without a code.",
    };
  }

  const maxRedemptions =
    typeof codeDoc.max_redemptions === "number" ?
      codeDoc.max_redemptions :
      null;
  const redemptionsCount =
    typeof codeDoc.redemptions_count === "number" ?
      codeDoc.redemptions_count :
      0;
  if (maxRedemptions !== null && redemptionsCount >= maxRedemptions) {
    return {
      ok: false,
      reason: "pass-exhausted",
      message:
        "This clinic Care Pass allocation is currently full. You can " +
        "continue in Direct mode without being charged.",
    };
  }

  if (!clinicDoc || clinicDoc.active !== true ||
      clinicDoc.contract_active !== true) {
    return {
      ok: false,
      reason: "contract-inactive",
      message:
        "This clinic partnership is currently inactive. Your account and " +
        "child history remain safe in Direct mode.",
    };
  }

  const contractExpiry = toDateOrNull(clinicDoc.contract_expires_at);
  if (contractExpiry && contractExpiry.getTime() <= now.getTime()) {
    return {
      ok: false,
      reason: "contract-inactive",
      message:
        "This clinic contract is currently inactive. Your account and " +
        "child history remain safe in Direct mode.",
    };
  }

  return {ok: true};
}

/**
 * Computes Care Pass effective state and remaining days.
 * @param {object} params
 * @return {object}
 */
function computeCarePassStatus({passData, now = new Date()}) {
  if (!passData) {
    return {
      status: "direct_free",
      daysRemaining: null,
      isSponsoredActive: false,
    };
  }
  const rawStatus = String(passData.status || "").toLowerCase();
  if (rawStatus === "unlinked") {
    return {
      status: "unlinked",
      daysRemaining: null,
      isSponsoredActive: false,
    };
  }
  const passType = String(passData.pass_type || "direct_free");
  if (passType === "direct_free") {
    return {
      status: "direct_free",
      daysRemaining: null,
      isSponsoredActive: false,
    };
  }
  const expiresAt = toDateOrNull(passData.expires_at);
  if (!expiresAt) {
    return {
      status: "active",
      daysRemaining: null,
      isSponsoredActive: true,
    };
  }
  const diffMs = expiresAt.getTime() - now.getTime();
  const daysRemaining = Math.ceil(diffMs / DAY_MS);
  if (diffMs <= 0) {
    return {
      status: "expired",
      daysRemaining: 0,
      isSponsoredActive: false,
    };
  }
  if (daysRemaining <= EXPIRING_SOON_WINDOW_DAYS) {
    return {
      status: "expiring_soon",
      daysRemaining,
      isSponsoredActive: true,
    };
  }
  return {
    status: "active",
    daysRemaining,
    isSponsoredActive: true,
  };
}

/**
 * Computes age-based vaccination and routine care events without inventing
 * exact appointment dates or overwriting parent confirmations.
 * @param {object} params
 * @return {Array<object>}
 */
function computeChildCareEvents({
  childId,
  familyId,
  dobOrEdd,
  isExpectedDueDate = false,
  scheduleRegion = "DEFAULT",
  milestones = DEFAULT_VACCINATION_MILESTONES,
  existingEventsById = {},
  clinicPartner = null,
  now = new Date(),
}) {
  const anchorDate = toDateOrNull(dobOrEdd);
  if (!anchorDate || !childId) {
    return [];
  }
  const bookingUrl = clinicPartner ?
    (clinicPartner.booking_url || clinicPartner.whatsapp_url ||
      (clinicPartner.phone ? `tel:${clinicPartner.phone}` : null)) :
    null;
  const partnerClinicId =
    clinicPartner && clinicPartner.clinic_partner_id ?
      clinicPartner.clinic_partner_id :
      null;

  // Expecting parent (EDD in the future): schedule a single prenatal newborn
  // preparation reminder instead of post-birth vaccination dates.
  if (isExpectedDueDate && anchorDate.getTime() > now.getTime()) {
    const existing = existingEventsById["prenatal_newborn_prep"] || {};
    const status = existing.status === "completed" ||
      existing.status === "booked" ||
      existing.status === "postponed" ?
      existing.status :
      "upcoming";
    return [
      {
        child_id: childId,
        family_id: familyId,
        dob_or_edd: anchorDate,
        schedule_region: scheduleRegion,
        care_event_id: "prenatal_newborn_prep",
        care_event_type: "routine_check",
        recommended_window_start: anchorDate,
        recommended_window_end: new Date(anchorDate.getTime() + 14 * DAY_MS),
        display_label: "Newborn arrival & first clinic visit prep",
        description:
          "After baby arrives, update DOB to activate age-based care windows.",
        status,
        confirmed_date: existing.confirmed_date || null,
        confirmation_source: existing.confirmation_source || "parent",
        partner_clinic_id: partnerClinicId,
        booking_url: bookingUrl,
        last_reminder_sent_at: existing.last_reminder_sent_at || null,
        next_reminder_at: toDateOrNull(existing.next_reminder_at),
      },
    ];
  }

  const results = [];
  for (const milestone of milestones) {
    const eventId = String(milestone.care_event_id || "");
    if (!eventId) continue;
    const startDays = Number(milestone.start_days || 0);
    const endDays = Number(milestone.end_days || startDays + 14);
    const dueSoonDaysBefore = Number(milestone.due_soon_days_before || 14);

    const windowStart = new Date(anchorDate.getTime() + startDays * DAY_MS);
    const windowEnd = new Date(anchorDate.getTime() + endDays * DAY_MS);
    const dueSoonStart = new Date(
        windowStart.getTime() - dueSoonDaysBefore * DAY_MS,
    );

    const existing = existingEventsById[eventId] || {};
    const existingStatus = String(existing.status || "");
    const existingNextReminder = toDateOrNull(existing.next_reminder_at);
    const postponedReminderDue =
      existingStatus === "postponed" &&
      existingNextReminder &&
      existingNextReminder.getTime() <= now.getTime();

    const isParentPreserved =
      existingStatus === "completed" ||
      existingStatus === "booked" ||
      (existingStatus === "postponed" && !postponedReminderDue);

    let status;
    if (isParentPreserved) {
      status = existingStatus;
    } else if (existingStatus === "unknown") {
      // Preserve parent "Not yet" marker without resetting to upcoming.
      status = "unknown";
    } else if (
      now.getTime() >= dueSoonStart.getTime() &&
      now.getTime() <= windowEnd.getTime()
    ) {
      status = "due_soon";
    } else if (now.getTime() < dueSoonStart.getTime()) {
      status = "upcoming";
    } else {
      status = "unknown";
    }

    // Keep upcoming events bounded to relevant near-term window (within 90d)
    // unless already preserved/booked/completed/due_soon/unknown.
    const daysUntilWindow = (windowStart.getTime() - now.getTime()) / DAY_MS;
    if (status === "upcoming" && daysUntilWindow > 90 && !isParentPreserved) {
      continue;
    }

    const keepConfirmedDate =
      status === "booked" ||
      status === "completed" ||
      (status === "postponed" && Boolean(existing.confirmed_date));

    results.push({
      child_id: childId,
      family_id: familyId,
      dob_or_edd: anchorDate,
      schedule_region: scheduleRegion,
      care_event_id: eventId,
      care_event_type: String(milestone.care_event_type || "vaccination"),
      recommended_window_start: windowStart,
      recommended_window_end: windowEnd,
      display_label: String(milestone.display_label || eventId),
      description: String(milestone.description || ""),
      status,
      confirmed_date: keepConfirmedDate ?
        (existing.confirmed_date || null) :
        null,
      confirmation_source: existing.confirmation_source || "parent",
      partner_clinic_id: partnerClinicId,
      booking_url: bookingUrl,
      last_reminder_sent_at: existing.last_reminder_sent_at || null,
      next_reminder_at: postponedReminderDue ?
        now :
        (existingNextReminder ||
          (status === "due_soon" ? now : dueSoonStart)),
    });
  }
  return results;
}

/**
 * Calculates LovingBrain commission for a paid 1-on-1 expert booking.
 * @param {object} params
 * @return {object}
 */
function calculateExpertCommission({
  amount,
  commissionRate = DEFAULT_COMMISSION_RATE,
}) {
  const cleanAmount = Math.max(0, Number(amount) || 0);
  const cleanRate = Math.min(1, Math.max(0, Number(commissionRate) || 0));
  const commissionAmount = Math.round(cleanAmount * cleanRate * 100) / 100;
  return {
    commissionRate: cleanRate,
    commissionAmount,
  };
}

module.exports = {
  DAY_MS,
  EXPIRING_SOON_WINDOW_DAYS,
  DEFAULT_COMMISSION_RATE,
  DEFAULT_SPONSORED_PROGRAMS,
  DEFAULT_VACCINATION_MILESTONES,
  normalizePartnerCode,
  toDateOrNull,
  validatePartnerCodeRecord,
  computeCarePassStatus,
  computeChildCareEvents,
  calculateExpertCommission,
};
