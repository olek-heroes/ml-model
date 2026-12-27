#!/usr/bin/env bash
# Buduje obraz usługi ML i publikuje go w GHCR.
set -euo pipefail

case "$VPS_PLATFORM" in
  linux/amd64|linux/arm64) ;;
  *) echo "::error::VPS_PLATFORM musi mieć wartość linux/amd64 lub linux/arm64."; exit 1 ;;
esac

image="ghcr.io/${GITHUB_REPOSITORY,,}"
metadata="$RUNNER_TEMP/ml-service-image.json"
export DOCKER_CONFIG
DOCKER_CONFIG="$(mktemp -d "$RUNNER_TEMP/ml-service-docker.XXXXXX")"
trap 'rm -rf -- "$DOCKER_CONFIG"' EXIT
printf '%s' "$GHCR_TOKEN" | docker login ghcr.io --username "$GITHUB_ACTOR" --password-stdin
unset GHCR_TOKEN
docker buildx build --platform "$VPS_PLATFORM" --push \
  --tag "$image:$GITHUB_SHA" --metadata-file "$metadata" .
digest="$(jq -er '."containerimage.digest" | select(test("^sha256:[0-9a-f]{64}$"))' "$metadata")"
printf 'image=%s@%s\n' "$image" "$digest" >> "$GITHUB_OUTPUT"
