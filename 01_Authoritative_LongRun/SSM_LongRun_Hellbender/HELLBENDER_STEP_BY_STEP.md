# Hellbender step-by-step instructions

Only type the commands shown inside code blocks. Do not paste the shell prompt
or terminal banner.

## 1. Upload

In Hellbender OnDemand, open **Files > Home Directory**, enter the `data`
directory, and create:

```text
ssm_longrun_10000_2000
```

Upload these four files into that directory:

```text
Hellbender_SSM_longrun_code_2026-08-24_v1.tar.gz
Hellbender_SSM_longrun_controlled_data_2026-08-24_v1.tar.gz
SHA256SUMS.txt
UPLOAD_README.md
```

## 2. Verify and extract

Open **Clusters > Hellbender Shell Access** and run:

```bash
cd ~/data/ssm_longrun_10000_2000
sha256sum -c SHA256SUMS.txt
tar -xzf Hellbender_SSM_longrun_code_2026-08-24_v1.tar.gz
tar -xzf Hellbender_SSM_longrun_controlled_data_2026-08-24_v1.tar.gz
cd SSM_LongRun_Hellbender
test -s data/derived/analysis_data.rds && echo "CONTROLLED DATA PRESENT"
```

Both checksums must say `OK`, and the final command must print
`CONTROLLED DATA PRESENT`.

## 3. Confirm the design before submitting anything

```bash
grep -A22 'full = list' config/manuscript.R
wc -l hpc/hellbender/manifests/accuracy_tasks.csv
wc -l hpc/hellbender/manifests/real_chain_tasks.csv
grep -E '^HB_(R_MODULE|PARTITION|ACCOUNT|MAX_CONCURRENT|ALLOW_LONGRUN_SUBMIT)' hpc/hellbender/config.env
```

The manifest line counts include headers, so the expected values are 161 and
17. `HB_ALLOW_LONGRUN_SUBMIT` must initially be `NO`.

## 4. Set up R packages

```bash
module purge
module load r/4.4.0
Rscript --version
bash hpc/hellbender/submit_setup.sh
```

Record the setup job ID printed by the script. After disconnecting or later:

```bash
squeue --me
sacct -S today -u "$USER" --format=JobID,JobName%22,State,ExitCode,Elapsed,MaxRSS
```

The setup job must finish `COMPLETED` with exit code `0:0`.

## 5. Smoke test

```bash
cd ~/data/ssm_longrun_10000_2000/SSM_LongRun_Hellbender
bash hpc/hellbender/submit_smoke.sh
```

After it leaves `squeue`, use the two job IDs printed by the command:

```bash
sacct -j PREFLIGHT_ID,SMOKE_ID --format=JobID,JobName,State,ExitCode,Elapsed,MaxRSS
```

Both must be `COMPLETED 0:0`. Inspect errors if either fails:

```bash
cat hpc/hellbender/logs/ssml_preflight-PREFLIGHT_ID.err
cat hpc/hellbender/logs/ssml_smoke-SMOKE_ID.err
```

Warnings caused only by extremely short smoke chains are not evidence that the
long run failed; the Slurm exit code is the smoke workflow check.

## 6. Benchmark

```bash
bash hpc/hellbender/submit_benchmark.sh
```

After the benchmark completes:

```bash
column -s, -t < results/manuscript/full/benchmark_sampler_hotfix.csv
column -s, -t < results/manuscript/full/benchmark_longrun_real_chains.csv
```

Review the projected 10,000-iteration time. The configured limits are generous
relative to the previous hotfix benchmark, but do not unlock the run if a
projected chain exceeds its requested wall time.

## 7. Unlock and submit once

```bash
sed -i 's/^HB_ALLOW_LONGRUN_SUBMIT=.*/HB_ALLOW_LONGRUN_SUBMIT="YES"/' hpc/hellbender/config.env
grep '^HB_ALLOW_LONGRUN_SUBMIT' hpc/hellbender/config.env
bash hpc/hellbender/submit_longrun.sh
```

Save the four job IDs printed for preflight, simulations, real chains, and
assembly. Do not run `submit_longrun.sh` a second time while those jobs exist.

## 8. Monitor safely after reconnecting

Logging out does not stop Slurm jobs. Reconnect and run:

```bash
cd ~/data/ssm_longrun_10000_2000/SSM_LongRun_Hellbender
bash hpc/hellbender/status.sh
```

For a compact state count, substitute the four IDs printed at submission:

```bash
sacct -X -n -j PREFLIGHT_ID,SIMULATION_ID,REAL_ID,ASSEMBLY_ID --format=State | sort | uniq -c
```

List failures only:

```bash
sacct -X -j PREFLIGHT_ID,SIMULATION_ID,REAL_ID,ASSEMBLY_ID \
  --state=FAILED,TIMEOUT,OUT_OF_MEMORY,NODE_FAIL,CANCELLED \
  --format=JobID,JobName,State,ExitCode,Elapsed,MaxRSS
```

## 9. Missing-task audit and recovery

If the automatic assembly is blocked, submit the audit:

```bash
bash hpc/hellbender/submit_missing_report.sh
```

After that job completes:

```bash
echo "SIMULATIONS:"; cat results/manuscript/full/missing_accuracy_task_ids.txt
echo "REAL:"; cat results/manuscript/full/missing_real_task_ids.txt
```

Empty files mean nothing is missing. If IDs are listed, do not resubmit the
entire project; use `resubmit_stage.sh` with only those IDs. Examples:

```bash
bash hpc/hellbender/resubmit_stage.sh accuracy '3,18,41'
bash hpc/hellbender/resubmit_stage.sh real '14'
```

When all missing files are empty, run assembly manually only if the automatic
assembly job was cancelled or dependency-blocked:

```bash
bash hpc/hellbender/submit_assemble.sh
```

## 10. Confirm final completion

```bash
cat results/manuscript/full/LONGRUN_COMPLETE.txt
cat results/manuscript/full/LONGRUN_RUN_METADATA.txt
column -s, -t < results/manuscript/full/tables/longrun_accuracy_cell_counts.csv
column -s, -t < results/manuscript/full/tables/longrun_real_convergence_summary.csv
```

`LONGRUN_COMPLETE.txt` must contain `status=COMPLETE`, and every accuracy cell
must report 10 completed replicates. A completed run can still have poor
convergence; inspect the R-hat table and every real-data diagnostic PDF before
scientific interpretation.

## 11. Package results for download

The following excludes the large controlled posterior chain objects:

```bash
tar --exclude='chains.rds' --exclude='chain_*.rds' \
  -czf SSM_longrun_results_2026-08-24.tar.gz \
  -C results/manuscript/full \
  tables real_data LONGRUN_COMPLETE.txt LONGRUN_RUN_METADATA.txt LONGRUN_OUTPUT_MANIFEST.csv
sha256sum SSM_longrun_results_2026-08-24.tar.gz > SSM_longrun_results_2026-08-24.sha256
sha256sum -c SSM_longrun_results_2026-08-24.sha256
```
