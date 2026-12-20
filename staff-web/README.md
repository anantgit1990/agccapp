# AGCC Team — web app

The staff (AG Team) part of the mobile app, for the browser: dashboard, Lead Inbox, lead
details, credit assessment, document verification, case operations, CIBIL and bank balance
checks with customer consent, Create Lead with every product form, agents, and (management
only) Configuration. It is responsive: a sidebar on desktop, a bottom bar on phones, and a
two-pane inbox on wide screens.

React 19 + TypeScript, Vite, React Router, TanStack Query, Tailwind CSS 4, Radix UI. It uses
the same FastAPI backend as the app, under `/api`.

## Run it locally

Needs Node 22.22 or later, and the backend running on port 8001 (see the main README).

```powershell
npm install
npm run dev        # http://localhost:5173, /api is forwarded to http://localhost:8001
```

Point it at another backend with `$env:AGCC_API_URL = "http://host:port"` before `npm run dev`.

The sign-in cookie is marked `Secure`, which browsers accept on `http://localhost` but not on
other plain-http hosts. For a local backend reached from another machine, set
`WEB_REFRESH_COOKIE_SECURE=false` in `backend/.env` (never in production).

## Checks

```powershell
npm run typecheck
npm run lint
npm test
npm run build      # type-checks, then writes dist/
```

## Text

All wording comes from the app's `client/lib/l10n/app_en.arb`, so the web and mobile apps say
the same thing. After changing the ARB file run `npm run strings` to regenerate
`src/i18n/en.ts`. Web-only text (a few labels the app doesn't have) is in `src/i18n/index.ts`.

## Security

- The refresh token is in an httpOnly, Secure, SameSite=Strict cookie scoped to
  `/api/web/auth`; scripts cannot read it. The 15-minute access token is kept in memory only,
  never in localStorage. Every sign-in, refresh and sign-out request carries `X-AGCC-Web: 1`,
  which the backend requires (a cross-site form cannot set it).
- Only staff accounts can sign in. After 5 wrong passwords for one email or mobile, sign-in is
  blocked for 15 minutes.
- Signing out revokes the refresh token on the server and clears all cached data.
- The web server sends a strict Content-Security-Policy and the other security headers
  (`deploy/Caddyfile`).

## Deploy on Render

`render.yaml` (repository root) defines the web app as a free Render static site, `agcc-team`.
It forwards `/api/*` to the backend service at `https://agccapp.onrender.com` and sets the
security and cache headers.

1. In the Render dashboard: **New → Blueprint**, pick the `agccapp` repository and the `main`
   branch, and apply. This creates only `agcc-team`; the existing backend is not touched.
2. Staff open `https://agcc-team.onrender.com`, or the address Render shows if that name was
   taken (custom domains go under the site's **Settings → Custom Domains**).
3. Each push to `main` that changes `staff-web/` redeploys it.

The free backend sleeps when idle, so the first sign-in after a quiet spell can take about a
minute.

## Deploy on your own server

1. Apply the database migrations (`python migrate.py` in `backend/`; this adds the sign-in
   throttle table, `014_staff_login_throttle.sql`).
2. `npm ci && npm run build`, then copy `dist/` to the server (e.g. `/srv/agcc-team`).
3. Add the site block from `deploy/Caddyfile` with your host name and reload Caddy.

The app and the API must be served from the same origin, as that file does. Nothing needs
changing in `CORS_ORIGINS` for this.

## Not included

The language picker: the app only has English so far. When `app_hi.arb` and the others exist,
generate them the same way and add a picker.
