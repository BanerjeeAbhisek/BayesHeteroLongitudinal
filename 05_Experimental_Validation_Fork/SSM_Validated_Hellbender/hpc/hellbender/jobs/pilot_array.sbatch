#!/bin/bash
#SBATCH --job-name=ssmv2_pilot
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --export=ALL
set -euo pipefail
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/hpc/pilot_task.R --task_id="${SLURM_ARRAY_TASK_ID}"
