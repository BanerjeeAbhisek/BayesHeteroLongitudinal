#!/bin/bash
#SBATCH --job-name=ssmv2_setup
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --export=ALL
set -euo pipefail
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/00_install_dependencies.R
