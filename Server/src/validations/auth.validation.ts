import * as zod from "zod";

export const registerSchema = zod.z.object({
  username: zod.z
    .string()
    .trim()
    .min(3, "Username minimal 3 karakter")
    .max(50, "Username maksimal 50 karakter"),
  email: zod.z
    .string()
    .trim()
    .toLowerCase()
    .pipe(zod.z.email({ error: "Format email tidak valid" })),
  password: zod.z.string().min(6, "Password minimal 6 karakter"),
});

export const loginSchema = zod.z.object({
  email: zod.z
    .string()
    .trim()
    .toLowerCase()
    .pipe(zod.z.email({ error: "Format email tidak valid" })),
  password: zod.z.string().min(1, "Password wajib diisi"),
});

export type RegisterInput = zod.z.infer<typeof registerSchema>;
export type LoginInput = zod.z.infer<typeof loginSchema>;
