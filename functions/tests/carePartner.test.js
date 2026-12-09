const test = require("node:test");
const assert = require("node:assert/strict");
const {
  normalizePartnerCode,
  validatePartnerCodeRecord,
  computeCarePassStatus,
  computeChildCareEvents,
  calculateExpertCommission,
  DEFAULT_VACCINATION_MILESTONES,
} = require("../services/carePartnerHelpers");

test("normalizePartnerCode handles raw, spaces, lowercase, and QR URLs", () => {
  assert.equal(normalizePartnerCode("  kochi-arun150 "), "KOCHI-ARUN150");
  assert.equal(
      normalizePartnerCode(
          "https://www.lovingbrain.com/care-pass?code=kochi-arun150",
      ),
      "KOCHI-ARUN150",
  );
  assert.equal(
      normalizePartnerCode("lovingbrain://care-pass/KOCHI-ARUN150"),
      "KOCHI-ARUN150",
  );
});

test("validatePartnerCodeRecord rejects invalid, exhausted, or inactive clinic",
    () => {
      const now = new Date("2026-06-01T00:00:00Z");
      assert.equal(
          validatePartnerCodeRecord({codeDoc: null, clinicDoc: null, now})
              .reason,
          "invalid-code",
      );

      assert.equal(
          validatePartnerCodeRecord({
            codeDoc: {
              status: "active",
              max_redemptions: 10,
              redemptions_count: 10,
            },
            clinicDoc: {active: true, contract_active: true},
            now,
          }).reason,
          "pass-exhausted",
      );

      assert.equal(
          validatePartnerCodeRecord({
            codeDoc: {
              status: "active",
              max_redemptions: 100,
              redemptions_count: 5,
            },
            clinicDoc: {active: true, contract_active: false},
            now,
          }).reason,
          "contract-inactive",
      );

      assert.equal(
          validatePartnerCodeRecord({
            codeDoc: {
              status: "active",
              max_redemptions: 100,
              redemptions_count: 5,
            },
            clinicDoc: {active: true, contract_active: true},
            now,
          }).ok,
          true,
      );
    });

test("computeCarePassStatus flags expiring_soon within 15 days and expired",
    () => {
      const now = new Date("2026-06-01T00:00:00Z");
      const active = computeCarePassStatus({
        passData: {
          pass_type: "clinic_sponsored",
          status: "active",
          expires_at: new Date("2026-07-15T00:00:00Z"),
        },
        now,
      });
      assert.equal(active.status, "active");
      assert.equal(active.isSponsoredActive, true);

      const expiring = computeCarePassStatus({
        passData: {
          pass_type: "clinic_sponsored",
          status: "active",
          expires_at: new Date("2026-06-12T00:00:00Z"),
        },
        now,
      });
      assert.equal(expiring.status, "expiring_soon");
      assert.equal(expiring.daysRemaining, 11);

      const expired = computeCarePassStatus({
        passData: {
          pass_type: "clinic_sponsored",
          status: "active",
          expires_at: new Date("2026-05-20T00:00:00Z"),
        },
        now,
      });
      assert.equal(expired.status, "expired");
      assert.equal(expired.isSponsoredActive, false);
    });

test("computeChildCareEvents computes due_soon & keeps confirmation",
    () => {
      const now = new Date("2026-06-15T00:00:00Z");
      // 42 days old -> 6-week window (38..56 days) should be due_soon
      const dob = new Date(now.getTime() - 42 * 24 * 60 * 60 * 1000);
      const events = computeChildCareEvents({
        childId: "child_1",
        familyId: "user_1",
        dobOrEdd: dob,
        isExpectedDueDate: false,
        scheduleRegion: "IN_IAP",
        milestones: DEFAULT_VACCINATION_MILESTONES,
        existingEventsById: {
          vac_birth: {
            status: "completed",
            confirmed_date: "2026-05-05T00:00:00Z",
            confirmation_source: "parent",
          },
        },
        clinicPartner: {
          clinic_partner_id: "clinic_kochi_arun",
          booking_url: "https://wa.me/919847000150",
        },
        now,
      });

      const birthEv = events.find((e) => e.care_event_id === "vac_birth");
      assert.equal(birthEv.status, "completed");
      assert.equal(birthEv.confirmation_source, "parent");

      const sixWeekEv = events.find((e) => e.care_event_id === "vac_6w");
      assert.equal(sixWeekEv.status, "due_soon");
      assert.equal(sixWeekEv.confirmed_date, null);
      assert.equal(sixWeekEv.partner_clinic_id, "clinic_kochi_arun");
      assert.equal(sixWeekEv.booking_url, "https://wa.me/919847000150");
    });

test("computeChildCareEvents handles future expected due date safely", () => {
  const now = new Date("2026-06-15T00:00:00Z");
  const edd = new Date("2026-08-15T00:00:00Z");
  const events = computeChildCareEvents({
    childId: "child_edd",
    familyId: "user_1",
    dobOrEdd: edd,
    isExpectedDueDate: true,
    now,
  });
  assert.equal(events.length, 1);
  assert.equal(events[0].care_event_id, "prenatal_newborn_prep");
  assert.equal(events[0].status, "upcoming");
});

test("calculateExpertCommission rounds cleanly to 2 decimals", () => {
  const res = calculateExpertCommission({amount: 999, commissionRate: 0.2});
  assert.equal(res.commissionRate, 0.2);
  assert.equal(res.commissionAmount, 199.8);
});

test("computeChildCareEvents reactivates postponed event when due", () => {
  const now = new Date("2026-06-15T00:00:00Z");
  const dob = new Date(now.getTime() - 42 * 24 * 60 * 60 * 1000);
  const pastReminder = new Date(now.getTime() - 24 * 60 * 60 * 1000);
  const futureReminder = new Date(now.getTime() + 5 * 24 * 60 * 60 * 1000);

  const dueEvents = computeChildCareEvents({
    childId: "c_postponed",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      vac_6w: {
        status: "postponed",
        next_reminder_at: pastReminder,
        confirmed_date: "2026-06-01T00:00:00Z",
      },
    },
    now,
  });
  const reactivated = dueEvents.find((e) => e.care_event_id === "vac_6w");
  assert.equal(reactivated.status, "due_soon");
  assert.equal(reactivated.confirmed_date, null);

  const stillPostponed = computeChildCareEvents({
    childId: "c_postponed_future",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      vac_6w: {
        status: "postponed",
        next_reminder_at: futureReminder,
      },
    },
    now,
  });
  const kept = stillPostponed.find((e) => e.care_event_id === "vac_6w");
  assert.equal(kept.status, "postponed");
});

test("computeChildCareEvents preserves parent Not Yet (unknown) status", () => {
  const now = new Date("2026-06-15T00:00:00Z");
  const dob = new Date(now.getTime() - 42 * 24 * 60 * 60 * 1000);
  const events = computeChildCareEvents({
    childId: "c_unknown",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      vac_6w: {
        status: "unknown",
        confirmed_date: "2026-06-10T00:00:00Z",
      },
    },
    now,
  });
  const ev = events.find((e) => e.care_event_id === "vac_6w");
  assert.equal(ev.status, "unknown");
  assert.equal(ev.confirmed_date, null);
});

test("computeChildCareEvents normalizes Timestamp next_reminder_at to Date", () => {
  const now = new Date("2026-06-15T00:00:00Z");
  const dob = new Date(now.getTime() - 42 * 24 * 60 * 60 * 1000);
  const reminderDate = new Date("2026-06-22T00:00:00Z");
  const fakeTimestamp = {toDate: () => reminderDate};

  const events = computeChildCareEvents({
    childId: "c_ts",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      vac_6w: {
        status: "postponed",
        next_reminder_at: fakeTimestamp,
      },
    },
    now,
  });

  const ev = events.find((e) => e.care_event_id === "vac_6w");
  assert.equal(ev.status, "postponed");
  assert.ok(ev.next_reminder_at instanceof Date);
  assert.equal(ev.next_reminder_at.getTime(), reminderDate.getTime());
});
