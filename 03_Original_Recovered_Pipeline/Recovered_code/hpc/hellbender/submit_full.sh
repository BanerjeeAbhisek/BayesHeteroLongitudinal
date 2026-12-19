#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

if [[ "${HB_ALLOW_FULL_SUBMIT}" != "YES" ]]; then
  echo "Full submission is locked because HB_ALLOW_FULL_SUBMIT is not YES." >&2
  echo "Run submit_benchmark.sh, review the estimate, then edit config.env." >&2
  exit 3
fi

if [[ ! -s "${HB_PROJECT_ROOT}/data/derived/analysis_data.rds" ]]; then
  echo "Controlled data is missing: ${HB_PROJECT_ROOT}/data/derived/analysis_data.rds" >&2
  exit 4
fi

preflight_id="$(hb_submit \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/preflight.sbatch")"

accuracy_1_id="$(hb_submit \
  --dependency="afterok:${preflight_id}" \
  --array="1-800%${HB_MAX_CONCURRENT}" \
  --time="${HB_ACCURACY_TIME}" --mem="${HB_ACCURACY_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" \
  --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/accuracy_array.sbatch")"

accuracy_2_id="$(hb_submit \
  --dependency="afterok:${preflight_id}" \
  --array="1-800%${HB_MAX_CONCURRENT}" \
  --time="${HB_ACCURACY_TIME}" --mem="${HB_ACCURACY_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" \
  --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/accuracy_array.sbatch" 800)"

sensitivity_id="$(hb_submit \
  --dependency="afterok:${preflight_id}" \
  --array="1-60%${HB_MAX_CONCURRENT}" \
  --time="${HB_SENSITIVITY_TIME}" --mem="${HB_SENSITIVITY_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" \
  --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/sensitivity_array.sbatch")"

real_id="$(hb_submit \
  --dependency="afterok:${preflight_id}" \
  --array="1-16%${HB_MAX_CONCURRENT}" \
  --time="${HB_REAL_TIME}" --mem="${HB_REAL_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" \
  --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/real_chain_array.sbatch")"

assemble_id="$(hb_submit \
  --dependency="afterok:${accuracy_1_id}:${accuracy_2_id}:${sensitivity_id}:${real_id}" \
  --time="${HB_ASSEMBLE_TIME}" --mem="${HB_ASSEMBLE_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/assemble.sbatch")"

hb_show_job "preflight" "${preflight_id}"
hb_show_job "accuracy 1-800" "${accuracy_1_id}"
hb_show_job "accuracy 801+" "${accuracy_2_id}"
hb_show_job "sensitivity" "${sensitivity_id}"
hb_show_job "real chains" "${real_id}"
hb_show_job "assembly" "${assemble_id}"
echo "Assembly starts only if every array cell succeeds. Follow with: squeue --me"
