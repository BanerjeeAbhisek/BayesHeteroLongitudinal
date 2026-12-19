#!/bin/bash
#SBATCH --job-name=ssml_accuracy
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
HB_TASK_OFFSET="${1:-${HB_TASK_OFFSET:-0}}"
HB_TASK_ID=$((SLURM_ARRAY_TASK_ID + HB_TASK_OFFSET))
echo "[ssm] scheduler_task=${SLURM_ARRAY_TASK_ID} offset=${HB_TASK_OFFSET} manifest_task=${HB_TASK_ID}"
Rscript scripts/hpc/accuracy_task.R \
  --profile=full --overwrite=false --task_id="${HB_TASK_ID}"
