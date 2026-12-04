import type { Response } from "express";
import bcrypt from "bcryptjs";
import { eq } from "drizzle-orm";
import jwt from "jsonwebtoken";
import { registerSchema, loginSchema } from "../validations/auth.validation";
import { db } from "../config/db";
import { usersTable } from "../config/schema";
import { getJwtSecret } from "../config/env";
import { sendApiError } from "../utils/api-error";
import type { AuthRequest } from "../middleware/auth.middleware";

export class AuthController {
  register = async (req: AuthRequest, res: Response) => {
    try {
      const validatedData = registerSchema.parse(req.body);
      const { username, email, password } = validatedData;

      const existingEmail = await db.query.usersTable.findFirst({
        where: eq(usersTable.email, email),
      });

      if (existingEmail) {
        return res.status(409).json({
          success: false,
          message: "Email already exists",
        });
      }

      const hashedPassword = await bcrypt.hash(password, 10);

      const [newUser] = await db
        .insert(usersTable)
        .values({
          username,
          email,
          password: hashedPassword,
        })
        .returning({
          id: usersTable.id,
          username: usersTable.username,
          email: usersTable.email,
          role: usersTable.role,
        });

      return res.status(201).json({
        success: true,
        message: "Register successful",
        data: {
          user: newUser,
        },
      });
    } catch (error) {
      return sendApiError(res, error, "Register failed");
    }
  };

  login = async (req: AuthRequest, res: Response) => {
    try {
      // 1. VALIDATION
      const validatedData = loginSchema.parse(req.body);
      const { email, password } = validatedData;

      // 2. FIND USER BY EMAIL
      const user = await db.query.usersTable.findFirst({
        where: eq(usersTable.email, email),
      });

      if (!user) {
        return res.status(401).json({
          success: false,
          message: "Email or password incorrect",
        });
      }

      // 3. CHECK PASSWORD
      const isPasswordValid = await bcrypt.compare(password, user.password);

      if (!isPasswordValid) {
        return res.status(401).json({
          success: false,
          message: "Email or password incorrect",
        });
      }

      const token = jwt.sign(
        {
          id: user.id,
          username: user.username,
          email: user.email,
          role: user.role,
        },
        getJwtSecret(),
        {
          expiresIn: "7d",
          algorithm: "HS256",
        }
      );

      return res.status(200).json({
        success: true,
        message: "Login successful",
        data: {
          token,
          user: {
            id: user.id,
            username: user.username,
            email: user.email,
            role: user.role,
          },
        },
      });
    } catch (error) {
      return sendApiError(res, error, "Login failed");
    }
  };

  getMe = async (req: AuthRequest, res: Response) => {
    try {
      if (!req.user) {
        return res.status(401).json({
          success: false,
          message: "Unauthorized",
        });
      }

      const user = await db.query.usersTable.findFirst({
        where: eq(usersTable.id, req.user.id),
        columns: {
          id: true,
          username: true,
          email: true,
          role: true,
          createdAt: true,
        },
      });

      if (!user) {
        return res.status(404).json({
          success: false,
          message: "User not found",
        });
      }

      return res.status(200).json({
        success: true,
        data: {
          user,
        },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch profile");
    }
  };
}

const authController = new AuthController();

export const register = authController.register;
export const login = authController.login;
export const getMe = authController.getMe;

export default authController;