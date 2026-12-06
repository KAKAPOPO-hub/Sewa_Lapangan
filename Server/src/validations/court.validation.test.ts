import assert from "node:assert/strict";
import test from "node:test";
import {
  availabilityQuerySchema,
  createCourtSchema,
  updateCourtSchema,
  upsertScheduleSchema,
} from "./court.validation";
import {
  getBookingConflicts,
  intervalsOverlap,
  isWithinVenueOperatingHours,
} from "../utils/time";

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

test("venue hours allow in-hours availability and reject closed times", () => {
  assert.equal(isWithinVenueOperatingHours(8, 22, 9 * 60, 10 * 60), true);
  assert.equal(isWithinVenueOperatingHours(8, 22, 7 * 60, 8 * 60), false);
  assert.equal(isWithinVenueOperatingHours(8, 22, 21 * 60, 23 * 60), false);
  assert.equal(isWithinVenueOperatingHours(8, 22, 22 * 60, 23 * 60), false);
});

test("active booking conflict is limited to the selected Court", () => {
  const request = { start: 10 * 60, end: 11 * 60 };
  const activeSameCourt = getBookingConflicts(
    [
      {
        courtId: 7,
        startHour: 10,
        durationHours: 1,
        status: "pending",
      },
    ],
    7,
    request.start,
    request.end,
  );
  assert.deepEqual(activeSameCourt, {
    hasCourtConflict: true,
    hasUnassignedVenueConflict: false,
  });

  const otherCourt = getBookingConflicts(
    [
      {
        courtId: 8,
        startHour: 10,
        durationHours: 1,
        status: "paid",
      },
    ],
    7,
    request.start,
    request.end,
  );
  assert.deepEqual(otherCourt, {
    hasCourtConflict: false,
    hasUnassignedVenueConflict: false,
  });
});

test("cancelled bookings do not conflict, while legacy unassigned bookings do", () => {
  const cancelledBooking = getBookingConflicts(
    [
      {
        courtId: 7,
        startHour: 10,
        durationHours: 1,
        status: "cancelled",
      },
    ],
    7,
    10 * 60,
    11 * 60,
  );
  assert.deepEqual(cancelledBooking, {
    hasCourtConflict: false,
    hasUnassignedVenueConflict: false,
  });

  const legacyBooking = getBookingConflicts(
    [
      {
        courtId: null,
        startHour: 10,
        durationHours: 1,
        status: "paid",
      },
    ],
    7,
    10 * 60,
    11 * 60,
  );
  assert.deepEqual(legacyBooking, {
    hasCourtConflict: false,
    hasUnassignedVenueConflict: true,
  });
});
