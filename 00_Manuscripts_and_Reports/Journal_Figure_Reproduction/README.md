# Journal Figure Reproduction

This bundle recreates the five standalone figure files expected by the audited
main and supporting-information TeX documents:

- `Dey_Figure1.pdf` — main Figure 1, score and within-child variation histograms.
- `Dey_Figure2.pdf` — main Figure 2, covariance coverage and absolute error.
- `sensitivity_covariance.pdf` — covariance portion of supporting Figure S1.
- `sensitivity_coefficients.pdf` — coefficient portion of supporting Figure S1.
- `clinical_traces.pdf` — supporting Figure S2.

Run from Terminal with:

```bash
cd 00_Manuscripts_and_Reports/Journal_Figure_Reproduction
Rscript make_journal_figures.R
Rscript verify_journal_figures.R
```

The generated PDFs are written to `generated/`. The scripts resolve all inputs
inside `Bayesian_Longitudinal_Model`, so the bundle stays reproducible after the
archive is moved as a unit.

## Exactness statement

Main Figures 1 and 2 are regenerated from the archived controlled raw data and
long-run summary output. Their numerical content is exact and checked by hard
assertions in the script. Their layout closely follows the journal PDF, but the
original standalone plotting code/font/device metadata were not recovered, so
pixel identity cannot be guaranteed.

The three supporting-information components are copied from the authoritative
archived outputs and verified byte-for-byte. Their producing code remains in:

- `01_Authoritative_LongRun/SSM_LongRun_Hellbender/R/manuscript_figures.R`
- `00_Manuscripts_and_Reports/SSM_Comprehensive_LongRun_Report/build_longrun_assets.py`

