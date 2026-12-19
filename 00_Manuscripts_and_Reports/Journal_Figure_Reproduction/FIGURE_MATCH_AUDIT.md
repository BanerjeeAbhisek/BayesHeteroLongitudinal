# Journal Figure Match Audit

Audit date: 2026-12-14

Reference documents:

- `../Audited_Journal_PDFs/Main_Article.pdf`
- `../Audited_Journal_PDFs/Supporting_Information.pdf`

## Result

| Journal asset | Reproduction source | Data/content match | Pixel/byte match | Conclusion |
|---|---|---:|---:|---|
| `Dey_Figure1.pdf` | Controlled raw CSV | Exact | Not certifiable | The cohort, histogram data, vertical lines, labels, and reported summaries match. The layout is a close reconstruction because the original graphics source and device metadata were not recovered. |
| `Dey_Figure2.pdf` | `longrun_accuracy_summary.csv` | Exact | Not certifiable | All 32 plotted values (16 coverage and 16 AAD), the model symbols, scenarios, and 0.95 reference line match. The layout is a close reconstruction. |
| `sensitivity_covariance.pdf` | Archived Figure 07 | Exact | Exact | Byte-for-byte identical to the authoritative archived PDF used for the upper portion of Figure S1. |
| `sensitivity_coefficients.pdf` | Archived Figure 08 | Exact | Exact | Byte-for-byte identical to the authoritative archived PDF used for the lower portion of Figure S1. |
| `clinical_traces.pdf` | Archived Figure 15 | Exact | Exact | Byte-for-byte identical to the authoritative archived PDF used for Figure S2. |

## Hard checks performed

- Main Figure 1:
  - 537 children;
  - 2,685 observations;
  - 633 observations equal to 50;
  - mean score 57.3;
  - median within-child standard deviation 4.4.
- Main Figure 2:
  - four fitted models, M0--M3;
  - four generating scenarios, D0--D3;
  - 10 completed long-run replicates per model/scenario cell;
  - covariance target `nu`;
  - coverage and mean absolute deviation (AAD) taken directly from the archived long-run summary.
- Supporting Figures S1 and S2:
  - binary file comparisons against the authoritative archived component PDFs passed.

## Visual inspection

All five generated PDFs were rasterized with Ghostscript and inspected. The
panels, axis labels, reference lines, symbols, colors, and relative arrangements
agree with the corresponding figures embedded in the audited journal PDFs.

The word *exact* should therefore be used in two different senses:

1. The supplemental component files are exact binary matches.
2. The main figures are exact in data and reported numerical content, but are
   reconstructed renderings rather than recoveries of the missing original PDF
   files. Small font, spacing, and histogram-bin-edge rendering differences may
   remain.

