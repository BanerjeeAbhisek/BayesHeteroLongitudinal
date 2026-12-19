#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

job_id="$(hb_submit \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/missing_report.sbatch")"
hb_show_job "missing report" "${job_id}"
echo "The job writes results/manuscript/full/missing_*_task_ids.txt."
