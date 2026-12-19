#!/bin/bash
# Shared, submission-only helpers. This file does not load R or run analysis on
# the login node.
set -euo pipefail

HB_SUBMIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HB_PROJECT_ROOT="$(cd "${HB_SUBMIT_DIR}/../.." && pwd)"
source "${HB_SUBMIT_DIR}/config.env"

if ! command -v sbatch >/dev/null 2>&1; then
  echo "sbatch is unavailable. Run this script from a Hellbender terminal." >&2
  exit 2
fi

mkdir -p "${HB_SUBMIT_DIR}/logs"
cd "${HB_PROJECT_ROOT}"

HB_COMMON_ARGS=("--partition=${HB_PARTITION}")
if [[ -n "${HB_ACCOUNT}" ]]; then
  HB_COMMON_ARGS+=("--account=${HB_ACCOUNT}")
fi
if [[ -n "${HB_QOS}" ]]; then
  HB_COMMON_ARGS+=("--qos=${HB_QOS}")
fi
if [[ -n "${HB_MAIL_USER}" ]]; then
  HB_COMMON_ARGS+=("--mail-user=${HB_MAIL_USER}" "--mail-type=FAIL,END")
fi

hb_submit() {
  sbatch --parsable "${HB_COMMON_ARGS[@]}" "$@"
}

hb_show_job() {
  local label="$1"
  local job_id="$2"
  printf '%-14s %s\n' "${label}:" "${job_id}"
}
