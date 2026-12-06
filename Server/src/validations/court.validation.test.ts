import assert from "node:assert/strict";
import test from "node:test";
import {
  availabilityQuerySchema,
  createCourtSchema,
  updateCourtSchema,
  upsertScheduleSchema,
} from "./court.validation";
import { intervalsOverlap } from "../utils/time";

test("court input accepts valid data and rejects invalid price", () => {
  assert.equal(
    createCourtSchema.safeParse({
      name: "Court A",
      sportType: "badminton",
      pricePerHour: 120000,
    }).success,
    true,
  );
  assert.equal(
    createCourtSchema.safeParse({
      name: "Court A",
      sportType: "badminton",
      pricePerHour: 0,
    }).success,
    false,
  );
});

test("court updates must include at least one valid field", () => {
  assert.equal(updateCourtSchema.safeParse({}).success, false);
  assert.equal(updateCourtSchema.safeParse({ name: "Court B" }).success, true);
});

test("schedule requires valid operating hours when open", () => {
  assert.equal(
    upsertScheduleSchema.safeParse({ isOpen: true, openTime: "08:00", closeTime: "20:00" })
      .success,
    true,
  );
  assert.equal(
    upsertScheduleSchema.safeParse({ isOpen: true, openTime: "20:00", closeTime: "08:00" })
      .success,
    false,
  );
  assert.equal(upsertScheduleSchema.safeParse({ isOpen: false }).success, true);
});

test("availability rejects invalid dates and non-positive time ranges", () => {
  assert.equal(
    availabilityQuerySchema.safeParse({
      date: "2026-02-30",
      startTime: "09:00",
      endTime: "10:00",
    }).success,
    false,
  );
  assert.equal(
    availabilityQuerySchema.safeParse({
      date: "2026-02-28",
      startTime: "10:00",
      endTime: "10:00",
    }).success,
    false,
  );
  assert.equal(
    availabilityQuerySchema.safeParse({
      date: "2026-02-28",
      startTime: "09:00",
      endTime: "10:00",
    }).success,
    true,
  );
});

test("booking overlap excludes bookings that only touch the requested time range", () => {
  assert.equal(intervalsOverlap(10 * 60, 11 * 60, 10 * 60 + 30, 12 * 60), true);
  assert.equal(intervalsOverlap(10 * 60, 11 * 60, 9 * 60, 10 * 60), false);
  assert.equal(intervalsOverlap(10 * 60, 11 * 60, 11 * 60, 12 * 60), false);
});
