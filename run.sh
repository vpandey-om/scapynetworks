#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$PROJECT_DIR"

usage() {
    cat <<'EOF'
Usage:
  ./run.sh              Build, start, and verify ScapyNetworks
  ./run.sh start        Same as above
  ./run.sh stop         Stop and remove the container
  ./run.sh restart      Restart and verify the application
  ./run.sh status       Show status and test health
  ./run.sh logs         Follow logs (Ctrl+C exits)
  ./run.sh help         Show this help
EOF
}

require_docker() {
    command -v docker >/dev/null 2>&1 || {
        echo "ERROR: Docker is not installed or is not in PATH." >&2
        exit 1
    }
    docker compose version >/dev/null 2>&1 || {
        echo "ERROR: Docker Compose v2 is unavailable." >&2
        exit 1
    }
    docker info >/dev/null 2>&1 || {
        echo "ERROR: Docker is not running or this user cannot access it." >&2
        exit 1
    }
}

ensure_env() {
    if [[ ! -f .env ]]; then
        cp .env.example .env
        echo "Created .env from .env.example"
    fi
    if grep -q '^SECRET_KEY=replace-with-a-long-random-value$' .env ||
       ! grep -q '^SECRET_KEY=.' .env; then
        command -v openssl >/dev/null 2>&1 || {
            echo "ERROR: openssl is required to generate the session key." >&2
            exit 1
        }
        local secret
        secret=$(openssl rand -hex 32)
        if grep -q '^SECRET_KEY=' .env; then
            sed -i "s/^SECRET_KEY=.*/SECRET_KEY=$secret/" .env
        else
            printf '\nSECRET_KEY=%s\n' "$secret" >> .env
        fi
        unset secret
        echo "Generated a private local session key in .env"
    fi
}

env_value() {
    local key=$1 default=$2 value
    value=${!key:-}
    if [[ -z $value ]]; then
        value=$(sed -n "s/^${key}=//p" .env | tail -n 1)
    fi
    printf '%s' "${value:-$default}"
}

wait_for_app() {
    local port=$1
    echo "Waiting for ScapyNetworks on port $port..."
    for _ in {1..60}; do
        if curl --fail --silent --max-time 2 "http://127.0.0.1:${port}/healthz" >/dev/null 2>&1; then
            echo "Health check: PASS"
            if curl --fail --silent --max-time 5 --output /dev/null \
                "http://127.0.0.1:${port}/scapynetworks/"; then
                echo "Application route: PASS"
                echo
                echo "ScapyNetworks is ready:"
                echo "  http://localhost:${port}/scapynetworks/"
                return 0
            fi
        fi
        sleep 2
    done
    echo "ERROR: Application did not become ready within 120 seconds." >&2
    docker compose ps || true
    docker compose logs --tail=100 scappynetworks || true
    return 1
}

start_app() {
    require_docker
    ensure_env
    local port
    port=$(env_value SCAPPYNETWORKS_PORT 8050)
    echo "Building and starting ScapyNetworks..."
    docker compose config --quiet
    docker compose up -d --build
    wait_for_app "$port"
    docker compose ps
}

stop_app() {
    require_docker
    ensure_env
    docker compose down
    echo "ScapyNetworks stopped. Research data was preserved."
}

status_app() {
    require_docker
    ensure_env
    local port
    port=$(env_value SCAPPYNETWORKS_PORT 8050)
    docker compose ps
    if curl --fail --silent --max-time 5 "http://127.0.0.1:${port}/healthz"; then
        echo
        echo "Application: http://localhost:${port}/scapynetworks/"
    else
        echo
        echo "Health check: FAIL" >&2
        exit 1
    fi
}

case "${1:-start}" in
    start) start_app ;;
    stop) stop_app ;;
    restart)
        stop_app
        start_app
        ;;
    status) status_app ;;
    logs)
        require_docker
        ensure_env
        docker compose logs -f scappynetworks
        ;;
    help|-h|--help) usage ;;
    *)
        usage >&2
        exit 2
        ;;
esac
