const test = require("node:test");
const assert = require("node:assert/strict");
const {
  SUPPORTED_LOCALES,
  normalizeLanguageCode,
  resolveUserLocale,
  getOtpEmailCopy,
  getInvitationEmailCopy,
  getPushCopy,
} = require("../utils/localization");
const {
  buildBrevoOtpBody,
  buildBrevoInvitationBody,
} = require("../utils/emailTemplate");

test("normalizeLanguageCode resolves codes and canonical names", () => {
  assert.equal(normalizeLanguageCode("en"), "en");
  assert.equal(normalizeLanguageCode("English"), "en");
  assert.equal(normalizeLanguageCode("hi_IN"), "hi");
  assert.equal(normalizeLanguageCode("Hindi"), "hi");
  assert.equal(normalizeLanguageCode("हिन्दी"), "hi");
  assert.equal(normalizeLanguageCode("ml"), "ml");
  assert.equal(normalizeLanguageCode("Malayalam"), "ml");
  assert.equal(normalizeLanguageCode("മലയാളം"), "ml");
  assert.equal(normalizeLanguageCode("ta"), "ta");
  assert.equal(normalizeLanguageCode("Tamil"), "ta");
  assert.equal(normalizeLanguageCode("தமிழ்"), "ta");
  assert.equal(normalizeLanguageCode("unknown"), "en");
});

test("resolveUserLocale checks preferred_language and falls back cleanly", () => {
  assert.equal(resolveUserLocale({preferred_language: "Malayalam"}), "ml");
  assert.equal(resolveUserLocale({language: "Hindi"}), "hi");
  assert.equal(resolveUserLocale({locale: "ta_IN"}), "ta");
  assert.equal(resolveUserLocale({}, "ml"), "ml");
  assert.equal(resolveUserLocale({}), "en");
});

test("OTP and invitation emails localize subjects and body across EN/HI/ML/TA", () => {
  for (const locale of SUPPORTED_LOCALES) {
    const otpMail = buildBrevoOtpBody({
      toEmail: "parent@example.com",
      otpCode: "654321",
      sentAtMs: 1_700_000_000_000,
      language: locale,
      sender: {name: "Loving Brain", email: "hello@lovingbrain.com"},
    });
    const otpCopy = getOtpEmailCopy(locale);
    assert.equal(otpMail.subject, otpCopy.subject);
    assert.ok(otpMail.htmlContent.includes("654321"));
    assert.ok(otpMail.htmlContent.includes(`lang="${locale}"`));
    assert.ok(otpMail.htmlContent.includes(otpCopy.heading));

    const inviteMail = buildBrevoInvitationBody({
      toEmail: "coparent@example.com",
      fromParentName: "Ananya",
      childrenNames: "Aarav",
      invitationLink: "https://www.lovingbrain.com/invite/abc123",
      invitationId: "abc123",
      sentAtMs: 1_700_000_000_000,
      language: locale,
      sender: {name: "Loving Brain", email: "hello@lovingbrain.com"},
    });
    const inviteCopy = getInvitationEmailCopy(locale);
    assert.ok(inviteMail.subject.includes("Ananya"));
    assert.ok(inviteMail.htmlContent.includes(inviteCopy.openButton));
    assert.ok(inviteMail.htmlContent.includes(`lang="${locale}"`));
    if (locale !== "en") {
      assert.notEqual(otpMail.subject, getOtpEmailCopy("en").subject);
      assert.equal(inviteMail.htmlContent.includes("Open invitation"), false);
      assert.equal(otpMail.htmlContent.includes("Your Verification Code"), false);
    }
  }
});

test("push notification copy covers all locales without raw template leakage", () => {
  const pushKeys = [
    "routine",
    "shared_event",
    "announcement",
    "energy_bridge",
    "co_parent_invitation",
    "pass_expiring",
    "post_visit_booked",
    "upcoming_clinic_visit",
    "prepare_for_visit",
    "followup_care",
    "post_visit_window",
    "due_soon_stage",
    "optional_vaccine",
  ];
  for (const key of pushKeys) {
    const enCopy = getPushCopy(key, "en", {
      childName: "Aarav",
      minutes: 105,
      fromName: "Ananya",
      childrenNames: "Aarav",
      stageLabel: "6-Week",
      clinicName: "Care Clinic",
      date: "10 May 2026",
      vaccineTitle: "Influenza",
      description: "Bath time",
      title: "Bedtime",
    });
    for (const locale of SUPPORTED_LOCALES) {
      const copy = getPushCopy(key, locale, {
        childName: "Aarav",
        minutes: 105,
        fromName: "Ananya",
        childrenNames: "Aarav",
        stageLabel: "6-Week",
        clinicName: "Care Clinic",
        date: "10 May 2026",
        vaccineTitle: "Influenza",
        description: "Bath time",
        title: "Bedtime",
      });
      assert.equal(copy.code, locale);
      for (const [field, val] of Object.entries(copy)) {
        if (typeof val === "string") {
          assert.equal(val.includes("{"), false, `${key}.${locale}.${field} leaked brace`);
          assert.ok(val.trim().length > 0, `${key}.${locale}.${field} empty`);
        }
      }
      if (locale !== "en" && key !== "energy_bridge") {
        assert.notEqual(copy.title, enCopy.title, `${key} title stayed English for ${locale}`);
      }
    }
  }
});
