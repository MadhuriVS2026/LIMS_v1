# Running R & D LIMS with Docker

Needs only Docker Desktop (Windows/macOS) or Docker Engine with the compose plugin (Linux). Python and Node are not needed on the host.

## Start

From the repository root:

```sh
docker compose up -d --build
```

Open http://localhost:5174. The first start takes a few minutes, because it builds both images and seeds the database.

To use a different port: `LIMS_PORT=8080 docker compose up -d --build` (PowerShell: `$env:LIMS_PORT=8080; docker compose up -d --build`).

## Default logins (fresh database)

| User | Password |
|---|---|
| admin | admin123 |
| analyst | analyst123 |
| supervisor | super123 |
| qa | qa123 |

Change these before letting anyone else use the system.

## What runs

- `frontend`: nginx serving the built React app on port 5174. It forwards `/api` to the backend.
- `backend`: FastAPI on port 8443. Only the frontend can reach it; it is not exposed to the host.
- Volume `lims-data`, mounted at `/data`: the SQLite database, attachments, logs and the JWT secret. It survives `docker compose down` and image rebuilds.

On first start, with no database in the volume, the backend seeds users, masters, project master data and the 38 test templates defined in `backend-v2/scripts/template_definitions`. If a database already exists, it is never reseeded.

## Use your existing database instead of a fresh one

A fresh seed does not contain your TRFs, worksheets, or templates that exist only in the live database (for example TPL-A1-0002, TPL-A6A-0002/3/4 and TPL-H1-0001/2). To carry your current `backend-v2/lims.db` over, copy it in before the first start:

```sh
docker compose create
docker compose cp backend-v2/lims.db backend:/data/lims.db
docker compose up -d
```

Stop the local (non-Docker) backend before copying, so the file is not mid-write.

## Configuration

Set these in your shell or in a `.env` file next to `docker-compose.yml`:

| Variable | Default | Purpose |
|---|---|---|
| `LIMS_PORT` | `5174` | Host port for the web UI |
| `JWT_SECRET_KEY` | generated once, stored in the volume | Token signing secret |
| `SAP_USE_LIVE_CLIENT` | `false` | Use the live SAP CPI client instead of the simulator |
| `SAP_CPI_BASE_URL`, `SAP_CPI_USERNAME`, `SAP_CPI_PASSWORD` | empty | SAP CPI connection |
| `SAP_INBOUND_API_KEY` | empty | Key SAP must send to the inbound endpoint |

## Everyday commands

```sh
docker compose logs -f backend      # follow backend logs
docker compose down                 # stop (data kept)
docker compose up -d --build        # rebuild after code changes
```

Back up the database:

```sh
docker compose cp backend:/data/lims.db ./lims-backup.db
```

`docker compose down -v` deletes the volume and **all data** in it.
