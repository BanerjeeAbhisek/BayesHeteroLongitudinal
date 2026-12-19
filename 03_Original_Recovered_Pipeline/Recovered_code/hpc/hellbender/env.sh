#!/bin/bash
set -euo pipefail

HB_ENV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HB_PROJECT_ROOT="$(cd "${HB_ENV_DIR}/../.." && pwd)"
export HB_PROJECT_ROOT

if [[ -f "${HB_ENV_DIR}/config.env" ]]; then
  # shellcheck source=/dev/null
  source "${HB_ENV_DIR}/config.env"
fi

if command -v module >/dev/null 2>&1; then
  module purge
  if [[ -n "${HB_R_MODULE:-}" ]]; then
    module load "${HB_R_MODULE}"
  fi
fi

if ! command -v Rscript >/dev/null 2>&1; then
  echo "Rscript is not available in this job environment." >&2
  echo "Start an interactive allocation, run 'module spider R', and set HB_R_MODULE in config.env." >&2
  exit 2
fi

export R_LIBS_USER="${HB_R_LIBRARY:-${HOME}/data/R/ssm-library}"
mkdir -p "${R_LIBS_USER}"

# The recovered samplers are single-process. Prevent numerical libraries from
# silently oversubscribing the one CPU requested for each Slurm array cell.
export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
export OPENBLAS_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
export MKL_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
export VECLIB_MAXIMUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"

if [[ -n "${SLURM_TMPDIR:-}" ]]; then
  export TMPDIR="${SLURM_TMPDIR}"
  export RCPP_CACHE_DIR="${SLURM_TMPDIR}/rcpp-cache"
  mkdir -p "${RCPP_CACHE_DIR}"
fi

echo "[ssm] job=${SLURM_JOB_ID:-local} task=${SLURM_ARRAY_TASK_ID:-none} host=$(hostname) start=$(date -Is)"
echo "[ssm] project=${HB_PROJECT_ROOT}"
echo "[ssm] Rscript=$(command -v Rscript)"
