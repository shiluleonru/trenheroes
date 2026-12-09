import {test} from "node:test";
import assert from "node:assert/strict";
import {isTrenserEmail, rejectionReason} from "./domain";

test("only trenser.com emails pass", () => {
  assert.equal(isTrenserEmail("arjun@trenser.com"), true);
  assert.equal(isTrenserEmail("Arjun@Trenser.COM"), true);
  for (const e of [undefined, null, "", "a@gmail.com", "a@trenser.com.evil.io",
    "a@eviltrenser.com", "a@sub.trenser.com", "@trenser.com"]) {
    assert.equal(isTrenserEmail(e), false, String(e));
  }
});

test("blocking gate", () => {
  const ok = {email: "a@trenser.com", emailVerified: true, providerId: "google.com"};
  assert.equal(rejectionReason(ok), null);
  assert.match(rejectionReason({...ok, email: "a@gmail.com"})!, /trenser\.com/);
  assert.notEqual(rejectionReason({...ok, providerId: "password"}), null);
  assert.notEqual(rejectionReason({...ok, emailVerified: false}), null);
});
