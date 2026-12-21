/**
 * Pure domain helpers for Clinic Care Partner ARR Layer, Care Pass
 * entitlements, Vaccination & Routine Care v3 (Visit vs Dose) engine,
 * and Expert Booking commissions.
 */

const DAY_MS = 24 * 60 * 60 * 1000;
const EXPIRING_SOON_WINDOW_DAYS = 15;
const DEFAULT_COMMISSION_RATE = 0.2;

const DEFAULT_SCHEDULE_VERSION = "IN-UIP-2025-26";
const DEFAULT_SCHEDULE_SOURCE_REFERENCE =
  "MoHFW Annual Report 2025–2026 & Universal Immunization Programme (UIP)";

const VALID_VISIT_STATUSES = [
  "not_booked",
  "booked",
  "attended",
  "not_yet",
  "rescheduled",
];

const VALID_DOSE_STATUSES = [
  "given",
  "deferred",
  "not_given",
  "unknown",
];

const LEGACY_STAGE_ID_MAP = {
  vac_birth: "birth",
  vac_6w: "6w",
  vac_10w: "10w",
  vac_14w: "14w",
  vac_9m: "9_12m",
};

const DEFAULT_SPONSORED_PROGRAMS = [
  "foundations_newborn_lactation",
  "growth_sleep_routine",
  "sleep_reset_6w",
];

/**
 * Official Government of India (MoHFW UIP 2025-26) 0-3y schedule stored in
 * `vaccination_schedules` so clinical teams can edit or version without app
 * releases. Japanese Encephalitis (JE-1/JE-2) stays endemic/OFF by default.
 */
const DEFAULT_VACCINATION_MILESTONES = [
  {
    stage_id: "birth",
    care_event_id: "birth",
    care_event_type: "vaccination",
    display_label: "Birth Vaccination & Newborn Check",
    description:
      "BCG, Hepatitis B birth dose, and OPV-0 with newborn check-up.",
    start_days: 0,
    age_start_days: 0,
    end_days: 15,
    age_end_days: 15,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "bcg",
        display_name: "BCG",
        timing_rule: "At birth; if missed, can be given up to 1 year",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "hep_b_birth",
        display_name: "Hepatitis B birth dose",
        timing_rule: "At birth; as early as possible within 24 hours",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "opv_0",
        display_name: "OPV-0",
        timing_rule: "At birth; as early as possible within first 15 days",
        applicability: "all",
        active: true,
      },
    ],
  },
  {
    stage_id: "6w",
    care_event_id: "6w",
    care_event_type: "vaccination",
    display_label: "6-Week Vaccination & Check-up",
    description:
      "6-week growth check and primary OPV-1, Pentavalent-1, RVV-1, fIPV-1, PCV-1.",
    start_days: 42,
    age_start_days: 42,
    end_days: 63,
    age_end_days: 63,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "opv_1",
        display_name: "OPV-1",
        timing_rule: "6 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "penta_1",
        display_name: "Pentavalent-1",
        timing_rule: "6 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "rvv_1",
        display_name: "Rotavirus (RVV)-1",
        timing_rule: "6 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "fipv_1",
        display_name: "fIPV-1",
        timing_rule: "6 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "pcv_1",
        display_name: "PCV-1",
        timing_rule: "6 weeks",
        applicability: "all",
        active: true,
      },
    ],
  },
  {
    stage_id: "10w",
    care_event_id: "10w",
    care_event_type: "vaccination",
    display_label: "10-Week Vaccination & Check-up",
    description:
      "10-week clinic check and OPV-2, Pentavalent-2, RVV-2.",
    start_days: 70,
    age_start_days: 70,
    end_days: 91,
    age_end_days: 91,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "opv_2",
        display_name: "OPV-2",
        timing_rule: "10 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "penta_2",
        display_name: "Pentavalent-2",
        timing_rule: "10 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "rvv_2",
        display_name: "RVV-2",
        timing_rule: "10 weeks",
        applicability: "all",
        active: true,
      },
    ],
  },
  {
    stage_id: "14w",
    care_event_id: "14w",
    care_event_type: "vaccination",
    display_label: "14-Week Vaccination & Check-up",
    description:
      "14-week primary completion: OPV-3, Pentavalent-3, RVV-3, fIPV-2, PCV-2.",
    start_days: 98,
    age_start_days: 98,
    end_days: 126,
    age_end_days: 126,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "opv_3",
        display_name: "OPV-3",
        timing_rule: "14 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "penta_3",
        display_name: "Pentavalent-3",
        timing_rule: "14 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "rvv_3",
        display_name: "RVV-3",
        timing_rule: "14 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "fipv_2",
        display_name: "fIPV-2",
        timing_rule: "14 weeks",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "pcv_2",
        display_name: "PCV-2",
        timing_rule: "14 weeks",
        applicability: "all",
        active: true,
      },
    ],
  },
  {
    stage_id: "9_12m",
    care_event_id: "9_12m",
    care_event_type: "vaccination",
    display_label: "9–12 Month Vaccines & Vitamin A",
    description:
      "MR-1, PCV Booster, fIPV-3, and Vitamin A (1st dose at 9 months).",
    start_days: 270,
    age_start_days: 270,
    end_days: 365,
    age_end_days: 365,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "mr_1",
        display_name: "MR-1",
        timing_rule: "9–12 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "pcv_booster",
        display_name: "PCV Booster",
        timing_rule: "9–12 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "fipv_3",
        display_name: "fIPV-3",
        timing_rule: "9–12 months — current MoHFW 2025–26 schedule",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "vit_a_1",
        display_name: "Vitamin A — 1st dose",
        timing_rule: "At 9 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "je_1",
        display_name: "JE-1",
        timing_rule: "9–12 months — only where applicable / endemic",
        applicability: "endemic",
        active: true,
      },
    ],
  },
  {
    stage_id: "16_24m",
    care_event_id: "16_24m",
    care_event_type: "vaccination",
    display_label: "16–24 Month Boosters & Vitamin A",
    description:
      "MR-2, DPT Booster-1, OPV Booster, and Vitamin A 2nd dose (16–18 months).",
    start_days: 480,
    age_start_days: 480,
    end_days: 730,
    age_end_days: 730,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "mr_2",
        display_name: "MR-2",
        timing_rule: "16–24 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "dpt_booster_1",
        display_name: "DPT Booster-1",
        timing_rule: "16–24 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "opv_booster",
        display_name: "OPV Booster",
        timing_rule: "16–24 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "vit_a_2",
        display_name: "Vitamin A — 2nd dose",
        timing_rule: "16–18 months, then every 6 months",
        applicability: "all",
        active: true,
      },
      {
        dose_id: "je_2",
        display_name: "JE-2",
        timing_rule: "16–24 months — only where applicable / endemic",
        applicability: "endemic",
        active: true,
      },
    ],
  },
  {
    stage_id: "vit_a_24m",
    care_event_id: "vit_a_24m",
    care_event_type: "routine_check",
    display_label: "24-Month Vitamin A (3rd Dose) & Review",
    description:
      "6-monthly Vitamin A continuation and 2-year growth review.",
    start_days: 730,
    age_start_days: 730,
    end_days: 760,
    age_end_days: 760,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "vit_a_3",
        display_name: "Vitamin A — 3rd dose",
        timing_rule: "6 months after 2nd dose (24 months)",
        applicability: "all",
        active: true,
      },
    ],
  },
  {
    stage_id: "vit_a_30m",
    care_event_id: "vit_a_30m",
    care_event_type: "routine_check",
    display_label: "30-Month Vitamin A (4th Dose) & Review",
    description:
      "6-monthly Vitamin A continuation and developmental check.",
    start_days: 912,
    age_start_days: 912,
    end_days: 942,
    age_end_days: 942,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "vit_a_4",
        display_name: "Vitamin A — 4th dose",
        timing_rule: "Every 6 months (30 months)",
        applicability: "all",
        active: true,
      },
    ],
  },
  {
    stage_id: "vit_a_36m",
    care_event_id: "vit_a_36m",
    care_event_type: "milestone_review",
    display_label: "36-Month Vitamin A (5th Dose) & Review",
    description:
      "3-year Vitamin A continuation and preschool pediatric review.",
    start_days: 1095,
    age_start_days: 1095,
    end_days: 1125,
    age_end_days: 1125,
    due_soon_days_before: 14,
    items: [
      {
        dose_id: "vit_a_5",
        display_name: "Vitamin A — 5th dose",
        timing_rule: "Every 6 months (36 months)",
        applicability: "all",
        active: true,
      },
    ],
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
 * Filters stage items for applicability.
 * Conditional endemic items (e.g. JE-1/JE-2) remain OFF unless jeEnabled
 * is true for the active schedule / region. Optional items never enter
 * mandatory routine reminder state.
 * @param {Array<object>} items
 * @param {object} options
 * @return {Array<object>}
 */
function filterApplicableItems(items = [], {jeEnabled = false} = {}) {
  if (!Array.isArray(items)) return [];
  const result = [];
  for (const raw of items) {
    if (!raw || raw.active === false) continue;
    const doseId = String(raw.dose_id || "").trim();
    if (!doseId) continue;
    const applicability = String(raw.applicability || "all")
        .trim()
        .toLowerCase();
    if (applicability === "optional") continue;
    if (applicability === "endemic" && !jeEnabled) continue;
    result.push({
      dose_id: doseId,
      display_name: String(raw.display_name || doseId),
      timing_rule: String(raw.timing_rule || ""),
      applicability,
      active: true,
    });
  }
  return result;
}

/**
 * Computes separate dose-level and stage-level status so clinic attendance
 * NEVER closes a stage prematurely while deferred/open doses remain.
 * @param {object} params
 * @return {object}
 */
function computeStageAndDoseState({
  items = [],
  existing = {},
  visitStatus = "not_booked",
  legacyStatus = "",
}) {
  const rawDoseMap =
    existing && typeof existing.dose_status_map === "object" &&
    existing.dose_status_map !== null ?
      existing.dose_status_map :
      {};
  const rawDoseGivenAt =
    existing && typeof existing.dose_given_at === "object" &&
    existing.dose_given_at !== null ?
      existing.dose_given_at :
      {};
  const rawDoseFollowups =
    existing && typeof existing.dose_followup_dates === "object" &&
    existing.dose_followup_dates !== null ?
      existing.dose_followup_dates :
      {};

  const normalizedDoseMap = {};
  const normalizedDoseGivenAt = {};
  const normalizedDoseFollowups = {};
  const deferredDoseIds = [];

  // Preserve explicitly recorded legacy single-status completion ONLY when
  // no per-dose map was ever created (pre-v3 migration safety).
  const hasExplicitDoseMap = Object.keys(rawDoseMap).length > 0;
  const legacyAllGiven = !hasExplicitDoseMap && legacyStatus === "completed";

  for (const item of items) {
    const id = item.dose_id;
    let dStatus = String(rawDoseMap[id] || "").toLowerCase();
    if (!VALID_DOSE_STATUSES.includes(dStatus)) {
      dStatus = legacyAllGiven ? "given" : "unknown";
    }
    normalizedDoseMap[id] = dStatus;

    if (dStatus === "given") {
      const gDate =
        toDateOrNull(rawDoseGivenAt[id]) ||
        (legacyAllGiven ? toDateOrNull(existing.confirmed_date) : null);
      if (gDate) {
        normalizedDoseGivenAt[id] = gDate;
      }
    } else {
      // Deferred or unresolved after attended visit or explicit deferral
      if (dStatus === "deferred" || dStatus === "not_given" ||
          visitStatus === "attended" || hasExplicitDoseMap) {
        deferredDoseIds.push(id);
      }
      const fDate = toDateOrNull(rawDoseFollowups[id]);
      if (fDate) {
        normalizedDoseFollowups[id] = fDate;
      }
    }
  }

  let stageStatus = "open";
  if (items.length === 0) {
    stageStatus = (legacyStatus === "completed" || visitStatus === "attended") ?
      "complete" :
      "open";
  } else {
    const givenCount = items.filter(
        (it) => normalizedDoseMap[it.dose_id] === "given",
    ).length;
    if (givenCount === items.length) {
      stageStatus = "complete";
    } else if (
      givenCount > 0 ||
      visitStatus === "attended" ||
      deferredDoseIds.length > 0
    ) {
      stageStatus = "partially_complete";
    } else {
      stageStatus = "open";
    }
  }

  return {
    doseStatusMap: normalizedDoseMap,
    doseGivenAt: normalizedDoseGivenAt,
    doseFollowupDates: normalizedDoseFollowups,
    deferredDoseIds,
    stageStatus,
  };
}

/**
 * Computes age-based vaccination and routine care stages with separate
 * clinic visit attendance and individual vaccine dose statuses.
 * Never invents appointment or catch-up dates.
 * @param {object} params
 * @return {Array<object>}
 */
function computeChildCareEvents({
  childId,
  familyId,
  dobOrEdd,
  isExpectedDueDate = false,
  scheduleRegion = "DEFAULT",
  scheduleVersion = DEFAULT_SCHEDULE_VERSION,
  sourceReference = DEFAULT_SCHEDULE_SOURCE_REFERENCE,
  jeEnabled = false,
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

  // Expecting parent (EDD in the future): schedule single prenatal newborn
  // preparation reminder instead of post-birth vaccination stages.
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
        schedule_version: scheduleVersion,
        source_reference: sourceReference,
        je_enabled: Boolean(jeEnabled),
        stage_id: "prenatal_newborn_prep",
        care_event_id: "prenatal_newborn_prep",
        care_event_type: "routine_check",
        recommended_window_start: anchorDate,
        recommended_window_end: new Date(anchorDate.getTime() + 14 * DAY_MS),
        display_label: "Newborn arrival & first clinic visit prep",
        description:
          "After baby arrives, update DOB to activate age-based care windows.",
        items: [],
        visit_status: status === "completed" ?
          "attended" :
          (status === "booked" ?
            "booked" :
            (status === "postponed" ? "rescheduled" : "not_booked")),
        visit_attended_at: toDateOrNull(existing.visit_attended_at),
        confirmed_appointment_at:
          toDateOrNull(existing.confirmed_appointment_at) ||
          toDateOrNull(existing.confirmed_date),
        dose_status_map: {},
        dose_given_at: {},
        dose_followup_dates: {},
        deferred_dose_ids: [],
        clinic_confirmed_followup_at: null,
        stage_status: status === "completed" ? "complete" : "open",
        status,
        confirmed_date: toDateOrNull(existing.confirmed_date),
        confirmation_source: existing.confirmation_source || "parent",
        partner_clinic_id: partnerClinicId,
        booking_url: bookingUrl,
        last_reminder_sent_at: toDateOrNull(existing.last_reminder_sent_at),
        next_reminder_at: toDateOrNull(existing.next_reminder_at),
      },
    ];
  }

  const results = [];
  for (const milestone of milestones) {
    const stageId = String(
        milestone.stage_id || milestone.care_event_id || "",
    );
    if (!stageId) continue;

    const startDays = Number(
        milestone.age_start_days ?? milestone.start_days ?? 0,
    );
    const endDays = Number(
        milestone.age_end_days ?? milestone.end_days ?? startDays + 14,
    );
    const dueSoonDaysBefore = Number(milestone.due_soon_days_before ?? 14);

    const windowStart = new Date(anchorDate.getTime() + startDays * DAY_MS);
    const windowEnd = new Date(anchorDate.getTime() + endDays * DAY_MS);
    const previewStart = new Date(
        windowStart.getTime() - dueSoonDaysBefore * DAY_MS,
    );

    const legacyAlias = Object.keys(LEGACY_STAGE_ID_MAP).find(
        (oldId) => LEGACY_STAGE_ID_MAP[oldId] === stageId,
    );
    const existing =
      existingEventsById[stageId] ||
      (legacyAlias ? existingEventsById[legacyAlias] : null) ||
      {};

    const applicableItems = filterApplicableItems(milestone.items || [], {
      jeEnabled,
    });

    const existingStatus = String(existing.status || "").toLowerCase();
    let visitStatus = String(existing.visit_status || "").toLowerCase();
    if (!VALID_VISIT_STATUSES.includes(visitStatus)) {
      if (existingStatus === "completed") visitStatus = "attended";
      else if (existingStatus === "booked") visitStatus = "booked";
      else if (existingStatus === "postponed") visitStatus = "rescheduled";
      else if (existingStatus === "unknown") visitStatus = "not_yet";
      else visitStatus = "not_booked";
    }

    const confirmedAppointmentAt =
      toDateOrNull(existing.confirmed_appointment_at) ||
      toDateOrNull(existing.confirmed_date);
    const visitAttendedAt =
      toDateOrNull(existing.visit_attended_at) ||
      (visitStatus === "attended" ? confirmedAppointmentAt : null);
    const clinicConfirmedFollowupAt = toDateOrNull(
        existing.clinic_confirmed_followup_at,
    );

    const doseAndStage = computeStageAndDoseState({
      items: applicableItems,
      existing,
      visitStatus,
      legacyStatus: existingStatus,
    });

    const existingNextReminder = toDateOrNull(existing.next_reminder_at);
    const rescheduledReminderDue =
      visitStatus === "rescheduled" &&
      ((clinicConfirmedFollowupAt &&
        clinicConfirmedFollowupAt.getTime() <= now.getTime()) ||
        (existingNextReminder &&
          existingNextReminder.getTime() <= now.getTime()));

    let status;
    if (doseAndStage.stageStatus === "complete") {
      status = "completed";
    } else if (doseAndStage.stageStatus === "partially_complete") {
      // Stage attended with open/deferred doses NEVER closes automatically.
      if (clinicConfirmedFollowupAt &&
          clinicConfirmedFollowupAt.getTime() > now.getTime()) {
        status = "booked";
      } else {
        status = "due_soon";
      }
    } else if (visitStatus === "booked") {
      status = "booked";
    } else if (visitStatus === "rescheduled" && !rescheduledReminderDue) {
      status = "postponed";
    } else if (visitStatus === "not_yet") {
      status = "unknown";
    } else if (
      now.getTime() >= windowStart.getTime() &&
      now.getTime() <= windowEnd.getTime()
    ) {
      status = "due_soon";
    } else if (now.getTime() < windowStart.getTime()) {
      // Pre-window upcoming state (Today surfaces within 14d as in-app card).
      status = "upcoming";
    } else {
      status = "unknown";
    }

    // Keep upcoming events bounded to near-term horizon (within 90d before
    // windowStart) unless parent action / partial completion exists.
    const daysUntilWindow = (windowStart.getTime() - now.getTime()) / DAY_MS;
    const hasParentProgress =
      doseAndStage.stageStatus !== "open" ||
      visitStatus !== "not_booked" ||
      status !== "upcoming";
    if (status === "upcoming" && daysUntilWindow > 90 && !hasParentProgress) {
      continue;
    }

    // Reminder rule (CRITICAL FIX #6/#7):
    // - Completed stage: no next reminder
    // - Partially complete / Deferred dose: ONLY use clinic_confirmed_followup_at
    //   when parent enters it; NEVER compute a catch-up date automatically!
    // - Booked: confirmedAppointmentAt
    // - Due soon: now
    // - Upcoming: previewStart (in-app horizon only, push fires at windowStart)
    let nextReminderAt = null;
    if (doseAndStage.stageStatus === "complete") {
      nextReminderAt = null;
    } else if (doseAndStage.stageStatus === "partially_complete") {
      nextReminderAt = clinicConfirmedFollowupAt || null;
    } else if (visitStatus === "booked") {
      nextReminderAt = confirmedAppointmentAt || null;
    } else if (visitStatus === "rescheduled") {
      nextReminderAt = clinicConfirmedFollowupAt || existingNextReminder || null;
    } else if (status === "due_soon") {
      nextReminderAt = windowStart.getTime() <= now.getTime() ?
        windowStart :
        previewStart;
    } else if (status === "upcoming") {
      nextReminderAt = windowStart;
    }

    const legacyOrConfirmedDate =
      visitStatus === "booked" ?
        confirmedAppointmentAt :
        (doseAndStage.stageStatus === "complete" ?
          (visitAttendedAt || confirmedAppointmentAt) :
          clinicConfirmedFollowupAt);

    results.push({
      child_id: childId,
      family_id: familyId,
      dob_or_edd: anchorDate,
      schedule_region: scheduleRegion,
      schedule_version: scheduleVersion,
      source_reference: sourceReference,
      je_enabled: Boolean(jeEnabled),
      stage_id: stageId,
      care_event_id: stageId,
      care_event_type: String(milestone.care_event_type || "vaccination"),
      recommended_window_start: windowStart,
      recommended_window_end: windowEnd,
      due_soon_days_before: dueSoonDaysBefore,
      display_label: String(milestone.display_label || stageId),
      description: String(milestone.description || ""),
      items: applicableItems,
      visit_status: visitStatus,
      visit_attended_at: visitAttendedAt,
      confirmed_appointment_at: confirmedAppointmentAt,
      dose_status_map: doseAndStage.doseStatusMap,
      dose_given_at: doseAndStage.doseGivenAt,
      dose_followup_dates: doseAndStage.doseFollowupDates,
      deferred_dose_ids: doseAndStage.deferredDoseIds,
      clinic_confirmed_followup_at: clinicConfirmedFollowupAt,
      stage_status: doseAndStage.stageStatus,
      status,
      confirmed_date: legacyOrConfirmedDate,
      confirmation_source: existing.confirmation_source || "parent",
      partner_clinic_id: partnerClinicId,
      booking_url: bookingUrl,
      last_reminder_sent_at: toDateOrNull(existing.last_reminder_sent_at),
      next_reminder_at: nextReminderAt,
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
  DEFAULT_SCHEDULE_VERSION,
  DEFAULT_SCHEDULE_SOURCE_REFERENCE,
  VALID_VISIT_STATUSES,
  VALID_DOSE_STATUSES,
  LEGACY_STAGE_ID_MAP,
  DEFAULT_SPONSORED_PROGRAMS,
  DEFAULT_VACCINATION_MILESTONES,
  normalizePartnerCode,
  toDateOrNull,
  validatePartnerCodeRecord,
  computeCarePassStatus,
  filterApplicableItems,
  computeStageAndDoseState,
  computeChildCareEvents,
  calculateExpertCommission,
};
