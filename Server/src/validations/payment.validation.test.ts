import assert from "node:assert/strict";
import test from "node:test";
import { paymentIdParamSchema } from "./payment.validation";

test("Payment id is a positive integer", () => {
  assert.equal(paymentIdParamSchema.safeParse({ id: "31" }).success, true);
  assert.equal(paymentIdParamSchema.safeParse({ id: "0" }).success, false);
  assert.equal(paymentIdParamSchema.safeParse({ id: "-1" }).success, false);
});
