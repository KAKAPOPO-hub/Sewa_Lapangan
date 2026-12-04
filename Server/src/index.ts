import dotenv from "dotenv";

dotenv.config();

import express from "express";
import authRoutes from "./routes/auth.routes";

const app = express();
const PORT = Number(process.env.PORT) || 3000;

app.use(express.json());

app.get("/", (_req, res) => {
  res.send("Hello");
});

app.use("/api/auth", authRoutes);

app.use((_req, res) => {
  res.status(404).json({ success: false, message: "Route tidak ditemukan" });
});

app.listen(PORT, () => {
  console.log(`running server from http://localhost:${PORT}`);
});