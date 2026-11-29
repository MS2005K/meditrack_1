# MediTrack API (Phase 5)

Base URL (local): `http://localhost:3000`. All `/api/*` routes need `Authorization: Bearer <Firebase ID token>`.
Response envelope: `{ "success": bool, "message": str, "data": any }`; errors add `"code"`.

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | /health | no | liveness |
| GET | /ready | no | DB check (`SELECT 1`) |
| POST | /api/auth/sync | token | find-or-create MySQL profile (201 new, 200 existing). Optional body `{name}` |
| GET/PUT/DELETE | /api/users/me | token (+profile for PUT) | profile; PUT `{name, phone?, bio?}`; DELETE removes DB rows then Firebase user (idempotent) |
| GET/POST | /api/medicines | token+profile | list (`?limit&offset`, default 200, max 500) / create |
| GET/PUT/DELETE | /api/medicines/:id | token+profile | PUT = full replace |
| same 5 routes | /api/reminders, /api/appointments, /api/health-records | | |
| GET | /api/doses?from=&to= | token+profile | taken/skipped marks in a date range (max 62 days) |
| PUT | /api/doses | token+profile | mark one dose slot `{medicine_id, date, time, status(taken|skipped)}`; idempotent (same slot is replaced) |
| DELETE | /api/doses/:id | token+profile | undo a mark |
| POST/DELETE | /api/devices, /api/devices/:token | token+profile | register / remove this phone's FCM token |
| GET/POST/DELETE | /api/notifications (+ `/test`, `/read-all`, `/:id/read`) | token+profile | notification inbox and push test |
| GET/PUT | /api/notification-preferences | token+profile | the four notification switches |
| POST | /api/ai/chat | token+profile | healthcare-only Gemini chat `{message}` -> `{reply, emergency}` |
| GET/DELETE | /api/ai/history | token+profile | stored conversation |

## Bodies (snake_case)
- medicine: `name, dosage, form(Tablet|Capsule|Syrup|Injection|Drops|Other), instructions?, start_date(YYYY-MM-DD), end_date?, notes?`
- reminder: `medicine_id, time("HH:mm"), days([1..7], 1=Mon), enabled`
- appointment: `doctor_name, specialty?, location?, scheduled_at(ISO UTC), notes?, status(upcoming|completed|cancelled)`
- dose log: `medicine_id, date(YYYY-MM-DD, user's local day), time("HH:mm", "00:00" when the medicine has no times), status(taken|skipped)`. A past dose with no row is shown as *missed* by the app (derived, not stored).
- health record: `title, record_type(Lab report|Prescription|Vaccination|Doctor note|Other), record_date, provider?, notes?`

## Status codes
200/201 ok · 400 validation (`VALIDATION_ERROR`) · 401 missing/invalid token · 403 `PROFILE_NOT_SYNCED` · 404 not found (also for another user's row) · 500 generic (no internals leaked).

## Security
UID only from the verified token; every SQL has `user_id = ?` and bound parameters; helmet, CORS allow-list, rate limit (120/min), 100 kb body limit.

## Run locally
`cp .env.example .env.local` → fill DB values (XAMPP: root, empty password) and `FIREBASE_SERVICE_ACCOUNT_BASE64` → `npm install` → `npm run dev`.
Tests (need a `*_test` DB user; see `scripts/setupTestDb.ts`): `npm test`.
