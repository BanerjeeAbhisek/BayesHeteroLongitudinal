# SSM Comprehensive Long-Run Report

This folder is the comprehensive reconstruction of the abandoned heterogeneous longitudinal Bayesian project. It combines the original manuscript, the first recovered publication outputs, and the completed 10,000-iteration long-run simulation and real-data results.

## Start here

- Compiled report: `output/pdf/SSM_Comprehensive_LongRun_Report.pdf`
- Editable LaTeX: `report.tex`
- Long-run table/figure builder: `build_longrun_assets.py`
- Initial-recovery table builder: `build_report_tables.py`

## Scientific status

All 160 long-run simulation fits and all 16 real-data chains completed. The simulation design uses four models, four scenarios, ten replicates per cell, 100 subjects, ten visits, 10,000 iterations, 2,000 burn-in, and 8,000 retained draws. Every real-data model fails the available multi-chain convergence check, so real-data summaries are explicitly labeled provisional.

The report includes all nine recovered manuscript figures, new long-run simulation and real-data graphics, full summary tables, a model/code reconciliation, and a list of original real-data outputs that still require posterior-predictive reruns.

## Contents

- `figures/`: recovered manuscript figures and new long-run figures
- `tables/`: generated LaTeX tables and the original short-chain manuscript tables
- `diagnostics/`: complete long-run real-data diagnostic PDFs for M0--M3
- `source_data/`: copied aggregate results and audit inputs
- `output/pdf/`: compiled report

Controlled individual-level data must not be redistributed.

## Rebuild

Regenerate the long-run assets using a Python environment with pandas, NumPy, Matplotlib, Pillow, and pypdfium2:

```bash
python3 build_longrun_assets.py
```

Then compile:

```bash
latexmk -pdf -interaction=nonstopmode -halt-on-error \
  -jobname=SSM_Comprehensive_LongRun_Report \
  -output-directory=output/pdf report.tex
```

Updated and visually verified on 25 August 2026.
