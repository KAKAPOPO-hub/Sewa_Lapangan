import type { Response } from "express";
import { ZodError } from "zod";

export const sendApiError = (
  res: Response,
  error: unknown,
  fallbackMessage: string,
): Response => {
  if (error instanceof ZodError) {
    return res.status(400).json({
      success: false,
      errors: error.flatten().fieldErrors,
    });
  }

  console.error(error);
  return res.status(500).json({
    success: false,
    message: fallbackMessage,
  });
};
