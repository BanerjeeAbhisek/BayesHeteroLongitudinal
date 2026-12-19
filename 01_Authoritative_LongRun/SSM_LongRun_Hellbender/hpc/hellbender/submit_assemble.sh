#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

job_id="$(hb_submit \
  --time="${HB_ASSEMBLE_TIME}" --mem="${HB_ASSEMBLE_MEMORY}" \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/longrun_assemble.sbatch")"
hb_show_job "assembly" "${job_id}"
echo "This job stops without producing final output if any cell is incomplete."
