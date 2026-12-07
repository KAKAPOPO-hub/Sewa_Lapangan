<!-- antislop:start -->
## antislop
For UI, copy, people, mobile layout, code comments, or a pixel clone from a reference, read these installed skill files directly (use these paths even if a same-named global skill exists):
- Core filter, UI, copy, or code comments: `antislop`: `.opencode/skills/antislop/SKILL.md`
- UI / visual: `antislop-ui`: `.opencode/skills/antislop-ui/SKILL.md`
- People: `antislop-human`: `.opencode/skills/antislop-human/SKILL.md`
- Mobile / responsive: `antislop-layoutmobile`: `.opencode/skills/antislop-layoutmobile/SKILL.md`
Before starting UI, web, copy, or code comment work, follow the core's "Two Usage Modes" section in strict order: explicit session instruction first, then global preference, then ask. A session instruction always wins. For a resolved mode, say `antislop active: <mode> (session override).` or `antislop active: <mode> (global preference).` once before presenting findings or making edits, using the actual mode and source. Acknowledging the user's request without naming the source does not replace this notice. For a task with no UI, copy, interface, or comment surface, do not load or apply antislop and do not ask the mode question.
Only an explicit choice of antislop during or after selects a session mode. A request to review, audit, or avoid file edits does not select a mode; read the global preference in that case. Another skill's mode does not select antislop's mode.
If the mode is unresolved, ask during/after and end the response; wait for the answer before any UI review, planning, or concept. For read-only tasks, put the active-mode notice only at the start of the final answer, never in progress messages. For editing tasks, announce before the first edit and omit it from the final answer.
To update antislop later: `npx antislop-ai --update`, or run `npx antislop-ai` and pick Overwrite them.
<!-- antislop:end -->

# AGENTS.md

## Layout
- Two independent projects with no root manifest: `mobile/` (Flutter, Dart SDK `^3.12.2`) and `Server/` (Express 5 + TypeScript + Drizzle + PostgreSQL). Run npm/flutter commands inside the relevant folder.
- `Server/src/config/schema.ts` is the only Drizzle schema; migrations and snapshots live in `Server/drizzle/`.
- Read `Server/BOOKING_API.md` and `Server/COURT_API.md` before changing booking/court/payment behavior. For any mobile UI work, follow root `SKILL.md` (Indonesian copy + anti-slop rules).
- `Server/payment.routes.ts` only mounts `GET /me`, `GET /me/:id`, `POST /:id/pay` (dummy pay used by the app). The manual proof upload / owner verification endpoints described in `BOOKING_API.md` are not implemented.
- `fun_games` tables, `mobile/lib/pages/fun_game.dart`, and read-only `GET /api/fun-games` exist. There is no fun-game join endpoint yet.

## Server
- Setup/run from `Server`: `npm install`, then `npm run dev` (nodemon + tsx on `src/index.ts`, `PORT` default 5000). No build/start/typecheck script exists.
- `Server/.env` (gitignored) needs `DATABASE_URL`, `JWT_SECRET` (auth throws if missing), and `CLOUDINARY_*`. Optional payment destination vars are listed in `BOOKING_API.md`.
- Apply migrations from `Server`: `npm run db:migrate`. Edit `src/config/schema.ts` first; only migrate is scripted, generate new SQL with drizzle-kit.
- Tests use `node:test` + fake DBs and need no live database: `npm test`. The script enumerates every test file, so a new `*.test.ts` will not run until added to `package.json`. Single file: `npx tsx --test src/validations/booking.validation.test.ts`.
- Route mounts: `/api/auth`, `/api/venues`, `/api` (courts + bookings), `/api/payments`, `/api/fun-games`. Court and booking paths are not under their own prefix.
- Roles in JWT are `user`, `owner`, `community`, `admin`; guards are `requireUser`/`requireOwner`/`requireCommunity`/`requireAdmin`. One Venue per owner (`venues_owner_id_unique`).
- Server owns money and state: clients send `court_id`, date, hours, payment method; server computes `total_price`/amount, sets booking/payment status, and rejects extra fields. Keep it that way.

## Mobile
- Run from `mobile`: `flutter pub get`, `flutter analyze`, `flutter test`. Run on emulator: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api` (see `mobile/README.md` for Dev Tunnel).
- `lib/services/api.dart` is the only HTTP layer; call `ApiService` from pages instead of building requests or URLs. It normalizes the `/api` path and attaches the Bearer token.
- Default `API_BASE_URL` is the configured Dev Tunnel URL. `mobile/test/services/api_test.dart` asserts that default origin, so changing it requires updating the test too.
- JWT and user JSON live in `SharedPreferences` (not secure storage); `getSession()` logs out on unknown roles. Use the same storage flow unless explicitly migrating.
- Use `lib/theme/app_theme.dart` tokens (`CourtColors`, `CourtSpacing`, `CourtRadius`, `CourtTheme.light`) instead of hardcoded colors/spacing.
- No state-management or router package: screens are `StatefulWidget`s in `lib/pages` using `FutureBuilder` and named routes in `main.dart`. Don't add a new dependency without a concrete reason.
- Tests mock HTTP via `ApiService.clientForTesting = ...` and call `SharedPreferences.setMockInitialValues({})` in `setUp`; copy that pattern.
