#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

job_id="$(hb_submit \
  --time="04:00:00" \
  --mem="16G" \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/benchmark.sbatch")"
hb_show_job "benchmark" "${job_id}"
echo "After completion, inspect results/manuscript/full/benchmark_real_chains.csv."
