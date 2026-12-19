#!/bin/bash
set -euo pipefail
if [[ "$#" -ne 1 ]]; then
  echo "Usage: $0 pilot|validation|final" >&2
  exit 2
fi
stage="$1"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
case "${stage}" in
  pilot) job="${HERE}/jobs/pilot_gate.sbatch" ;;
  validation) job="${HERE}/jobs/validation_gate.sbatch" ;;
  final) job="${HERE}/jobs/final_report.sbatch" ;;
  *) echo "Unknown report stage: ${stage}" >&2; exit 2 ;;
esac
job_id="$(hb_submit --time="${HB_REPORT_TIME}" --mem="${HB_REPORT_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" "${job}")"
hb_show_job "${stage} report" "${job_id}"
