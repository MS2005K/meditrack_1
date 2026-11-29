# MediTrack backend

## Run on your PC (XAMPP)
1. Start MySQL in XAMPP; import `../database/schema.sql` in phpMyAdmin.
2. `npm install`
3. Open `.env.local` (already provided, local defaults, no secrets). Fill `FIREBASE_SERVICE_ACCOUNT_BASE64` later (Phase 3).
4. `npm run dev` -> http://localhost:3000/health and /ready
   (`/api/*` routes need a Firebase token, so use Postman in Phase 7.)

## Tests (use a throw-away DB named *_test, never your real one)
Windows PowerShell with XAMPP root (empty password):
`$env:DB_USER="root"; $env:DB_PASSWORD=""; $env:DB_NAME="meditrack_test"; npm test`

## Other
`npm run typecheck` · `npm run build` · `npm start` · API list: `API_DOCUMENTATION.md`
