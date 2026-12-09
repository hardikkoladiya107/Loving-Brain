/**
 * Idempotent seed script for Clinic Care Partner ARR Layer.
 * Run with: `node functions/scripts/seedCarePartnerData.js`
 * (requires GOOGLE_APPLICATION_CREDENTIALS or Firebase Admin default creds).
 */
const admin = require("firebase-admin");
const {
  DEFAULT_SCHEDULE_VERSION,
  DEFAULT_SCHEDULE_SOURCE_REFERENCE,
  DEFAULT_SPONSORED_PROGRAMS,
  DEFAULT_VACCINATION_MILESTONES,
} = require("../services/carePartnerHelpers");

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

/**
 * Seeds sample partner clinic, partner code KOCHI-ARUN150,
 * default vaccination schedule, and specialist guides.
 */
async function main() {
  const clinicId = "clinic_kochi_arun";
  await db.collection("clinic_partners").doc(clinicId).set(
      {
        clinic_partner_id: clinicId,
        name: "Dr. Arun's Child Care Clinic",
        doctor_name: "Dr. Arun Nair, MD (Pediatrics)",
        location: "Panampilly Nagar, Kochi",
        badge_url: "",
        photo_url: "",
        booking_url: "https://wa.me/919847000150?text=Hello%20Dr%20Arun%20Clinic%2C%20I%20would%20like%20to%20book%20an%20OPD%20or%20vaccination%20visit.",
        whatsapp_url: "https://wa.me/919847000150",
        phone: "+919847000150",
        schedule_region: "IN_IAP",
        contract_active: true,
        active: true,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      {merge: true},
  );

  await db.collection("partner_codes").doc("KOCHI-ARUN150").set(
      {
        code: "KOCHI-ARUN150",
        clinic_partner_id: clinicId,
        status: "active",
        pass_type: "clinic_sponsored",
        sponsored_duration_days: 180,
        max_redemptions: 500,
        redemptions_count: 0,
        program_ids: DEFAULT_SPONSORED_PROGRAMS,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      {merge: true},
  );

  await db.collection("vaccination_schedules").doc("DEFAULT").set(
      {
        schedule_region: "DEFAULT",
        schedule_version: DEFAULT_SCHEDULE_VERSION,
        source_reference: DEFAULT_SCHEDULE_SOURCE_REFERENCE,
        je_enabled: false,
        title: "Official India UIP 0–36 Month Vaccination & Care Schedule",
        active: true,
        milestones: DEFAULT_VACCINATION_MILESTONES,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      {merge: true},
  );

  await db.collection("vaccination_schedules").doc("IN_IAP").set(
      {
        schedule_region: "IN_IAP",
        schedule_version: DEFAULT_SCHEDULE_VERSION,
        source_reference: DEFAULT_SCHEDULE_SOURCE_REFERENCE,
        je_enabled: false,
        title: "India MoHFW / IAP 0–36 Month Vaccination & Routine Care Schedule",
        active: true,
        milestones: DEFAULT_VACCINATION_MILESTONES,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      {merge: true},
  );

  const specialists = [
    {
      id: "expert_lactation_ananya",
      name: "Ananya Menon",
      title: "Certified Lactation & Newborn Feeding Specialist",
      experienceYears: 9,
      languages: ["English", "Malayalam", "Hindi"],
      supportAreas: ["Lactation"],
      sessionDurationMinutes: 45,
      priceAmount: 999,
      currency: "INR",
      rating: 4.96,
      isVerified: true,
      isActive: true,
      isAvailable: true,
      sortOrder: 1,
      bio:
        "Supports latch comfort, milk supply rhythm, and gentle newborn " +
        "feeding transitions without replacing medical care.",
      calendarUrl: "https://cal.lovingbrain.com/ananya-lactation",
    },
    {
      id: "expert_sleep_elena",
      name: "Elena Rostova",
      title: "Pediatric Sleep & Routine Specialist",
      experienceYears: 8,
      languages: ["English", "Hindi"],
      supportAreas: ["Sleep & Routine", "Sleep"],
      sessionDurationMinutes: 45,
      priceAmount: 1199,
      currency: "INR",
      rating: 4.95,
      isVerified: true,
      isActive: true,
      isAvailable: true,
      sortOrder: 2,
      bio:
        "Gentle, developmentally-attuned settling routines and predictable " +
        "nap & bedtime plans.",
      calendarUrl: "https://cal.lovingbrain.com/elena-sleep",
    },
    {
      id: "expert_coach_priya",
      name: "Priya Sharma",
      title: "Certified Parent Coach & Co-Regulation Mentor",
      experienceYears: 7,
      languages: ["English", "Hindi"],
      supportAreas: ["Parent Coach", "Co-parenting", "Behaviour"],
      sessionDurationMinutes: 45,
      priceAmount: 1099,
      currency: "INR",
      rating: 4.98,
      isVerified: true,
      isActive: true,
      isAvailable: true,
      sortOrder: 3,
      bio:
        "Guides parents through tantrums, daily transitions, and calmer " +
        "caregiver alignment.",
      calendarUrl: "https://cal.lovingbrain.com/priya-coach",
    },
  ];

  for (const guide of specialists) {
    await db.collection("guides").doc(guide.id).set(guide, {merge: true});
  }

  console.log("Care Partner ARR seed data written successfully.");
}

main().catch((err) => {
  console.error("Seed failed:", err);
  process.exit(1);
});
