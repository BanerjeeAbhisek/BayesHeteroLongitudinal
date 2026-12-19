#!/bin/bash
#SBATCH --job-name=ssml_setup
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --time=02:00:00
#SBATCH --mem=8G
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
# shellcheck source=/dev/null
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/00_install_dependencies.R
Rscript -e 'cat("R library paths:\n"); print(.libPaths()); sessionInfo()'
