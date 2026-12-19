#!/usr/bin/env bash
set -euo pipefail

IMAGE_REPOSITORY="${IMAGE_REPOSITORY:-dockerfile-optimization-demo}"

docker build \
  --file Dockerfile.single-stage \
  --build-arg APP_VERSION=baseline \
  --tag "${IMAGE_REPOSITORY}:single-stage" \
  .

docker build \
  --file Dockerfile \
  --build-arg APP_VERSION=optimized \
  --tag "${IMAGE_REPOSITORY}:multi-stage" \
  .

printf '\nBuilt image sizes:\n'
docker image ls "$IMAGE_REPOSITORY" \
  --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}' |
  grep -E 'single-stage|multi-stage'
