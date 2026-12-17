FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

COPY requirements/base.txt requirements/base.txt
RUN pip install -r requirements/base.txt

COPY src ./src
COPY scripts ./scripts
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

# Windows checkouts may use CRLF, which breaks the shebang line.
RUN sed -i 's/\r$//' /usr/local/bin/docker-entrypoint.sh \
    && chmod +x /usr/local/bin/docker-entrypoint.sh \
    && useradd --system --create-home --uid 10001 app \
    && mkdir -p /data \
    && chown -R app:app /data /app

# All mutable state (database, attachments, logs, JWT secret) lives in /data.
ENV DATABASE_URL=sqlite+aiosqlite:////data/lims.db \
    ATTACHMENT_STORAGE_PATH=/data/attachments \
    LOG_FILE_PATH=/data/logs/application.log \
    DEBUG=false

VOLUME ["/data"]
EXPOSE 8443

HEALTHCHECK --interval=15s --timeout=5s --start-period=60s --retries=5 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8443/', timeout=4)" || exit 1

# Entrypoint starts as root only to fix /data ownership, then drops to "app".
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["python", "-m", "uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8443"]
