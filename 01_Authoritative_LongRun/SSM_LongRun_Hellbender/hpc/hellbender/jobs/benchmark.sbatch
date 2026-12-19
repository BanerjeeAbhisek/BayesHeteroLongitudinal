#!/bin/bash
#SBATCH --job-name=ssml_benchmark
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --export=ALL

set -euo pipefail
: "${SLURM_SUBMIT_DIR:?This job must be submitted from the project root}"
source "${SLURM_SUBMIT_DIR}/hpc/hellbender/env.sh"
cd "${HB_PROJECT_ROOT}"
Rscript scripts/hpc/benchmark_sampler_hotfix.R
Rscript scripts/hpc/benchmark_real.R \
  --iterations="${HB_BENCHMARK_ITERATIONS}" \
  --models=m0,m1,m2,m3 \
  --output=results/manuscript/full/benchmark_longrun_real_chains.csv
