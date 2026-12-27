#!/usr/bin/env bash
# Uruchamia skrypt wdrożeniowy na VPS przez SSH.
set -euo pipefail

: "${VPS_SSH_PRIVATE_KEY:?Ustaw sekret VPS_SSH_PRIVATE_KEY}"
: "${VPS_KNOWN_HOSTS:?Ustaw sekret VPS_KNOWN_HOSTS}"
if [[ ! "$VPS_HOST" =~ ^[[:alnum:]][[:alnum:].:-]*$ ||
      ! "$VPS_USER" =~ ^[[:alnum:]_][[:alnum:]_.-]*$ ||
      ! "$VPS_PORT" =~ ^[1-9][0-9]{0,4}$ ]] || (( VPS_PORT > 65535 )); then
  echo "::error::Sprawdź wartości sekretów VPS_HOST, VPS_USER i VPS_PORT."
  exit 1
fi
if [[ ! "$ML_IMAGE" =~ ^ghcr\.io/[a-z0-9._-]+/[a-z0-9._-]+@sha256:[0-9a-f]{64}$ ]]; then
  echo "::error::Brak prawidłowego adresu opublikowanego obrazu."
  exit 1
fi

umask 077
ssh_dir="$(mktemp -d "$RUNNER_TEMP/ml-service-ssh.XXXXXX")"
trap 'rm -rf -- "$ssh_dir"' EXIT
printf '%s\n' "$VPS_SSH_PRIVATE_KEY" > "$ssh_dir/key"
printf '%s\n' "$VPS_KNOWN_HOSTS" > "$ssh_dir/known_hosts"
ssh -T -o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=15 \
  -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$ssh_dir/known_hosts" \
  -o GlobalKnownHostsFile=/dev/null \
  -i "$ssh_dir/key" -p "$VPS_PORT" -l "$VPS_USER" "$VPS_HOST" \
  "ML_IMAGE=$ML_IMAGE bash -s" < .github/scripts/deployment/DeploymentScript.sh
