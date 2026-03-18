# Panic Button Backend (Node + TypeScript + Postgres)

Implements the backend feature specification for the Panic Button app:

- Automatic emergency sessions
- Location updates and tracking
- Device battery monitoring
- Journey monitoring
- User / emergency contact management

## Stack

- Node.js + TypeScript + Express
- PostgreSQL
- REST API (JSON)

## Setup

1. Install dependencies:

```bash
cd backend
npm install
```

2. Create a Postgres database and set `DATABASE_URL` in a `.env` file in `backend/`:

```bash
DATABASE_URL=postgres://user:password@localhost:5432/panic_button
PORT=4000
# Optional notification providers
SENDGRID_API_KEY=...
SENDGRID_FROM_EMAIL=...
TELEGRAM_BOT_TOKEN=...
# Path to Firebase service account JSON used by firebase-admin
FIREBASE_SERVICE_ACCOUNT=./firebase-service-account.json
```

3. Place your Firebase service account JSON in `backend/` and ensure the
`FIREBASE_SERVICE_ACCOUNT` path points to it.

4. Apply schema:

```bash
psql "$DATABASE_URL" -f schema.sql
```

5. Start the dev server:

```bash
npm run dev
```

Health check:

```bash
curl http://localhost:4000/health
```

