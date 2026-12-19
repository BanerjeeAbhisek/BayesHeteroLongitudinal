#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
preflight="$(hb_submit --time="00:20:00" --mem="2G" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/preflight.sbatch")"
smoke="$(hb_submit --dependency="afterok:${preflight}" --time="01:00:00" --mem="6G" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/smoke.sbatch")"
hb_show_job "preflight" "${preflight}"
hb_show_job "smoke" "${smoke}"
