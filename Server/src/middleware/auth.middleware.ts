    import { Request, Response, NextFunction } from "express";
    import jwt from "jsonwebtoken";
    import { z } from "zod";
    import { getJwtSecret } from "../config/env";

    const authTokenPayloadSchema = z.object({
        id: z.number().int().positive(),
        username: z.string(),
        email: z.email(),
        role: z.enum(["user", "owner", "community", "admin"]),
    });

    export type AuthTokenPayload = z.infer<typeof authTokenPayloadSchema>;

    export interface AuthRequest extends Request {
        user?: AuthTokenPayload;
    }

    export const authenticate = (req: AuthRequest, res: Response, next: NextFunction) => {
        const authHeader = req.headers.authorization;
        const tokenMatch = authHeader?.match(/^Bearer\s+(\S+)$/i);

        if (!tokenMatch) {
            return res.status(401).json({
                success: false,
                message: "Authentication required",
            });
        }

        try {
            const decoded = jwt.verify(tokenMatch[1], getJwtSecret(), {
                algorithms: ["HS256"],
            });
            const payload = authTokenPayloadSchema.safeParse(decoded);

            if (!payload.success) {
                return res.status(401).json({
                    success: false,
                    message: "Invalid token",
                });
            }

            req.user = payload.data;
            next();
        } catch (error) {
            if (error instanceof jwt.JsonWebTokenError) {
                return res.status(401).json({
                    success: false,
                    message: "Invalid or expired token",
                });
            }

            console.error("Authentication configuration error:", error);
            return res.status(500).json({
                success: false,
                message: "Internal server error",
            });
        }
    };

    export const authorizeRoles = (...allowedRoles: AuthTokenPayload["role"][]) => {
        return (req: AuthRequest, res: Response, next: NextFunction) => {
            if (!req.user) {
                return res.status(401).json({
                    success: false,
                    message: "Authentication required",
                });
            }

            if (!allowedRoles.includes(req.user.role)) {
                return res.status(403).json({
                    success: false,
                    message: "Akses ditolak: role tidak memiliki izin",
                });
            }

            return next();
        };
    };

    export const requireOwner = authorizeRoles("owner");
    export const requireCommunity = authorizeRoles("community");
    export const requireUser = authorizeRoles("user");
    export const requireAdmin = authorizeRoles("admin");
