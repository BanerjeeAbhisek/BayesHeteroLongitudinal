#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

job_id="$(hb_submit \
  --time="02:00:00" --mem="16G" \
  --output="${HERE}/logs/%x-%j.out" \
  --error="${HERE}/logs/%x-%j.err" \
  "${HERE}/jobs/hotfix_benchmark.sbatch")"
hb_show_job "hotfix bench" "${job_id}"
echo "After completion, inspect results/manuscript/full/benchmark_sampler_hotfix.csv."
