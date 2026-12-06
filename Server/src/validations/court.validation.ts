import { z } from "zod";

const courtFields = {
  name: z.string().trim().min(1).max(120),
  sportType: z.string().trim().min(1).max(50),
  description: z.string().trim().nullable().optional(),
  pricePerHour: z.coerce.number().int().positive(),
  status: z.enum(["active", "inactive"]),
};

export const createCourtSchema = z.object({
  ...courtFields,
  status: courtFields.status.default("active"),
});

export const updateCourtSchema = z
  .object(courtFields)
  .partial()
  .refine((court) => Object.keys(court).length > 0, {
    message: "At least one field must be provided",
  });

export const scheduleParamsSchema = z.object({
  courtId: z.coerce.number().int().positive(),
  dayOfWeek: z.coerce.number().int().min(0).max(6),
});

export const upsertScheduleSchema = z
  .object({
    isOpen: z.boolean(),
    openTime: z.string().regex(/^(?:[01]\d|2[0-3]):[0-5]\d$/).optional(),
    closeTime: z.string().regex(/^(?:[01]\d|2[0-3]):[0-5]\d$/).optional(),
  })
  .superRefine((schedule, context) => {
    if (schedule.isOpen && (!schedule.openTime || !schedule.closeTime)) {
      context.addIssue({
        code: "custom",
        message: "openTime and closeTime are required when the court is open",
      });
    }

    if (schedule.isOpen && schedule.openTime && schedule.closeTime) {
      const [openHour, openMinute] = schedule.openTime.split(":").map(Number);
      const [closeHour, closeMinute] = schedule.closeTime.split(":").map(Number);
      if (closeHour * 60 + closeMinute <= openHour * 60 + openMinute) {
        context.addIssue({
          code: "custom",
          message: "closeTime must be later than openTime",
          path: ["closeTime"],
        });
      }
    }
  });

const validDate = (value: string) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }
  const parsed = new Date(`${value}T00:00:00.000Z`);
  return !Number.isNaN(parsed.getTime()) && parsed.toISOString().slice(0, 10) === value;
};

const validTime = z.string().regex(/^(?:[01]\d|2[0-3]):[0-5]\d$/);

export const availabilityQuerySchema = z
  .object({
    date: z.string().refine(validDate, "date must be a valid YYYY-MM-DD date"),
    startTime: validTime,
    endTime: validTime,
  })
  .refine(
    ({ startTime, endTime }) => startTime < endTime,
    {
      message: "endTime must be later than startTime",
      path: ["endTime"],
    },
  );

export const bookedSlotsQuerySchema = z.object({
  date: z.string().refine(validDate, "date must be a valid YYYY-MM-DD date"),
});

export const idParamSchema = z.object({
  id: z.coerce.number().int().positive(),
});

export const venueIdParamSchema = z.object({
  venueId: z.coerce.number().int().positive(),
});
