import { Router } from "express";
import { getMe, login, register } from "../controller/auth.controller";
import { authenticate } from "../middleware/auth.middleware";

const authRoutes = Router();

authRoutes.post("/register", register);
authRoutes.post("/login", login);
authRoutes.get("/me", authenticate, getMe);

export default authRoutes;
