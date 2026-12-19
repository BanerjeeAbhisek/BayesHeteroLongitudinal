# Data note

`raw/anish.ced.cohort.0.csv` is not included in the public repository. It
contains longitudinal participant records and may be used only with the
applicable authorization. Never commit, publish, or otherwise redistribute it.

With an authorized local copy in place, `scripts/01_prepare_data.R` performs
deterministic subject-level filtering and writes `derived/analysis_data.rds`
plus `derived/preprocessing_summary.csv`. The RDS is also excluded from Git.
The recovered default analysis uses `ATTT` as the outcome and `BSTOTR` and
`H3EDGRD` as fixed-effect predictors.
