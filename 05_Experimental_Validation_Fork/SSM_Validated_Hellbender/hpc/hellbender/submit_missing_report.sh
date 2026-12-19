#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
job_id="$(hb_submit --time="00:20:00" --mem="2G" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/missing_report.sbatch")"
hb_show_job "missing report" "${job_id}"
echo "Outputs: results/validation_v2/missing_*_task_ids.txt"
