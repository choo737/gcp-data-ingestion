#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ] || [ -z "${1:-}" ]; then
  echo "::error::Usage: check-secret-version.sh <projects/<p>/secrets/<s>/versions/<v>>" >&2
  exit 1
fi

SECRET_VERSION="$1"
if [[ ! "${SECRET_VERSION}" =~ ^projects/([A-Za-z0-9-]+)/secrets/([A-Za-z0-9_-]+)/versions/([A-Za-z0-9_-]+)$ ]]; then
  echo "::error::Invalid Secret Manager version path: ${SECRET_VERSION}" >&2
  exit 1
fi

PROJECT_ID="${BASH_REMATCH[1]}"
SECRET_ID="${BASH_REMATCH[2]}"
VERSION_ID="${BASH_REMATCH[3]}"

set +e
STATE="$(gcloud secrets versions describe "${VERSION_ID}" \
  --secret="${SECRET_ID}" \
  --project="${PROJECT_ID}" \
  --format='value(state)' < /dev/null 2>/dev/null)"
RC=$?
set -e

if [ "${RC}" -ne 0 ] || [ "${STATE}" != "ENABLED" ]; then
  echo "::error::Secret version '${SECRET_VERSION}' is missing or not ENABLED (state=${STATE:-MISSING})." >&2
  echo "Add an enabled secret version before running Terraform:" >&2
  echo "  printf '%s' \"\${DB_PASSWORD}\" | gcloud secrets versions add ${SECRET_ID} --project=${PROJECT_ID} --data-file=-" >&2
  exit 1
fi

echo "Verified secret version ${SECRET_VERSION} is ENABLED."
