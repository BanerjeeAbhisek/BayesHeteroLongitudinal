#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
if [[ "${HB_ALLOW_VALIDATION}" != "YES" ]]; then
  echo "Validation submission is locked. Set HB_ALLOW_VALIDATION=\"YES\" after smoke succeeds." >&2
  exit 2
fi
Rscript scripts/hpc/build_manifests.R
pilot_count="$(($(wc -l < "${HERE}/manifests/pilot_tasks.csv") - 1))"
sbc_count="$(($(wc -l < "${HERE}/manifests/sbc_tasks.csv") - 1))"
preflight="$(hb_submit --time="00:20:00" --mem="2G" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/preflight.sbatch")"
prior_predictive="$(hb_submit --dependency="afterok:${preflight}" \
  --time="01:00:00" --mem="4G" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/prior_predictive.sbatch")"
pilot="$(hb_submit --dependency="afterok:${prior_predictive}" \
  --array="1-${pilot_count}%${HB_MAX_CONCURRENT}" \
  --time="${HB_PILOT_TIME}" --mem="${HB_PILOT_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/pilot_array.sbatch")"
pilot_gate="$(hb_submit --dependency="afterok:${pilot}" \
  --time="${HB_REPORT_TIME}" --mem="${HB_REPORT_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/pilot_gate.sbatch")"
sbc="$(hb_submit --dependency="afterok:${pilot_gate}" \
  --array="1-${sbc_count}%${HB_MAX_CONCURRENT}" \
  --time="${HB_SBC_TIME}" --mem="${HB_SBC_MEMORY}" \
  --output="${HERE}/logs/%x-%A_%a.out" --error="${HERE}/logs/%x-%A_%a.err" \
  "${HERE}/jobs/sbc_array.sbatch")"
validation_gate="$(hb_submit --dependency="afterok:${sbc}" \
  --time="${HB_REPORT_TIME}" --mem="${HB_REPORT_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/validation_gate.sbatch")"
hb_show_job "preflight" "${preflight}"
hb_show_job "prior predictive" "${prior_predictive}"
hb_show_job "pilot array" "${pilot}"
hb_show_job "pilot gate" "${pilot_gate}"
hb_show_job "SBC array" "${sbc}"
hb_show_job "validation gate" "${validation_gate}"
echo "A failed pilot gate prevents SBC; a failed validation gate prevents real-data submission."
