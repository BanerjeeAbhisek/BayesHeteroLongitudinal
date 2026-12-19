#!/bin/bash
#SBATCH --job-name=ssml_assemble
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/hpc/assemble_longrun.R
Rscript scripts/hpc/verify_longrun_outputs.R

