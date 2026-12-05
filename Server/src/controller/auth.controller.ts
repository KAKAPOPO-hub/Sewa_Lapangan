import { Request, Response } from "express";
import bcrypt from "bcryptjs";
import { eq } from "drizzle-orm";
import { registerSchema, loginSchema } from "../validations/auth.validation";
import { db } from "../config/db";
import { usersTable } from "../config/schema";
import jwt from "jsonwebtoken";
import { getJwtSecret } from "../config/env";
import { sendApiError } from "../utils/api-error";
    


    export class AuthController {

    register = async (req: Request, res: Response) => {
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

     login = async (req: Request, res: Response) => {
        try {
            // 1. VALIDATION
            const validatedData = loginSchema.parse(req.body);
            const { email, password } = validatedData;

            // 2. FIND USER BY EMAIL
            const user = await db.query.usersTable.findFirst({
                where: eq(usersTable.email, email),
            });

            if (!user) {
                return res.status(404).json({
                    success: false,
                    message: "Email or password incorrect",
                });
            }

            // 3. CHECK PASSWORD
            const isPasswordValid = await bcrypt.compare(
                password,
                user.password
            );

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
                    role: user.role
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
    }
    }

    

    export default new AuthController();