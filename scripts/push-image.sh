#!/usr/bin/env bash
set -euo pipefail

IMAGE_REPOSITORY="${IMAGE_REPOSITORY:?Set IMAGE_REPOSITORY, for example docker.io/your-user/dockerfile-optimization-demo}"
VERSION="${1:?Usage: scripts/push-image.sh <version-tag> [--latest]}"
LATEST="${2:-}"
GIT_SHA="$(git rev-parse HEAD)"

if [[ "$LATEST" != "" && "$LATEST" != "--latest" ]]; then
  printf 'The only supported second argument is --latest.\n' >&2
  exit 2
fi

docker push "${IMAGE_REPOSITORY}:${VERSION}"
docker push "${IMAGE_REPOSITORY}:${GIT_SHA}"

if [[ "$LATEST" == "--latest" ]]; then
  docker push "${IMAGE_REPOSITORY}:latest"
fi
