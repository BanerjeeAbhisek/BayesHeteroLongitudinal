#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
if [[ "${HB_ALLOW_REAL}" != "YES" ]]; then
  echo "Real-data submission is locked. Set HB_ALLOW_REAL=\"YES\" after validation passes." >&2
  exit 2
fi
gate="${HB_PROJECT_ROOT}/results/validation_v2/gates/VALIDATION_PASS"
if [[ ! -s "${gate}" ]]; then
  echo "VALIDATION_PASS is absent; real-data submission refused." >&2
  exit 3
fi
Rscript scripts/hpc/build_manifests.R
real_count="$(($(wc -l < "${HERE}/manifests/real_tasks.csv") - 1))"
preflight="$(hb_submit --time="00:20:00" --mem="2G" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/preflight.sbatch")"
real="$(hb_submit --dependency="afterok:${preflight}" --array="1-${real_count}%2" \
  --time="${HB_REAL_TIME}" --mem="${HB_REAL_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/real_array.sbatch")"
final="$(hb_submit --dependency="afterok:${real}" \
  --time="${HB_REPORT_TIME}" --mem="${HB_REPORT_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/final_report.sbatch")"
hb_show_job "preflight" "${preflight}"
hb_show_job "real array" "${real}"
hb_show_job "final report" "${final}"
