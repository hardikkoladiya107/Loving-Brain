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

test("computeChildCareEvents computes due_soon and preserves parent confirmation",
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
