#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

preflight_id="$(hb_submit \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/preflight.sbatch")"
smoke_id="$(hb_submit \
  --dependency="afterok:${preflight_id}" \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/smoke.sbatch")"

hb_show_job "preflight" "${preflight_id}"
hb_show_job "smoke" "${smoke_id}"
echo "The smoke job starts only if preflight succeeds. Follow with: squeue --me"
