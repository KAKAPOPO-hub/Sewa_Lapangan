import {
  pgTable,
  pgEnum,
  serial,
  integer,
  varchar,
  text,
  timestamp,
  date,
} from "drizzle-orm/pg-core";

export const userRoleEnum = pgEnum("user_role", ["user", "owner", "community"]);
export const bookingStatusEnum = pgEnum("booking_status", [
  "pending",
  "paid",
  "cancelled",
]);
export const participantStatusEnum = pgEnum("participant_status", [
  "joined",
  "cancelled",
]);

// 1. USERS
export const usersTable = pgTable("users", {
  id: serial("id").primaryKey(),
  username: varchar("username", { length: 50 }).notNull(),
  email: varchar("email", { length: 100 }).notNull().unique(),
  password: varchar("password", { length: 255 }).notNull(),
  role: userRoleEnum("role").notNull().default("user"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// 2. VENUES / LAPANGAN
export const venuesTable = pgTable("venues", {
  id: serial("id").primaryKey(),
  ownerId: integer("owner_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  name: varchar("name", { length: 120 }).notNull(),
  category: varchar("category", { length: 50 }).notNull(), // futsal, badminton, mini_soccer, basket, dll
  address: text("address").notNull(),
  pricePerHour: integer("price_per_hour").notNull(),
  openHour: integer("open_hour").notNull().default(6), // misal 6 (06:00)
  closeHour: integer("close_hour").notNull().default(23), // misal 23 (23:00)
  imageUrl: text("image_url"),
  imagePublicId: text("image_public_id"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// 3. BOOKINGS
export const bookingsTable = pgTable("bookings", {
  id: serial("id").primaryKey(),
  userId: integer("user_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  venueId: integer("venue_id")
    .notNull()
    .references(() => venuesTable.id, { onDelete: "cascade" }),
  bookingDate: date("booking_date").notNull(), // format YYYY-MM-DD
  startHour: integer("start_hour").notNull(), // misal 19 (19:00)
  durationHours: integer("duration_hours").notNull().default(1),
  totalPrice: integer("total_price").notNull(),
  status: bookingStatusEnum("status").notNull().default("pending"),
  paymentProofUrl: text("payment_proof_url"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// 4. FUN GAMES (Dikelola Komunitas)
export const funGamesTable = pgTable("fun_games", {
  id: serial("id").primaryKey(),
  communityId: integer("community_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  venueId: integer("venue_id").references(() => venuesTable.id, {
    onDelete: "set null",
  }),
  title: varchar("title", { length: 120 }).notNull(),
  category: varchar("category", { length: 50 }).notNull(),
  playDate: date("play_date").notNull(),
  startHour: integer("start_hour").notNull(),
  maxPlayers: integer("max_players").notNull(),
  feePerPerson: integer("fee_per_person").notNull().default(0),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// 5. PESERTA FUN GAME
export const funGameParticipantsTable = pgTable("fun_game_participants", {
  id: serial("id").primaryKey(),
  funGameId: integer("fun_game_id")
    .notNull()
    .references(() => funGamesTable.id, { onDelete: "cascade" }),
  userId: integer("user_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  status: participantStatusEnum("status").notNull().default("joined"),
  joinedAt: timestamp("joined_at").defaultNow().notNull(),
});

// 6. CHAT MESSAGES (Group Chat per Fun Game)
export const chatMessagesTable = pgTable("chat_messages", {
  id: serial("id").primaryKey(),
  funGameId: integer("fun_game_id")
    .notNull()
    .references(() => funGamesTable.id, { onDelete: "cascade" }),
  senderId: integer("sender_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  message: text("message").notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});