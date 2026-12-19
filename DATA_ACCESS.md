# Controlled data access

The participant-level Maternal Lifestyle Study data used by the real-data
analysis are not distributed in this repository. Access is subject to the
applicable study agreement, institutional requirements, and authorization from
the data custodian.

After obtaining authorized copies, place the files locally at:

```text
01_Authoritative_LongRun/SSM_LongRun_Hellbender/data/raw/anish.ced.cohort.0.csv
01_Authoritative_LongRun/SSM_LongRun_Hellbender/data/derived/analysis_data.rds
```

The raw CSV is processed by `scripts/01_prepare_data.R`. Do not commit either
file. The repository `.gitignore` blocks these locations and common R binary
data formats as an additional safeguard.

Aggregate coefficient, diagnostic, convergence, preprocessing, and simulation
summaries needed to audit the manuscript are available under `02_Outputs/`.

