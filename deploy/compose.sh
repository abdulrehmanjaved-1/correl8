#!/usr/bin/env bash
# Build and run Correl8 with Docker Compose.
#   deploy/compose.sh build   build the images from this checkout
#   deploy/compose.sh up      start (default), then print container status
#   deploy/compose.sh stop    stop; data volumes are kept
#   deploy/compose.sh logs    follow the API log
# Secrets are created once in ~/.correl8 and reused.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -f .env ]] || cp env.example .env
for s in jwt_secret redis_password postgres_app_password postgres_agent_password; do
  [[ -f ~/.correl8/$s ]] || ./start.sh secrets >/dev/null
done
[[ -f ~/.correl8/postgres_password ]] || (umask 077; openssl rand -hex 24 > ~/.correl8/postgres_password)
export JWT_SECRET_KEY="$(cat ~/.correl8/jwt_secret)"
export REDIS_PASSWORD="$(cat ~/.correl8/redis_password)"
export POSTGRES_PASSWORD="$(cat ~/.correl8/postgres_password)"
export POSTGRES_APP_PASSWORD="$(cat ~/.correl8/postgres_app_password)"
export POSTGRES_AGENT_PASSWORD="$(cat ~/.correl8/postgres_agent_password)"
export DOCKER_BUILDKIT=1
COMPOSE=(docker compose --env-file .env -f infra/docker/docker-compose.yml --profile daemon)
[[ -f deploy/override.yml ]] && COMPOSE+=(-f deploy/override.yml)
case "${1:-up}" in
  build) "${COMPOSE[@]}" build ;;
  up)    "${COMPOSE[@]}" up -d
         "${COMPOSE[@]}" ps --format 'table {{.Name}}\t{{.Status}}\t{{.Ports}}'
         echo "Console: http://localhost:6987  (first run: deploy/compose.sh setup-code)" ;;
  stop)  "${COMPOSE[@]}" down ;;
  logs)  docker logs -f c8-backend ;;
  setup-code) docker logs c8-backend 2>&1 | grep -o 'First-run setup code: [0-9a-f]*' | tail -1 ;;
  *) echo "usage: $0 [build|up|stop|logs|setup-code]"; exit 2 ;;
esac
