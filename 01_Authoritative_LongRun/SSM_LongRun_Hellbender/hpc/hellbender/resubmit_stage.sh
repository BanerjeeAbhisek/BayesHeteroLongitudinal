#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

stage="${1:-}"
task_ids="${2:-}"
task_offset="${3:-0}"
if [[ ! "${task_ids}" =~ ^[0-9,-]+$ ]]; then
  echo "Usage: $0 {accuracy|sensitivity|real} '1,4-7,20' [accuracy_offset]" >&2
  exit 2
fi
if [[ ! "${task_offset}" =~ ^[0-9]+$ ]]; then
  echo "accuracy_offset must be a non-negative integer" >&2
  exit 2
fi

case "${stage}" in
  accuracy)
    job="${HERE}/jobs/accuracy_array.sbatch"
    time_limit="${HB_ACCURACY_TIME}"
    memory="${HB_ACCURACY_MEMORY}"
    job_args=("${job}" "${task_offset}")
    ;;
  sensitivity)
    if [[ "${task_offset}" != "0" ]]; then
      echo "An offset is supported only for the accuracy stage." >&2
      exit 2
    fi
    job="${HERE}/jobs/sensitivity_array.sbatch"
    time_limit="${HB_SENSITIVITY_TIME}"
    memory="${HB_SENSITIVITY_MEMORY}"
    job_args=("${job}")
    ;;
  real)
    if [[ "${task_offset}" != "0" ]]; then
      echo "An offset is supported only for the accuracy stage." >&2
      exit 2
    fi
    job="${HERE}/jobs/real_chain_array.sbatch"
    time_limit="${HB_REAL_TIME}"
    memory="${HB_REAL_MEMORY}"
    job_args=("${job}")
    ;;
  *)
    echo "Stage must be accuracy, sensitivity, or real." >&2
    exit 2
    ;;
esac

job_id="$(hb_submit \
  --array="${task_ids}%${HB_MAX_CONCURRENT}" \
  --time="${time_limit}" --mem="${memory}" \
  --output="${HERE}/logs/%x-%A_%a.out" \
  --error="${HERE}/logs/%x-%A_%a.err" \
  "${job_args[@]}")"
hb_show_job "${stage} retry" "${job_id}"
