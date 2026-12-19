#!/bin/bash
set -euo pipefail
if [[ "$#" -ne 2 ]]; then
  echo "Usage: $0 pilot|sbc|real ARRAY_SPEC" >&2
  echo "Example: $0 pilot '3,8,41-44'" >&2
  exit 2
fi
stage="$1"
array_spec="$2"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/submit_helpers.sh"
case "${stage}" in
  pilot)
    job="${HERE}/jobs/pilot_array.sbatch"
    time_request="${HB_PILOT_TIME}"
    memory_request="${HB_PILOT_MEMORY}"
    concurrency="${HB_MAX_CONCURRENT}"
    ;;
  sbc)
    job="${HERE}/jobs/sbc_array.sbatch"
    time_request="${HB_SBC_TIME}"
    memory_request="${HB_SBC_MEMORY}"
    concurrency="${HB_MAX_CONCURRENT}"
    ;;
  real)
    job="${HERE}/jobs/real_array.sbatch"
    time_request="${HB_REAL_TIME}"
    memory_request="${HB_REAL_MEMORY}"
    concurrency="2"
    ;;
  *)
    echo "Unknown stage: ${stage}" >&2
    exit 2
    ;;
esac
job_id="$(hb_submit --array="${array_spec}%${concurrency}" \
  --time="${time_request}" --mem="${memory_request}" \
  --output="${HERE}/logs/%x-%A_%a.out" --error="${HERE}/logs/%x-%A_%a.err" \
  "${job}")"
hb_show_job "${stage} retry" "${job_id}"
