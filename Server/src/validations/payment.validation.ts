import { z } from "zod";

export const paymentIdParamSchema = z.object({
  id: z.coerce.number().int().positive(),
});
