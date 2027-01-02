const test = require("node:test");
const assert = require("node:assert/strict");
const {
  verifyCloudTasksRequest,
  verifyAdminHttpRequest,
} = require("../utils/requestAuth");
const authIdentity = require("../services/authIdentityHelpers");
const authIdentityService = require("../services/authIdentity");
const {deleteMyAccount} = require("../services/familyAccess");

function mockReq(headers = {}) {
  const lowered = {};
  for (const [k, v] of Object.entries(headers)) {
    lowered[k.toLowerCase()] = v;
  }
  return {
    get: (name) => lowered[String(name).toLowerCase()] || "",
  };
}

test("verifyCloudTasksRequest rejects requests without secret or Bearer token", async () => {
  const prevSecret = process.env.CLOUD_TASKS_SHARED_SECRET;
  delete process.env.CLOUD_TASKS_SHARED_SECRET;
  try {
    const res = await verifyCloudTasksRequest(mockReq());
    assert.equal(res.ok, false);
    assert.equal(res.status, 401);
  } finally {
    if (prevSecret !== undefined) {
      process.env.CLOUD_TASKS_SHARED_SECRET = prevSecret;
    }
  }
});

test("verifyCloudTasksRequest validates shared secret using timing-safe match", async () => {
  const prevSecret = process.env.CLOUD_TASKS_SHARED_SECRET;
  process.env.CLOUD_TASKS_SHARED_SECRET = "super-secret-token";
  try {
    const okRes = await verifyCloudTasksRequest(
        mockReq({"x-cloudtasks-secret": "super-secret-token"}),
    );
    assert.equal(okRes.ok, true);

    const badRes = await verifyCloudTasksRequest(
        mockReq({"x-cloudtasks-secret": "wrong-secret-token"}),
    );
    assert.equal(badRes.ok, false);
    assert.equal(badRes.status, 403);
  } finally {
    if (prevSecret === undefined) {
      delete process.env.CLOUD_TASKS_SHARED_SECRET;
    } else {
      process.env.CLOUD_TASKS_SHARED_SECRET = prevSecret;
    }
  }
});

test("verifyAdminHttpRequest requires Bearer token and admins/{uid} doc", async () => {
  const fakeAdminSdk = {
    auth: () => ({
      verifyIdToken: async (token) => {
        if (token === "admin-token") return {uid: "admin_1"};
        if (token === "user-token") return {uid: "user_1"};
        throw new Error("bad token");
      },
    }),
  };
  const fakeDb = {
    collection: (name) => ({
      doc: (uid) => ({
        get: async () => ({
          exists: name === "admins" && uid === "admin_1",
        }),
      }),
    }),
  };

  const missing = await verifyAdminHttpRequest(mockReq(), fakeAdminSdk, fakeDb);
  assert.equal(missing.ok, false);
  assert.equal(missing.status, 401);

  const nonAdmin = await verifyAdminHttpRequest(
      mockReq({authorization: "Bearer user-token"}),
      fakeAdminSdk,
      fakeDb,
  );
  assert.equal(nonAdmin.ok, false);
  assert.equal(nonAdmin.status, 403);

  const invalid = await verifyAdminHttpRequest(
      mockReq({authorization: "Bearer invalid"}),
      fakeAdminSdk,
      fakeDb,
  );
  assert.equal(invalid.ok, false);
  assert.equal(invalid.status, 401);

  const valid = await verifyAdminHttpRequest(
      mockReq({authorization: "Bearer admin-token"}),
      fakeAdminSdk,
      fakeDb,
  );
  assert.equal(valid.ok, true);
  assert.equal(valid.uid, "admin_1");
});

test("evaluateOtpAttempt locks after max failed verification attempts", () => {
  const salt = authIdentity.createSalt();
  const hash = authIdentity.hashOtp("123456", salt);
  const stored = {
    salt,
    hash,
    expires_at: Date.now() + 60000,
    attempts: 4,
  };
  const fifthMiss = authIdentityService.evaluateOtpAttempt(
      stored,
      "000000",
      Date.now(),
  );
  assert.equal(fifthMiss.ok, false);
  assert.equal(fifthMiss.locked, true);
  assert.equal(fifthMiss.reason, "locked");
});

test("deleteMyAccount blocks deleting protected admins/{uid} when blockIfAdmin is true", async () => {
  const fakeDb = {
    collection: (name) => ({
      doc: (id) => ({
        get: async () => ({
          exists: name === "admins" && id === "admin_uid_1",
          data: () => ({}),
        }),
      }),
    }),
  };
  await assert.rejects(
      () => deleteMyAccount(fakeDb, "admin_uid_1", {blockIfAdmin: true}),
      /Protected admin accounts cannot be deleted/,
  );
});
