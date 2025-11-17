#!/usr/bin/env bash
set -euo pipefail

# Build an ephemeral image for ttl.sh and update the Kubernetes manifest.
# ttl.sh image format: ttl.sh/<name>:<ttl>
# TTL can be 5m, 1h, 24h, etc. Default: 5m
# Usage: ./build-and-push-ttl.sh [TTL]

TTL=${1:-${TTL:-1h}}
MANIFEST="01-deployment.yaml"

# Generate a lowercase UUID
if command -v uuidgen >/dev/null 2>&1; then
  UUID=$(uuidgen | tr '[:upper:]' '[:lower:]')
else
  UUID=$(python3 - <<'PY'
import uuid; print(str(uuid.uuid4()))
PY
)
fi

IMAGE="ttl.sh/${UUID}:${TTL}"

echo "[info] UUID: ${UUID}"
echo "[info] TTL: ${TTL}"
echo "[info] Image: ${IMAGE}"

echo "[step] docker build -t ${IMAGE} ."
docker build -t "${IMAGE}" .

echo "[step] docker push ${IMAGE}"
docker push "${IMAGE}"

if [[ ! -f "${MANIFEST}" ]]; then
  echo "[error] ${MANIFEST} not found" >&2
  exit 1
fi

# Update the image field in the manifest
# Prefer yq if available for YAML-aware edit; fallback to sed.
if command -v yq >/dev/null 2>&1; then
  echo "[step] Updating image in ${MANIFEST} using yq"
  IMAGE="$IMAGE" yq -i '.spec.template.spec.containers[0].image = strenv(IMAGE)' "${MANIFEST}"
else
  echo "[step] Updating image in ${MANIFEST} using sed"
  # GNU sed vs BSD (macOS) sed handling
  if sed --version >/dev/null 2>&1; then
    # GNU sed
    sed -i -E "s|^([[:space:]]*image:[[:space:]]*).*$|\\1${IMAGE}|" "${MANIFEST}"
  else
    # BSD sed (macOS)
    sed -i '' -E "s|^([[:space:]]*image:[[:space:]]*).*$|\\1${IMAGE}|" "${MANIFEST}"
  fi
fi

echo "[done] Updated ${MANIFEST} with: ${IMAGE}"
echo "${IMAGE}" > .last-ttl-image
