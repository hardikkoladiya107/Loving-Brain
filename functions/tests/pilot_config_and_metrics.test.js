const test = require("node:test");
const assert = require("node:assert/strict");
const {
  DEFAULT_PILOT_CONFIG,
  sanitizeTelemetryPayload,
  sanitizePilotConfigPatch,
  buildPilotSummary,
  getPilotConfig,
  updatePilotConfigRecord,
} = require("../services/pilotConfigService");
const {updateCareVisitAndDoses} = require("../services/carePartnerService");

test("DEFAULT_PILOT_CONFIG enforces Priority 1 pilot gating and defaults", () => {
  assert.equal(DEFAULT_PILOT_CONFIG.enableProgramsTab, true);
  assert.equal(DEFAULT_PILOT_CONFIG.enableAskAnExpert, false);
  assert.equal(DEFAULT_PILOT_CONFIG.enablePaidSubscriptions, false);
  assert.equal(DEFAULT_PILOT_CONFIG.enableOneOnOneExperts, false);
  assert.equal(DEFAULT_PILOT_CONFIG.enableMilestones, false);
  assert.equal(DEFAULT_PILOT_CONFIG.plusMonthlyPriceInr, 499);
  assert.equal(DEFAULT_PILOT_CONFIG.restTogetherPriceInr, 5499);
  assert.deepEqual(DEFAULT_PILOT_CONFIG.supportedReplyLanguages, [
    "English",
    "Malayalam",
    "Hindi",
    "Tamil",
  ]);
});

test("sanitizeTelemetryPayload removes PII, clinical notes, and long free text", () => {
  const scrubbed = sanitizeTelemetryPayload({
    visit_source: "clinic_confirmed",
    within_24h: true,
    bucket: "d7",
    rating: 5,
    symptom: "fever 102",
    message: "Baby is crying continuously",
    temperature: 101.4,
    child_name: "Aarav",
    phone: "+919876543210",
    email: "parent@example.com",
    extra_verbose_field: "x".repeat(80),
  });

  assert.deepEqual(scrubbed, {
    visit_source: "clinic_confirmed",
    within_24h: true,
    bucket: "d7",
    rating: 5,
  });
});

test("buildPilotSummary computes rates cleanly and distinguishes visit sources", () => {
  const summary = buildPilotSummary({
    invitedCount: 100,
    activatedCount: 70,
    firstActionWithin24hCount: 56,
    d7Eligible: 40,
    d7Retained: 24,
    d30Eligible: 20,
    d30Retained: 8,
    followupsDue: 50,
    followupsClinicConfirmed: 20,
    followupsParentReported: 15,
    paidOffers: 40,
    paidEnrolled: 4,
    surveySum: 45,
    surveyCount: 10,
    safetyIncidentCount: 2,
  });

  assert.equal(summary.accountActivation.percent, 70);
  assert.equal(summary.firstMeaningfulAction24h.percent, 80);
  assert.equal(summary.retention.day7.percent, 60);
  assert.equal(summary.retention.day30.percent, 40);
  assert.equal(summary.followupCompletion.clinicConfirmedCount, 20);
  assert.equal(summary.followupCompletion.parentReportedCount, 15);
  assert.equal(summary.followupCompletion.overallPercent, 70);
  assert.equal(summary.paidProgramEnrolment.percent, 10);
  assert.equal(summary.parentSatisfaction.average, 4.5);
  assert.equal(summary.parentSatisfaction.responseCount, 10);
  assert.equal(summary.safetyIncidentCount, 2);

  const zeroSafe = buildPilotSummary();
  assert.equal(zeroSafe.accountActivation.percent, 0);
  assert.equal(zeroSafe.parentSatisfaction.average, 0);
});

test("getPilotConfig merges app_config/pilot over safe defaults", async () => {
  const mockDb = {
    collection: () => ({
      doc: () => ({
        get: async () => ({
          exists: true,
          data: () => ({
            enableProgramsTab: true,
            plusMonthlyPriceInr: 599,
          }),
        }),
      }),
    }),
  };

  const merged = await getPilotConfig(mockDb);
  assert.equal(merged.enableProgramsTab, true);
  assert.equal(merged.enableOneOnOneExperts, false);
  assert.equal(merged.plusMonthlyPriceInr, 599);
  assert.equal(merged.restTogetherPriceInr, 5499);
});

test("sanitizePilotConfigPatch and updatePilotConfigRecord validate admin toggle updates", async () => {
  await assert.rejects(
      async () => sanitizePilotConfigPatch({enableMilestones: "yes"}),
      /must be a boolean/,
  );
  await assert.rejects(
      async () => sanitizePilotConfigPatch({plusMonthlyPriceInr: 0}),
      /must be between/,
  );

  let storedPilot = {enableProgramsTab: true, enableMilestones: false};
  const mockDb = {
    collection: (name) => ({
      doc: (id) => ({
        get: async () => ({
          exists: name === "app_config" && id === "pilot",
          data: () => ({...storedPilot}),
        }),
        set: async (payload, opts = {}) => {
          storedPilot = opts.merge ? {...storedPilot, ...payload} : {...payload};
        },
      }),
    }),
  };

  const updated = await updatePilotConfigRecord(
      mockDb,
      {
        enableMilestones: true,
        enableAskAnExpert: true,
        enableOneOnOneExperts: true,
        plusMonthlyPriceInr: 699,
      },
      "admin_uid_1",
  );
  assert.equal(updated.enableMilestones, true);
  assert.equal(updated.enableAskAnExpert, true);
  assert.equal(updated.enableOneOnOneExperts, true);
  assert.equal(updated.plusMonthlyPriceInr, 699);
  assert.equal(storedPilot.updated_by_uid, "admin_uid_1");
});

test("updateCareVisitAndDoses persists visit_source clinic_confirmed vs parent_reported", async () => {
  const writes = [];
  const docStub = (colName, id) => ({
    id,
    get: async () => {
      if (colName === "children") {
        return {
          exists: true,
          data: () => ({
            primary_parent_uid: "parent_1",
            parent_reference_ids: ["parent_1"],
            schedule_region: "DEFAULT",
          }),
        };
      }
      if (colName === "child_care_events") {
        return {
          exists: true,
          data: () => ({
            family_id: "parent_1",
            items: [{dose_id: "bcg", display_name: "BCG"}],
            recommended_window_start: new Date("2026-10-01T00:00:00Z"),
          }),
        };
      }
      return {exists: false, data: () => ({})};
    },
    set: async (payload) => {
      writes.push({colName, id, payload});
    },
  });

  const db = {
    collection: (colName) => ({
      doc: (id) => docStub(colName, id || "auto"),
      where: () => ({
        where: () => ({get: async () => ({docs: []})}),
        get: async () => ({docs: []}),
      }),
    }),
  };

  await updateCareVisitAndDoses(db, {
    uid: "parent_1",
    childId: "child_1",
    stageId: "birth",
    visitStatus: "attended",
    visitSource: "clinic_confirmed",
  });

  const visitWrite = writes.find((w) => w.colName === "clinic_visits");
  assert.ok(visitWrite);
  assert.equal(visitWrite.payload.visit_source, "clinic_confirmed");
});
