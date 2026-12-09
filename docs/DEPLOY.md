# Deploying the backend (Railway)

The API runs on [Railway](https://railway.com) (owner's choice, 2026-12-06) as one Docker
service next to a Railway PostgreSQL database. Every push to `main` that changes `backend/`
builds and deploys automatically; database migrations run before the new version takes traffic.

| Piece | Where |
|---|---|
| Image | [`backend/Dockerfile`](../backend/Dockerfile) (multi-stage, Node 22, runs as `node`) |
| Start | `node dist/main` on `$PORT` (set to `8080`) |
| Migrations | Railway pre-deploy command `npx prisma migrate deploy` |
| First admin | `npm run seed:prod` in a `railway ssh` shell (seed compiled into `dist-seed/`) |
| Health check | `GET /api/v1/health` → `200 {"status":"ok","db":"ok"}` |
| Settings | Railway dashboard (listed below). We do not use `railway.json`: Railway has deprecated config as code. |

## 1. One-time setup

1. **Account**: sign up with GitHub, choose **Hobby**. In the account's **Usage** page set an
   alert (e.g. $10) and a hard limit (e.g. $20).
2. **Project**: **New Project → Deploy PostgreSQL**. Pick the region closest to the gym
   (US East for Bolivia).
3. **API service**: in the project, **+ New → GitHub Repo →** this repository (allow Railway's
   GitHub app on it). The first build may fail until the settings below are saved.
4. **Service settings** (API service → Settings):

   | Setting | Value |
   |---|---|
   | Source → Root Directory | `/backend` |
   | Source → Branch | `main` |
   | Build → Builder | Dockerfile (found automatically in `/backend`) |
   | Build → Watch Paths | `/backend/**` (patterns start at the repo root) |
   | Deploy → Pre-deploy Command | `npx prisma migrate deploy` |
   | Deploy → Healthcheck Path | `/api/v1/health` |
   | Deploy → Restart Policy | On failure |
   | Deploy → Replicas | 1 (the scheduler, Socket.IO and the activation failure cap expect one instance) |
   | Deploy → Serverless / App sleeping | **Off** (the 08:00 reminder job and live check-ins need it running) |
   | Networking → Public Networking | **Generate Domain**, target port `8080` → `https://<name>.up.railway.app` |

5. **Variables** (API service → Variables). Generate each secret with
   `node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"`;
   never reuse a value from a local `.env`.

   | Variable | Value |
   |---|---|
   | `NODE_ENV` | `production` |
   | `PORT` | `8080` (the domain's target port) |
   | `DATABASE_URL` | `${{Postgres.DATABASE_URL}}` (reference to the Railway database) |
   | `JWT_ACCESS_SECRET` | new random value |
   | `QR_TOKEN_SECRET` | another new random value |
   | `GYM_TIMEZONE` | `America/La_Paz` |
   | `PUSH_ENABLED` | `false` until Firebase is set, then `true` |
   | `FIREBASE_SERVICE_ACCOUNT_JSON` | base64 service account ([FIREBASE_SETUP.md](FIREBASE_SETUP.md)), only with push |
   | `LOG_LEVEL` | `info` |

   The rest of
   [`backend/.env.example`](../backend/.env.example) has working defaults; Swagger is off in
   production. The `SEED_*` variables are not needed on Railway.

6. **Check**: the deploy logs show `API listening on …`, and
   `https://<name>.up.railway.app/api/v1/health` returns `{"status":"ok","db":"ok"}`.

7. **First admin** (once), from a shell inside the running API service. The database stays
   private: do not add public access to Postgres (Railway then stops supporting the database),
   and `railway connect Postgres --tunnel-only` failed for us ("port forwarding rides your
   dev.new session", 2026-12-09). On your PC, in `backend/`:

   ```bash
   npm install -g @railway/cli
   railway login
   railway link            # workspace, project, environment production
   railway ssh --service <API service name>
   ```

   The first `railway ssh` asks to register your PC's public SSH key; answer yes. In the
   container's shell (it already has the private `DATABASE_URL`):

   ```bash
   SEED_ADMIN_PHONE=+591XXXXXXXX SEED_ADMIN_PASSWORD='<temporary password>' npm run seed:prod
   exit
   ```

   `seed:prod` runs the seed compiled into the image (`dist-seed/`). It creates the gym settings, placeholder prices (set the real ones in the app: Más → Precios)
   and the admin, who must change the password on first login. Running it again changes nothing.
   Never run `npm run seed:demo` against this database.

8. **App**: put the URL in `mobile/config/staging.json` (`API_BASE_URL`) and build with
   `--dart-define-from-file=config/staging.json`. Test on a phone with Wi-Fi off. Release builds
   only allow HTTPS, which the Railway domain provides.

## 2. Day to day

- **Deploy**: push to `main`. Railway builds the image, runs the migrations in a separate
  container, starts the new version and moves traffic only when the health check passes. If the
  build, the migration or the health check fails, the previous version keeps running.
- **Logs**: API service → Deployments → a deployment → Logs (7 days on Hobby).
- **Roll back**: Deployments → an earlier deployment → Redeploy. Migrations are not undone, so
  a migration that removes or renames data must be released in steps (add, migrate code, remove).
- **Restarts**: the API stops cleanly on SIGTERM (Nest shutdown hooks).

## 3. Before real members use it

- Backups: check what Railway's Postgres backups cover on the current plan, and add a nightly
  `pg_dump` copied outside Railway (payments must never be lost).
- CI: a GitHub Actions workflow with the backend gates, then turn on **Wait for CI** in the
  service settings, so a failing commit is never deployed.
- A production environment deployed from its own branch, separate from staging.

## Test the image locally

```bash
docker build -t gym-api backend
docker run --rm -e DATABASE_URL=<url> gym-api npx prisma migrate deploy
docker run --rm -p 8080:8080 -e PORT=8080 -e NODE_ENV=production -e DATABASE_URL=<url> \
  -e JWT_ACCESS_SECRET=<random> -e QR_TOKEN_SECRET=<random> gym-api
```

From a container, the compose database is `host.docker.internal:5433`.
