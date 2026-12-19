#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
job_id="$(hb_submit --time="${HB_SETUP_TIME}" --mem="${HB_SETUP_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/setup.sbatch")"
hb_show_job "setup" "${job_id}"
echo "After completion, run submit_smoke.sh."
