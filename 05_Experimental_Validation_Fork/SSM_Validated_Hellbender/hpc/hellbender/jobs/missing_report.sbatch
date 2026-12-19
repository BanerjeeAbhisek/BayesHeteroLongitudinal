#!/bin/bash
#SBATCH --job-name=ssmv2_missing
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --export=ALL
set -euo pipefail
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/hpc/missing_tasks.R
