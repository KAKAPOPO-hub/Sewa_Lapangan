import dotenv from "dotenv";

dotenv.config();

import express from "express";
import authRoutes from "./routes/auth.routes";
import venueRoutes from "./routes/venue.routes";
import courtRoutes from "./routes/court.routes";
import bookingRoutes from "./routes/booking.routes";
import paymentRoutes from "./routes/payment.routes";
import funGameRoutes from "./routes/fun-game.routes";

const app = express();
const PORT = Number(process.env.PORT) || 5000;

app.use(express.json());

app.get("/", (_req, res) => {
  res.send("Hello");
});

app.use("/api/auth", authRoutes);
app.use("/api/venues", venueRoutes);
app.use("/api", courtRoutes);
app.use("/api", bookingRoutes);
app.use("/api/payments", paymentRoutes);
app.use("/api/fun-games", funGameRoutes);

app.use((_req, res) => {
  res.status(404).json({ success: false, message: "Route tidak ditemukan" });
});

app.listen(PORT, () => {
  console.log(`running server from http://localhost:${PORT}`);
});