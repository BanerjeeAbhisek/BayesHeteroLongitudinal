#!/bin/bash
set -euo pipefail

HB_ENV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HB_PROJECT_ROOT="$(cd "${HB_ENV_DIR}/../.." && pwd)"
export HB_PROJECT_ROOT
source "${HB_ENV_DIR}/config.env"

if command -v module >/dev/null 2>&1; then
  module purge
  module load "${HB_R_MODULE}"
fi
if ! command -v Rscript >/dev/null 2>&1; then
  echo "Rscript is unavailable; check HB_R_MODULE." >&2
  exit 2
fi

export R_LIBS_USER="${HB_R_LIBRARY}"
export HB_CMDSTAN_PARENT
mkdir -p "${R_LIBS_USER}" "${HB_CMDSTAN_PARENT}"
if [[ -s "${HB_ENV_DIR}/cmdstan_path.txt" ]]; then
  export CMDSTAN
  CMDSTAN="$(head -n 1 "${HB_ENV_DIR}/cmdstan_path.txt")"
fi

# One numerical-library thread per Stan chain process.
export OMP_NUM_THREADS=1
export OPENBLAS_NUM_THREADS=1
export MKL_NUM_THREADS=1
export VECLIB_MAXIMUM_THREADS=1
if [[ -n "${SLURM_TMPDIR:-}" ]]; then
  export TMPDIR="${SLURM_TMPDIR}"
fi

echo "[ssmv2] job=${SLURM_JOB_ID:-local} task=${SLURM_ARRAY_TASK_ID:-none} host=$(hostname) start=$(date -Is)"
echo "[ssmv2] project=${HB_PROJECT_ROOT}"
echo "[ssmv2] Rscript=$(command -v Rscript)"
echo "[ssmv2] CMDSTAN=${CMDSTAN:-not-yet-configured}"
