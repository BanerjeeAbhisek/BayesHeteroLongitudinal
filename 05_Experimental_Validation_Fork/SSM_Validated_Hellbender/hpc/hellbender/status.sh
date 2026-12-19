#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../.." && pwd)"
squeue --me -o "%.18i %.24j %.9T %.10M %.10l %R"
echo "Logs: ${HERE}/logs"
echo "Results: ${ROOT}/results/validation_v2"
if [[ -d "${ROOT}/results/validation_v2/gates" ]]; then
  find "${ROOT}/results/validation_v2/gates" -maxdepth 1 -type f -print
fi
