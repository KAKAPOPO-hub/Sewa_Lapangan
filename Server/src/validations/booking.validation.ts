import { z } from "zod";

const isValidCalendarDate = (value: string) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }

  const parsed = new Date(`${value}T00:00:00.000Z`);
  return (
    !Number.isNaN(parsed.getTime()) &&
    parsed.toISOString().slice(0, 10) === value
  );
};

const currentLocalDate = () => {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, "0");
  const day = String(now.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
};

const bookingDateSchema = z
  .string()
  .refine(isValidCalendarDate, "booking_date must be a valid YYYY-MM-DD date")
  .refine(
    (value) => value >= currentLocalDate(),
    "booking_date cannot be in the past",
  );

export const createBookingSchema = z
  .object({
    court_id: z.coerce.number().int().positive(),
    booking_date: bookingDateSchema,
    start_hour: z.coerce.number().int().min(0).max(23),
    duration_hours: z.coerce.number().int().min(1).max(24),
    payment_method: z.enum(["bank_transfer", "e_wallet", "qris"]),
  })
  .strict();

export const bookingIdParamSchema = z.object({
  id: z.coerce.number().int().positive(),
});

export const cancelBookingBodySchema = z.object({}).strict();
