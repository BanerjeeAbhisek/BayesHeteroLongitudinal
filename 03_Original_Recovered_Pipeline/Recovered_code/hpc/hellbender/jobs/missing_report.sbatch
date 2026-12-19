#!/bin/bash
#SBATCH --job-name=ssm_missing
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:20:00
#SBATCH --mem=4G
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
for stage in accuracy sensitivity real; do
  Rscript scripts/hpc/missing_tasks.R \
    --stage="${stage}" --profile=full \
    --output="results/manuscript/full/missing_${stage}_task_ids.txt"
done
