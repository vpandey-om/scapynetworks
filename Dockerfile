FROM python:3.10-slim-bookworm
ARG APP_UID=1000
ARG APP_GID=1000
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1 MPLCONFIGDIR=/app/runtime/matplotlib XDG_CACHE_HOME=/app/runtime/cache SESSION_FILE_DIR=/app/runtime/sessions PORT=8050
RUN apt-get update && apt-get install -y --no-install-recommends bedtools build-essential curl git libgl1 libgomp1 libhdf5-dev libxml2-dev libxslt1-dev zlib1g-dev && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt ./
RUN python -m pip install --upgrade "pip<25.2" "setuptools<70" wheel && python -m pip install numpy==1.26.4 Cython==3.1.2 && python -m pip install -r requirements.txt
COPY . ./
RUN groupadd --gid "${APP_GID}" app && useradd --uid "${APP_UID}" --gid app --create-home app && mkdir -p data output uploaded_data celloracle_cache runtime/sessions runtime/cache runtime/matplotlib && chown -R app:app /app
USER app
EXPOSE 8050
HEALTHCHECK --interval=30s --timeout=5s --start-period=90s --retries=3 CMD curl --fail --silent "http://127.0.0.1:${PORT}/healthz" >/dev/null || exit 1
CMD ["sh", "-c", "exec gunicorn --bind 0.0.0.0:${PORT} --workers ${WEB_WORKERS:-1} --threads ${WEB_THREADS:-4} --timeout ${WEB_TIMEOUT:-0} --access-logfile - --error-logfile - app:server"]
