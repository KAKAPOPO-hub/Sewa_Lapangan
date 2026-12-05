import { z } from "zod";

const venueFields = {
  name: z.string().trim().min(1).max(120),
  category: z.string().trim().min(1).max(50),
  address: z.string().trim().min(1),
  pricePerHour: z.coerce.number().int().positive(),
  openHour: z.coerce.number().int().min(0).max(23),
  closeHour: z.coerce.number().int().min(1).max(24),
  imageUrl: z.string().url().nullable().optional(),
  imagePublicId: z.string().trim().min(1).nullable().optional(),
};

export const createVenueSchema = z
  .object({
    ...venueFields,
    openHour: venueFields.openHour.default(6),
    closeHour: venueFields.closeHour.default(23),
  })
  .refine((venue) => venue.closeHour > venue.openHour, {
    message: "closeHour must be greater than openHour",
    path: ["closeHour"],
  });

export const updateVenueSchema = z
  .object(venueFields)
  .partial()
  .refine(
    (venue) =>
      venue.openHour === undefined ||
      venue.closeHour === undefined ||
      venue.closeHour > venue.openHour,
    {
      message: "closeHour must be greater than openHour",
      path: ["closeHour"],
    },
  )
  .refine((venue) => Object.keys(venue).length > 0, {
    message: "At least one field must be provided",
  });
