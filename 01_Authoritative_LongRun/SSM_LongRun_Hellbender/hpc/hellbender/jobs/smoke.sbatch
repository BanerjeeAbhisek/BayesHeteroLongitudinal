#!/bin/bash
#SBATCH --job-name=ssml_smoke
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=02:00:00
#SBATCH --mem=12G
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/08_run_manuscript_pipeline.R --profile=smoke --overwrite=true
Rscript scripts/09_verify_manuscript_outputs.R --profile=smoke
