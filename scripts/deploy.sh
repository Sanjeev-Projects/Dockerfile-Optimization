#!/usr/bin/env bash
set -euo pipefail

IMAGE_REF="${1:?Usage: scripts/deploy.sh <image:tag>}"
CONTAINER_NAME="${APP_CONTAINER_NAME:-dockerfile-optimization-demo}"
APP_PORT="${APP_PORT:-8080}"
CANDIDATE_PORT="${CANDIDATE_PORT:-18080}"
CANDIDATE_NAME="${CONTAINER_NAME}-candidate"
FAIL_HEALTHCHECK="${FAIL_HEALTHCHECK:-false}"

wait_for_health() {
  local container="$1"
  local health

  for _ in $(seq 1 30); do
    health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}missing{{end}}' "$container" 2>/dev/null || true)"
    if [[ "$health" == "healthy" ]]; then
      return 0
    fi
    if [[ "$health" == "unhealthy" || "$health" == "missing" ]]; then
      return 1
    fi
    sleep 1
  done

  return 1
}

restore_previous() {
  local image="$1"

  if [[ -n "$image" ]]; then
    printf 'Restoring previous image %s\n' "$image"
    docker run --detach \
      --name "$CONTAINER_NAME" \
      --publish "127.0.0.1:${APP_PORT}:3000" \
      "$image" >/dev/null
    wait_for_health "$CONTAINER_NAME" || {
      printf 'The previous container did not become healthy.\n' >&2
      return 1
    }
  fi
}

if ! docker image inspect "$IMAGE_REF" >/dev/null 2>&1; then
  docker pull "$IMAGE_REF"
fi

if docker container inspect "$CANDIDATE_NAME" >/dev/null 2>&1; then
  docker rm --force "$CANDIDATE_NAME" >/dev/null
fi

docker run --detach \
  --name "$CANDIDATE_NAME" \
  --env "FAIL_HEALTHCHECK=${FAIL_HEALTHCHECK}" \
  --publish "127.0.0.1:${CANDIDATE_PORT}:3000" \
  "$IMAGE_REF" >/dev/null

if ! wait_for_health "$CANDIDATE_NAME"; then
  docker logs "$CANDIDATE_NAME" >&2 || true
  docker rm --force "$CANDIDATE_NAME" >/dev/null
  printf 'Candidate %s failed its health check; the current deployment was left unchanged.\n' "$IMAGE_REF" >&2
  exit 1
fi
docker rm --force "$CANDIDATE_NAME" >/dev/null

PREVIOUS_IMAGE=""
if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
  PREVIOUS_IMAGE="$(docker inspect --format '{{.Config.Image}}' "$CONTAINER_NAME")"
  docker rm --force "$CONTAINER_NAME" >/dev/null
fi

if ! docker run --detach \
  --name "$CONTAINER_NAME" \
  --publish "127.0.0.1:${APP_PORT}:3000" \
  "$IMAGE_REF" >/dev/null; then
  restore_previous "$PREVIOUS_IMAGE"
  exit 1
fi

if ! wait_for_health "$CONTAINER_NAME"; then
  docker logs "$CONTAINER_NAME" >&2 || true
  docker rm --force "$CONTAINER_NAME" >/dev/null
  restore_previous "$PREVIOUS_IMAGE"
  printf 'Deployment failed health checks; attempted rollback to the previous image.\n' >&2
  exit 1
fi

printf 'Deployed %s on http://127.0.0.1:%s\n' "$IMAGE_REF" "$APP_PORT"
