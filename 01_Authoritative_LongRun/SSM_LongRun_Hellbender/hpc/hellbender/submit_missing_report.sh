#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

job_id="$(hb_submit \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/longrun_missing_report.sbatch")"
hb_show_job "missing report" "${job_id}"
echo "The job writes missing_accuracy_task_ids.txt and missing_real_task_ids.txt."
