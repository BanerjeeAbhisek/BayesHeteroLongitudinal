#!/bin/bash
#SBATCH --job-name=ssml_real
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/hpc/real_chain_task.R --profile=full --overwrite=false
