#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/submit_helpers.sh"

squeue --me --format="%.18i %.16j %.9T %.10M %.10l %.6D %R"
echo
echo "Logs: ${HERE}/logs"
echo "Results: ${HB_PROJECT_ROOT}/results/manuscript/full"
echo "Expected workload: 160 long-chain simulations + 16 real-data chains"
