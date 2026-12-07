import type { Response } from "express";
import { ZodError } from "zod";

export const sendApiError = (
  res: Response,
  error: unknown,
  fallbackMessage: string,
): Response => {
  if (error instanceof ZodError) {
    const fieldErrors = error.flatten().fieldErrors;
    const firstFieldError = Object.values(fieldErrors)
      .flat()
      .find((message): message is string => typeof message === "string");

    return res.status(400).json({
      success: false,
      message: firstFieldError ?? "Data yang dikirim tidak valid",
      errors: fieldErrors,
    });
  }

  console.error(error);
  return res.status(500).json({
    success: false,
    message: fallbackMessage,
  });
};
