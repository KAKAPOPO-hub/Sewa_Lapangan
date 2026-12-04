import * as zod from "zod";

export const registerSchema = zod.z.object({
  username: zod.z
    .string()
    .min(3, "Username minimal 3 karakter")
    .max(50, "Username maksimal 50 karakter"),
  email: zod.z.email({ error: "Format email tidak valid" }),
  password: zod.z.string().min(6, "Password minimal 6 karakter"),
  role: zod.z.enum(["user", "owner", "community"]).optional().default("user"),
});

export const loginSchema = zod.z.object({
  email: zod.z.email({ error: "Format email tidak valid" }),
  password: zod.z.string().min(1, "Password wajib diisi"),
});