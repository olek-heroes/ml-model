#!/usr/bin/env bash
# Wdraża usługę ML w prywatnej sieci istniejącego stosu EnerShift.
set -euo pipefail

: "${ML_IMAGE:?Brak adresu opublikowanego obrazu}"
export ML_IMAGE
cd "$HOME/Projects/Enershift"

# Plik .env stosu może nadpisać domyślną nazwę projektu.
defaults_file="$(mktemp)"
trap 'rm -f -- "$defaults_file"' EXIT
printf 'COMPOSE_PROJECT_NAME=enershift\n' > "$defaults_file"
compose=(docker compose --project-directory . --env-file "$defaults_file" --env-file .env
  -f ml-service/docker-compose.yaml)

if "${compose[@]}" up -d --no-deps --pull always --wait --wait-timeout 60 ml-service; then
  exit 0
else
  rollout_status=$?
  "${compose[@]}" logs --tail 100 ml-service || true
  exit "$rollout_status"
fi
