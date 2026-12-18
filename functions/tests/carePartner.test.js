const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("firebase-admin");
const {
  previewPartnerCode,
  createExpertBooking,
  processCarePartnerNotifications,
  resolveVaccinationSchedule,
  syncChildCareEvents,
} = require("../services/carePartnerService");
const {
  DEFAULT_SCHEDULE_VERSION,
  DEFAULT_SCHEDULE_SOURCE_REFERENCE,
  normalizePartnerCode,
  validatePartnerCodeRecord,
  computeCarePassStatus,
  filterApplicableItems,
  computeStageAndDoseState,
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

test("computeChildCareEvents computes due_soon, IN-UIP-2025-26 metadata, and maps legacy confirmation",
    () => {
      const now = new Date("2026-06-15T00:00:00Z");
      // 42 days old -> 6-week window (42..63 days) should be due_soon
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

      const birthEv = events.find((e) => e.stage_id === "birth");
      assert.equal(birthEv.status, "completed");
      assert.equal(birthEv.stage_status, "complete");
      assert.equal(birthEv.confirmation_source, "parent");
      assert.equal(birthEv.schedule_version, DEFAULT_SCHEDULE_VERSION);
      assert.equal(birthEv.source_reference, DEFAULT_SCHEDULE_SOURCE_REFERENCE);

      const sixWeekEv = events.find((e) => e.stage_id === "6w");
      assert.equal(sixWeekEv.status, "due_soon");
      assert.equal(sixWeekEv.stage_status, "open");
      assert.equal(sixWeekEv.visit_status, "not_booked");
      assert.equal(sixWeekEv.items.length, 5);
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

test("computeChildCareEvents reactivates rescheduled event when follow-up date arrives", () => {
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
      "6w": {
        visit_status: "rescheduled",
        status: "postponed",
        clinic_confirmed_followup_at: pastReminder,
        confirmed_date: "2026-06-01T00:00:00Z",
      },
    },
    now,
  });
  const reactivated = dueEvents.find((e) => e.stage_id === "6w");
  assert.equal(reactivated.status, "due_soon");

  const stillPostponed = computeChildCareEvents({
    childId: "c_postponed_future",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      "6w": {
        visit_status: "rescheduled",
        status: "postponed",
        clinic_confirmed_followup_at: futureReminder,
      },
    },
    now,
  });
  const kept = stillPostponed.find((e) => e.stage_id === "6w");
  assert.equal(kept.status, "postponed");
  assert.equal(kept.clinic_confirmed_followup_at.getTime(), futureReminder.getTime());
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
      "6w": {
        visit_status: "not_yet",
        status: "unknown",
        confirmed_date: "2026-06-10T00:00:00Z",
      },
    },
    now,
  });
  const ev = events.find((e) => e.stage_id === "6w");
  assert.equal(ev.status, "unknown");
  assert.equal(ev.visit_status, "not_yet");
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
      "6w": {
        visit_status: "rescheduled",
        status: "postponed",
        next_reminder_at: fakeTimestamp,
      },
    },
    now,
  });

  const ev = events.find((e) => e.stage_id === "6w");
  assert.equal(ev.status, "postponed");
  assert.ok(ev.next_reminder_at instanceof Date);
  assert.equal(ev.next_reminder_at.getTime(), reminderDate.getTime());
});

test("CRITICAL QA TEST: visit attendance never marks doses given and keeps deferred dose open", () => {
  const now = new Date("2026-06-15T00:00:00Z");
  const dob = new Date(now.getTime() - 45 * 24 * 60 * 60 * 1000);
  const attendedAt = new Date("2026-06-15T10:00:00Z");
  const confirmedFollowup = new Date("2026-06-29T10:00:00Z");

  // 1. Tapping Visit Attended with no dose updates keeps ALL doses open & partially_complete
  const attendedOnly = computeStageAndDoseState({
    items: [
      {dose_id: "opv_1", display_name: "OPV-1"},
      {dose_id: "pcv_1", display_name: "PCV-1"},
    ],
    existing: {},
    visitStatus: "attended",
  });
  assert.equal(attendedOnly.stageStatus, "partially_complete");
  assert.equal(attendedOnly.doseStatusMap.opv_1, "unknown");
  assert.equal(attendedOnly.doseStatusMap.pcv_1, "unknown");
  assert.deepEqual(attendedOnly.deferredDoseIds, ["opv_1", "pcv_1"]);

  // 2. Vaccine A = Given, Vaccine B = Deferred, NO followup date -> NEVER invent catch-up date
  const deferredNoDate = computeChildCareEvents({
    childId: "c_qa",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      "6w": {
        visit_status: "attended",
        visit_attended_at: attendedAt,
        dose_status_map: {
          opv_1: "given",
          penta_1: "given",
          rvv_1: "given",
          fipv_1: "given",
          pcv_1: "deferred",
        },
        dose_given_at: {
          opv_1: attendedAt,
          penta_1: attendedAt,
          rvv_1: attendedAt,
          fipv_1: attendedAt,
        },
      },
    },
    now,
  });
  const evNoDate = deferredNoDate.find((e) => e.stage_id === "6w");
  assert.equal(evNoDate.visit_status, "attended");
  assert.equal(evNoDate.stage_status, "partially_complete");
  assert.deepEqual(evNoDate.deferred_dose_ids, ["pcv_1"]);
  assert.equal(evNoDate.clinic_confirmed_followup_at, null);
  assert.equal(evNoDate.next_reminder_at, null);

  // 3. With clinic-confirmed follow-up date -> exact date used for reminder
  const deferredWithDate = computeChildCareEvents({
    childId: "c_qa",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      "6w": {
        visit_status: "attended",
        visit_attended_at: attendedAt,
        clinic_confirmed_followup_at: confirmedFollowup,
        dose_status_map: {
          opv_1: "given",
          penta_1: "given",
          rvv_1: "given",
          fipv_1: "given",
          pcv_1: "deferred",
        },
      },
    },
    now,
  });
  const evWithDate = deferredWithDate.find((e) => e.stage_id === "6w");
  assert.equal(evWithDate.stage_status, "partially_complete");
  assert.equal(
      evWithDate.next_reminder_at.getTime(),
      confirmedFollowup.getTime(),
  );

  // 4. All routine doses given -> only then stage_status = complete
  const completedStage = computeChildCareEvents({
    childId: "c_qa",
    familyId: "u1",
    dobOrEdd: dob,
    milestones: DEFAULT_VACCINATION_MILESTONES,
    existingEventsById: {
      "6w": {
        visit_status: "attended",
        visit_attended_at: attendedAt,
        dose_status_map: {
          opv_1: "given",
          penta_1: "given",
          rvv_1: "given",
          fipv_1: "given",
          pcv_1: "given",
        },
      },
    },
    now,
  });
  const evDone = completedStage.find((e) => e.stage_id === "6w");
  assert.equal(evDone.stage_status, "complete");
  assert.equal(evDone.status, "completed");
  assert.deepEqual(evDone.deferred_dose_ids, []);
});

test("JE endemic items stay OFF by default and enable when jeEnabled is true; UIP recurring Vitamin A included", () => {
  const stage9m = DEFAULT_VACCINATION_MILESTONES.find((m) => m.stage_id === "9_12m");
  const defaultItems = filterApplicableItems(stage9m.items, {jeEnabled: false});
  assert.ok(!defaultItems.some((i) => i.dose_id === "je_1"));
  assert.ok(defaultItems.some((i) => i.dose_id === "fipv_3"));

  const endemicItems = filterApplicableItems(stage9m.items, {jeEnabled: true});
  assert.ok(endemicItems.some((i) => i.dose_id === "je_1"));

  assert.ok(DEFAULT_VACCINATION_MILESTONES.some((m) => m.stage_id === "vit_a_24m"));
  assert.ok(DEFAULT_VACCINATION_MILESTONES.some((m) => m.stage_id === "vit_a_30m"));
  assert.ok(DEFAULT_VACCINATION_MILESTONES.some((m) => m.stage_id === "vit_a_36m"));
});

/**
 * Builds a minimal in-memory Firestore mock for service regression tests.
 * @param {object} initialCollections
 * @return {object}
 */
function createInMemoryDb(initialCollections = {}) {
  const store = {};
  for (const [col, docs] of Object.entries(initialCollections)) {
    store[col] = {...docs};
  }
  let autoId = 1;
  const ensureCol = (col) => {
    if (!store[col]) store[col] = {};
    return store[col];
  };
  const docApi = (col, id) => {
    const colStore = ensureCol(col);
    const ref = {
      id,
      get: async () => ({
        id,
        exists: Object.prototype.hasOwnProperty.call(colStore, id),
        data: () => colStore[id],
        ref,
      }),
      set: async (data, opts = {}) => {
        if (opts && opts.merge && colStore[id]) {
          colStore[id] = {...colStore[id], ...data};
        } else {
          colStore[id] = {...data};
        }
      },
      update: async (data) => {
        colStore[id] = {...(colStore[id] || {}), ...data};
      },
    };
    return ref;
  };
  const makeQuery = (col, filters = [], lim = null) => ({
    where: (field, op, val) =>
      makeQuery(col, [...filters, {field, op, val}], lim),
    limit: (n) => makeQuery(col, filters, n),
    get: async () => {
      const entries = Object.entries(ensureCol(col)).filter(([, d]) =>
        filters.every(({field, op, val}) => {
          const cur = d ? d[field] : undefined;
          if (op === "==") return cur === val;
          if (op === "in") return Array.isArray(val) && val.includes(cur);
          if (op === ">=") return cur >= val;
          if (op === "<=") return cur <= val;
          return true;
        }),
      );
      const sliced = lim ? entries.slice(0, lim) : entries;
      return {
        empty: sliced.length === 0,
        docs: sliced.map(([id, d]) => ({
          id,
          data: () => d,
          ref: docApi(col, id),
        })),
      };
    },
  });
  return {
    store,
    batch: () => {
      const ops = [];
      return {
        set: (ref, data, opts) => ops.push(() => ref.set(data, opts)),
        delete: (ref) => ops.push(async () => {}),
        commit: async () => {
          for (const op of ops) {
            await op();
          }
        },
      };
    },
    collection: (col) => ({
      ...makeQuery(col),
      doc: (id) => docApi(col, id || `auto_${autoId++}`),
      add: async (data) => {
        const id = `auto_${autoId++}`;
        ensureCol(col)[id] = {...data};
        return docApi(col, id);
      },
    }),
  };
}

test("createExpertBooking prioritizes server priceAmount on guide docs",
    async () => {
      const db = createInMemoryDb({
        guides: {
          guide_1: {
            name: "Dr. Meera",
            priceAmount: 1499,
            is_active: true,
          },
        },
      });
      const res = await createExpertBooking(db, {
        uid: "parent_1",
        specialistId: "guide_1",
        specialistName: "Dr. Meera",
        category: "sleep",
        amount: 100,
        paymentStatus: "paid",
      });
      assert.equal(res.ok, true);
      assert.equal(res.booking.amount, 1499);
      assert.equal(res.booking.commission_amount, 299.8);
    });

test("processCarePartnerNotifications sends optional vaccine push and promotes upcoming stage to due_soon",
    async () => {
      const now = new Date();
      const windowStart = new Date(now.getTime() - 60 * 60 * 1000);
      const windowEnd = new Date(now.getTime() + 10 * 24 * 60 * 60 * 1000);
      const reminderDue = new Date(now.getTime() - 60 * 1000);

      const db = createInMemoryDb({
        users: {
          parent_1: {
            fcm_token: "tok_abc",
            notification_preferences: {
              allEnabled: true,
              quietHoursEnabled: false,
            },
          },
        },
        children: {
          child_1: {child_name: "Nunu", parent_reference_ids: ["parent_1"]},
        },
        child_care_events: {
          child_1_6w: {
            family_id: "parent_1",
            child_id: "child_1",
            stage_id: "6w",
            display_label: "6-Week Vaccination & Check-up",
            status: "upcoming",
            stage_status: "open",
            visit_status: "not_booked",
            recommended_window_start:
              admin.firestore.Timestamp.fromDate(windowStart),
            recommended_window_end:
              admin.firestore.Timestamp.fromDate(windowEnd),
          },
        },
        optional_child_vaccines: {
          opt_1: {
            optional_vaccine_id: "opt_1",
            family_id: "parent_1",
            child_id: "child_1",
            vaccine_name: "Influenza (Flu)",
            remind_me: true,
            reminder_date: admin.firestore.Timestamp.fromDate(reminderDue),
          },
        },
      });

      if (admin.apps.length === 0) {
        admin.initializeApp({projectId: "demo-loving-brain-test"});
      }
      const pushed = [];
      const messagingClient = admin.messaging();
      const origSend = messagingClient.send;
      messagingClient.send = async (msg) => {
        pushed.push(msg);
        return "msg_ok";
      };
      try {
        const res = await processCarePartnerNotifications(db);
        assert.equal(res.sent, 2);
        assert.equal(
            db.store.child_care_events.child_1_6w.status,
            "due_soon",
        );
        assert.equal(db.store.optional_child_vaccines.opt_1.remind_me, false);
        const optPush = pushed.find(
            (m) => m.data && m.data.type === "optional_vaccine_reminder",
        );
        assert.ok(optPush);
        assert.match(optPush.notification.title, /Influenza \(Flu\)/);
        assert.match(optPush.notification.body, /Nunu/);
      } finally {
        messagingClient.send = origSend;
      }
    });

test("resolveVaccinationSchedule and syncChildCareEvents run parallel lookups cleanly",
    async () => {
      const db = createInMemoryDb({
        users: {
          parent_1: {clinic_partner_id: "clinic_1"},
        },
        children: {
          child_1: {
            child_dob: admin.firestore.Timestamp.fromDate(
                new Date(Date.now() - 45 * 24 * 60 * 60 * 1000),
            ),
            parent_reference_ids: ["parent_1"],
            primary_parent_uid: "parent_1",
            schedule_region: "IN_IAP",
          },
        },
        clinic_partners: {
          clinic_1: {name: "Test Clinic", schedule_region: "IN_IAP"},
        },
        vaccination_schedules: {
          DEFAULT: {
            schedule_region: "DEFAULT",
            schedule_version: "IN-UIP-2025-26",
            active: true,
            milestones: DEFAULT_VACCINATION_MILESTONES,
          },
          IN_IAP: {
            schedule_region: "IN_IAP",
            schedule_version: "IN-UIP-2025-26",
            active: true,
            milestones: DEFAULT_VACCINATION_MILESTONES,
          },
        },
      });

      const resolved = await resolveVaccinationSchedule(db, {
        scheduleRegion: "IN_IAP",
        clinicPartnerId: "clinic_1",
      });
      assert.equal(resolved.scheduleRegion, "IN_IAP");
      assert.equal(resolved.scheduleVersion, "IN-UIP-2025-26");

      const syncRes = await syncChildCareEvents(db, {
        uid: "parent_1",
        childId: "child_1",
      });
      assert.equal(syncRes.ok, true);
      assert.ok(syncRes.count > 0);
      assert.ok(db.store.child_care_events.child_1_6w);
    });

test("previewPartnerCode validates and returns clinic details without mutating store",
    async () => {
      const db = createInMemoryDb({
        clinic_partners: {
          clinic_arun: {
            name: "Dr. Arun's Child Care Clinic",
            doctor_name: "Dr. Arun",
            location: "Kakkanad, Kochi",
            active: true,
            contract_active: true,
          },
        },
        partner_codes: {
          "KOCHI-ARUN150": {
            clinic_partner_id: "clinic_arun",
            status: "active",
            sponsored_duration_days: 365,
            max_redemptions: 150,
            redemptions_count: 10,
          },
          "EXPIRED-CODE": {
            clinic_partner_id: "clinic_arun",
            status: "active",
            expires_at: new Date("2020-01-01T00:00:00Z"),
          },
        },
      });

      const valid = await previewPartnerCode(db, {code: " kochi-arun150 "});
      assert.equal(valid.ok, true);
      assert.equal(valid.code, "KOCHI-ARUN150");
      assert.equal(valid.sponsoredDurationDays, 365);
      assert.equal(valid.clinicPartner.name, "Dr. Arun's Child Care Clinic");
      assert.equal(valid.clinicPartner.location, "Kakkanad, Kochi");
      assert.equal(db.store.partner_codes["KOCHI-ARUN150"].redemptions_count, 10);

      const expired = await previewPartnerCode(db, {code: "EXPIRED-CODE"});
      assert.equal(expired.ok, false);
      assert.equal(expired.reason, "code-expired");

      const missing = await previewPartnerCode(db, {code: "NOPE-999"});
      assert.equal(missing.ok, false);
      assert.equal(missing.reason, "invalid-code");
    });
