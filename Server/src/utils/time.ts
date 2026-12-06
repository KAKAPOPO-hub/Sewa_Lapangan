export const intervalsOverlap = (
  startA: number,
  endA: number,
  startB: number,
  endB: number,
): boolean => startA < endB && endA > startB;

export const isWithinVenueOperatingHours = (
  openHour: number,
  closeHour: number,
  startMinute: number,
  endMinute: number,
): boolean =>
  startMinute >= openHour * 60 && endMinute <= closeHour * 60;

export type AvailabilityBooking = {
  courtId: number | null;
  startHour: number;
  durationHours: number;
  status: string;
};

export const getBookingConflicts = (
  bookings: AvailabilityBooking[],
  courtId: number,
  startMinute: number,
  endMinute: number,
) => {
  let hasCourtConflict = false;
  let hasUnassignedVenueConflict = false;

  for (const booking of bookings) {
    if (booking.status !== "pending" && booking.status !== "paid") {
      continue;
    }

    const bookingStart = booking.startHour * 60;
    const bookingEnd = bookingStart + booking.durationHours * 60;
    if (!intervalsOverlap(startMinute, endMinute, bookingStart, bookingEnd)) {
      continue;
    }

    if (booking.courtId === courtId) {
      hasCourtConflict = true;
    } else if (booking.courtId === null) {
      hasUnassignedVenueConflict = true;
    }
  }

  return { hasCourtConflict, hasUnassignedVenueConflict };
};
