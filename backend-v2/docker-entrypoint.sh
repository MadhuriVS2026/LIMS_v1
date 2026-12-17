#!/bin/sh
# First-run setup for the LIMS backend container, then hand over to the app.
set -e

DATA_DIR=/data
DB_FILE="$DATA_DIR/lims.db"
SECRET_FILE="$DATA_DIR/.jwt_secret"

mkdir -p "$DATA_DIR/logs" "$DATA_DIR/attachments"

# Run a command as the unprivileged "app" user.
as_app() {
    setpriv --reuid=app --regid=app --init-groups "$@"
}

# JWT secret: use the one supplied, otherwise generate once and keep it in the
# volume so logins survive restarts. The built-in default is never used.
DEFAULT_SECRET="change-me-in-production-use-strong-secret"
if [ -z "$JWT_SECRET_KEY" ] || [ "$JWT_SECRET_KEY" = "$DEFAULT_SECRET" ]; then
    if [ ! -s "$SECRET_FILE" ]; then
        python -c "import secrets; print(secrets.token_urlsafe(48))" > "$SECRET_FILE"
        chmod 600 "$SECRET_FILE"
    fi
    JWT_SECRET_KEY="$(cat "$SECRET_FILE")"
    export JWT_SECRET_KEY
fi

chown -R app:app "$DATA_DIR"

# Seed only when there is no database yet. seed_data.py DROPS every table, so
# it must never run against an existing database (including one copied in).
if [ ! -f "$DB_FILE" ]; then
    echo "[entrypoint] No database at $DB_FILE. Seeding a fresh one..."
    as_app python -m scripts.seed_data
    as_app python -m scripts.seed_new_roles
    as_app python -m scripts.seed_project_master
    as_app python -m scripts.seed_test_templates
    echo "[entrypoint] Seeding complete."
else
    echo "[entrypoint] Existing database found at $DB_FILE. Skipping seed."
fi

exec setpriv --reuid=app --regid=app --init-groups "$@"
