# Data note

`raw/anish.ced.cohort.0.csv` is the dataset recovered from the abandoned
project. It contains longitudinal participant records and may be governed by
research-use or privacy restrictions. Confirm authorization before committing,
sharing, or publishing it.

`scripts/01_prepare_data.R` performs deterministic subject-level filtering and
writes `derived/analysis_data.rds` plus `derived/preprocessing_summary.csv`.
The recovered default analysis uses `ATTT` as the outcome and `BSTOTR` and
`H3EDGRD` as fixed-effect predictors.
