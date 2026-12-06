import assert from "node:assert/strict";
import test from "node:test";
import { createBookingSchema } from "./booking.validation";

const dateOffset = (days: number) => {
  const date = new Date();
  date.setDate(date.getDate() + days);
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
};

test("booking input accepts whole-hour slots with a valid current/future date", () => {
  const result = createBookingSchema.safeParse({
    court_id: "10",
    booking_date: dateOffset(1),
    start_hour: "9",
    duration_hours: "2",
    payment_method: "bank_transfer",
  });

  assert.equal(result.success, true);
  if (result.success) {
    assert.deepEqual(result.data, {
      court_id: 10,
      booking_date: dateOffset(1),
      start_hour: 9,
      duration_hours: 2,
      payment_method: "bank_transfer",
    });
  }
});

test("booking input rejects invalid and past dates", () => {
  assert.equal(
    createBookingSchema.safeParse({
      court_id: 10,
      booking_date: "2026-02-30",
      start_hour: 9,
      duration_hours: 1,
    }).success,
    false,
  );
  assert.equal(
    createBookingSchema.safeParse({
      court_id: 10,
      booking_date: dateOffset(-1),
      start_hour: 9,
      duration_hours: 1,
    }).success,
    false,
  );
});

test("booking input rejects partial hours and client-controlled identity, price, or status", () => {
  const base = {
    court_id: 10,
    booking_date: dateOffset(1),
    start_hour: 9,
    duration_hours: 1,
    payment_method: "qris",
  };

  assert.equal(
    createBookingSchema.safeParse({ ...base, start_hour: 9.5 }).success,
    false,
  );
  assert.equal(
    createBookingSchema.safeParse({ ...base, user_id: 50 }).success,
    false,
  );
  assert.equal(
    createBookingSchema.safeParse({ ...base, total_price: 1 }).success,
    false,
  );
  assert.equal(
    createBookingSchema.safeParse({ ...base, status: "paid" }).success,
    false,
  );
});

test("booking input requires a supported payment method", () => {
  const base = {
    court_id: 10,
    booking_date: dateOffset(1),
    start_hour: 9,
    duration_hours: 1,
  };
  for (const paymentMethod of ["bank_transfer", "e_wallet", "qris"]) {
    assert.equal(
      createBookingSchema.safeParse({
        ...base,
        payment_method: paymentMethod,
      }).success,
      true,
    );
  }
  assert.equal(
    createBookingSchema.safeParse({
      ...base,
      payment_method: "cash",
    }).success,
    false,
  );
});
