#!/usr/bin/env bash
set -euo pipefail

IMAGE_REPOSITORY="${IMAGE_REPOSITORY:?Set IMAGE_REPOSITORY, for example docker.io/your-user/dockerfile-optimization-demo}"
VERSION="${1:?Usage: scripts/build-image.sh <version-tag> [--latest]}"
LATEST="${2:-}"

if [[ ! "$VERSION" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]]; then
  printf 'Invalid Docker image tag: %s\n' "$VERSION" >&2
  exit 2
fi

if [[ "$LATEST" != "" && "$LATEST" != "--latest" ]]; then
  printf 'The only supported second argument is --latest.\n' >&2
  exit 2
fi

GIT_SHA="$(git rev-parse HEAD)"
TAGS=(--tag "${IMAGE_REPOSITORY}:${VERSION}" --tag "${IMAGE_REPOSITORY}:${GIT_SHA}")

if [[ "$LATEST" == "--latest" ]]; then
  TAGS+=(--tag "${IMAGE_REPOSITORY}:latest")
fi

docker build \
  --file Dockerfile \
  --build-arg "APP_VERSION=${VERSION}" \
  "${TAGS[@]}" \
  .

printf 'Built tags for commit %s: %s:%s %s:%s\n' \
  "$GIT_SHA" "$IMAGE_REPOSITORY" "$VERSION" "$IMAGE_REPOSITORY" "$GIT_SHA"
if [[ "$LATEST" == "--latest" ]]; then
  printf 'Also tagged %s:latest\n' "$IMAGE_REPOSITORY"
fi
