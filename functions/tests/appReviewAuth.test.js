const test = require("node:test");
const assert = require("node:assert/strict");
const authIdentity = require("../services/authIdentityHelpers");

test("app review otp matches only runtime env credentials when enabled", () => {
  const prevEnabled = process.env.APP_REVIEW_AUTH_ENABLED;
  const prevEmail = process.env.APP_REVIEW_EMAIL;
  const prevOtp = process.env.APP_REVIEW_OTP;

  try {
    process.env.APP_REVIEW_AUTH_ENABLED = "true";
    process.env.APP_REVIEW_EMAIL = "qa.review@example.com";
    process.env.APP_REVIEW_OTP = "918273";

    assert.equal(
        authIdentity.isAppReviewOtp("QA.Review@Example.com", "918273"),
        true,
    );
    assert.equal(
        authIdentity.isAppReviewOtp("qa.review@example.com", "000000"),
        false,
    );
    assert.equal(
        authIdentity.isAppReviewOtp("parent@example.com", "918273"),
        false,
    );

    process.env.APP_REVIEW_AUTH_ENABLED = "false";
    assert.equal(
        authIdentity.isAppReviewOtp("qa.review@example.com", "918273"),
        false,
    );

    delete process.env.APP_REVIEW_AUTH_ENABLED;
    assert.equal(
        authIdentity.isAppReviewOtp("qa.review@example.com", "918273"),
        false,
    );
    assert.equal(
        authIdentity.isAppReviewEmail("qa.review@example.com"),
        false,
    );
  } finally {
    if (prevEnabled === undefined) delete process.env.APP_REVIEW_AUTH_ENABLED;
    else process.env.APP_REVIEW_AUTH_ENABLED = prevEnabled;
    if (prevEmail === undefined) delete process.env.APP_REVIEW_EMAIL;
    else process.env.APP_REVIEW_EMAIL = prevEmail;
    if (prevOtp === undefined) delete process.env.APP_REVIEW_OTP;
    else process.env.APP_REVIEW_OTP = prevOtp;
  }
});
