# Dockerfile Optimization & Image Tagging

This project uses a small TypeScript HTTP service to compare a single-stage Docker image with an optimized multi-stage image, then demonstrates immutable version tags, registry publishing, health-checked deployment, and rollback.

## What is included

- `Dockerfile.single-stage`: baseline image based on Debian, retaining build dependencies and source.
- `Dockerfile`: multi-stage build using Alpine; the runtime receives only compiled JavaScript and runs as the non-root `node` user.
- `.dockerignore`: keeps local dependencies, test files, scripts, and Git metadata out of the build context.
- `/` returns the running release version; `/health` is used by Docker and the deployment script.
- `scripts/compare-images.sh`, `scripts/build-image.sh`, `scripts/push-image.sh`, and `scripts/deploy.sh` automate the exercise.

## Prerequisites

- Docker Engine/Desktop running
- Node.js 22+ and npm for local tests
- A Docker Hub or Artifactory repository and credentials if pushing images

Install dependencies and run the tests:

```sh
npm ci
npm test
```

## Compare image sizes

```sh
./scripts/compare-images.sh
```

The script builds both images and prints their sizes. The multi-stage image should be smaller because it uses an Alpine runtime and excludes TypeScript, npm development dependencies, tests, and source files. Record the values from your machine here:

| Image | Size |
|---|---:|
| Single-stage (`dockerfile-optimization-demo:single-stage`) | 1.66 GB |
| Multi-stage (`dockerfile-optimization-demo:multi-stage`) | 234 MB |

These measurements were taken with Docker 29.9.2 on this project. Image size depends on the platform and upstream base-image versions, so rerun the comparison in your environment.

## Build and tag releases

Set the repository name to your Docker Hub or Artifactory image path, then build and push the first release:

```sh
export IMAGE_REPOSITORY=docker.io/YOUR_DOCKERHUB_USER/dockerfile-optimization-demo
docker login
./scripts/build-image.sh v1
./scripts/push-image.sh v1
```

Make a real application change in `src/server.ts`, run `npm test`, and commit that change. Build the new commit as `v2`, and also tag it `latest`:

```sh
./scripts/build-image.sh v2 --latest
./scripts/push-image.sh v2 --latest
```

Each build gets both its release tag (`v1` or `v2`) and the full Git commit SHA. The optional `--latest` tag is only moved for the release you choose. Replace the Docker Hub username above with your account; the registry URL will then be `https://hub.docker.com/r/YOUR_DOCKERHUB_USER/dockerfile-optimization-demo`.

## Deploy, simulate failure, and roll back

The deployment script stages a candidate on a temporary local port and checks its container health before replacing the current container. Set `FAIL_HEALTHCHECK=true` to simulate an unhealthy release; the script rejects it and leaves the running deployment untouched.

```sh
./scripts/deploy.sh "$IMAGE_REPOSITORY:v1"
curl http://127.0.0.1:8080/

./scripts/deploy.sh "$IMAGE_REPOSITORY:v2"
curl http://127.0.0.1:8080/

FAIL_HEALTHCHECK=true ./scripts/deploy.sh "$IMAGE_REPOSITORY:v2"  # expected to fail safely
./scripts/deploy.sh "$IMAGE_REPOSITORY:v1"                       # roll back to the known-good image
curl http://127.0.0.1:8080/
```

The response includes the deployed version, making the release switch visible. The same image reference can be used to roll back after a failed deployment because the old image remains available in the registry.

## Cleanup

```sh
docker rm -f dockerfile-optimization-demo 2>/dev/null || true
docker image rm dockerfile-optimization-demo:single-stage dockerfile-optimization-demo:multi-stage
```
