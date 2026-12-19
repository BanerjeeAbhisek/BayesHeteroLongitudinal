from __future__ import annotations

from pathlib import Path

import pandas as pd


ROOT = Path(__file__).resolve().parent
PUB = ROOT / "source_data" / "publication"
REAL = ROOT / "source_data" / "real_data"
OUT = ROOT / "tables"


def esc(value: object) -> str:
    text = str(value)
    replacements = {
        "\\": r"\textbackslash{}",
        "&": r"\&",
        "%": r"\%",
        "$": r"\$",
        "#": r"\#",
        "_": r"\_",
        "{": r"\{",
        "}": r"\}",
        "~": r"\textasciitilde{}",
        "^": r"\textasciicircum{}",
    }
    for old, new in replacements.items():
        text = text.replace(old, new)
    return text


def number(value: float, digits: int = 3) -> str:
    value = float(value)
    if value == 0:
        return "0"
    if abs(value) >= 10000 or abs(value) < 0.001:
        return f"{value:.2e}"
    return f"{value:.{digits}f}"


def write_tabular(
    filename: str,
    headers: list[str],
    rows: list[list[object]],
    alignment: str,
) -> None:
    lines = [
        rf"\begin{{tabular}}{{{alignment}}}",
        r"\toprule",
        " & ".join(headers) + r" \\",
        r"\midrule",
    ]
    for row in rows:
        lines.append(" & ".join(str(cell) for cell in row) + r" \\")
    lines.extend([r"\bottomrule", r"\end{tabular}", ""])
    (OUT / filename).write_text("\n".join(lines), encoding="utf-8")


def build_preprocessing() -> None:
    frame = pd.read_csv(PUB / "real_data_preprocessing.csv")
    labels = {
        "raw_rows": "Raw longitudinal rows",
        "raw_subjects": "Raw subjects",
        "excluded_for_missingness": "Subjects excluded for any missing analysis field",
        "excluded_unbalanced": "Subjects excluded for an incomplete visit grid",
        "excluded_static": "Subjects excluded for zero within-profile SD",
        "analysis_subjects": "Subjects retained for analysis",
        "visits": "Visits per retained subject",
        "outcome": "Outcome",
        "covariates": "Fixed-effect covariates",
    }
    rows = [[esc(labels.get(row.item, row.item)), esc(row.value)] for row in frame.itertuples()]
    write_tabular("preprocessing.tex", ["Quantity", "Recovered value"], rows, r"p{0.68\linewidth}r")


def build_accuracy() -> None:
    frame = pd.read_csv(PUB / "simulation_accuracy_replicates.csv")
    grouped = (
        frame.groupby(["scenario", "model"], sort=True)
        .agg(
            theta_coverage=("theta_coverage", "mean"),
            nu_coverage=("nu_coverage", "mean"),
            beta_coverage=("beta_coverage", "mean"),
            theta_asd=("theta_asd", "mean"),
            theta_aad=("theta_aad", "mean"),
            nu_asd=("nu_asd", "mean"),
            nu_aad=("nu_aad", "mean"),
            beta_asd=("beta_asd", "mean"),
            beta_aad=("beta_aad", "mean"),
        )
        .reset_index()
    )
    coverage_rows = []
    error_rows = []
    for row in grouped.itertuples():
        prefix = [esc(row.scenario), esc(row.model.upper())]
        coverage_rows.append(
            prefix
            + [
                number(row.theta_coverage),
                number(row.nu_coverage),
                number(row.beta_coverage),
            ]
        )
        error_rows.append(
            prefix
            + [
                number(row.theta_asd),
                number(row.theta_aad),
                number(row.nu_asd),
                number(row.nu_aad),
                number(row.beta_asd),
                number(row.beta_aad),
            ]
        )
    write_tabular(
        "accuracy_coverage.tex",
        ["Scenario", "Model", r"$\theta$", r"$\nu$", r"$\beta$"],
        coverage_rows,
        "llrrr",
    )
    write_tabular(
        "accuracy_errors.tex",
        [
            "Scenario",
            "Model",
            r"$\theta$ ASD",
            r"$\theta$ AAD",
            r"$\nu$ ASD",
            r"$\nu$ AAD",
            r"$\beta$ ASD",
            r"$\beta$ AAD",
        ],
        error_rows,
        "llrrrrrr",
    )
    coverage_values = grouped[["theta_coverage", "nu_coverage", "beta_coverage"]]
    macros = [
        rf"\newcommand{{\AccuracyReplicateRows}}{{{len(frame):,}}}",
        rf"\newcommand{{\AccuracyCoverageMinimum}}{{{coverage_values.min().min():.3f}}}",
        rf"\newcommand{{\AccuracyCoverageMaximum}}{{{coverage_values.max().max():.3f}}}",
    ]
    (OUT / "accuracy_macros.tex").write_text("\n".join(macros) + "\n", encoding="utf-8")


def build_sensitivity() -> None:
    frame = pd.read_csv(PUB / "sensitivity_estimates.csv")
    truth = {
        "rho_r": -0.25,
        "rho_e": 0.25,
        "tau_r_sq": 6.25,
        "tau_e_sq": 6.25,
        "beta0": 20,
        "beta1": 2,
        "beta2": 1,
    }
    rows = []
    for method, group in frame.groupby("method", sort=True):
        row = [esc(method)]
        for parameter, target in truth.items():
            row.append(number((group[parameter] - target).abs().mean()))
        rows.append(row)
    write_tabular(
        "sensitivity_mae.tex",
        [
            "Method",
            r"$\rho_r$",
            r"$\rho_e$",
            r"$\tau_r^2$",
            r"$\tau_e^2$",
            r"$\beta_0$",
            r"$\beta_1$",
            r"$\beta_2$",
        ],
        rows,
        "lrrrrrrr",
    )


def build_predictive() -> None:
    frame = pd.read_csv(PUB / "posterior_predictive_pvalues.csv")
    labels = {
        "correlation": "Mean lag-1 correlation",
        "sd_q05": "SD, 5th percentile",
        "sd_median": "SD, median",
        "sd_q95": "SD, 95th percentile",
        "cov_q05": "Lag-1 covariance, 5th percentile",
        "cov_median": "Lag-1 covariance, median",
        "cov_q95": "Lag-1 covariance, 95th percentile",
    }
    rows = [
        [esc(labels[row.statistic]), number(row.p_value), number(row.mean_difference)]
        for row in frame.itertuples()
    ]
    write_tabular(
        "predictive_checks.tex",
        ["Discrepancy statistic", "Two-sided Bayesian p-value", "Mean generated - observed"],
        rows,
        "lrr",
    )


def load_real(filename: str) -> pd.DataFrame:
    frames = []
    for model in ["m0", "m1", "m2", "m3"]:
        frame = pd.read_csv(REAL / model / filename)
        if "model" in frame.columns:
            frame["model"] = model.upper()
        else:
            frame.insert(0, "model", model.upper())
        frames.append(frame)
    return pd.concat(frames, ignore_index=True)


def build_real_coefficients() -> None:
    frame = load_real("coefficients.csv")
    rows = []
    for row in frame.itertuples():
        excludes_zero = row.q025 > 0 or row.q975 < 0
        rows.append(
            [
                esc(row.model),
                esc(row.term),
                number(row.mean),
                f"[{number(row.q025)}, {number(row.q975)}]",
                "yes" if excludes_zero else "no",
            ]
        )
    write_tabular(
        "real_coefficients.tex",
        ["Model", "Term", "Posterior mean", r"Central 95\% interval", "Excludes zero"],
        rows,
        "llrrc",
    )


def build_convergence() -> None:
    summary_rows = []
    detail_rows = []
    for model in ["m0", "m1", "m2", "m3"]:
        frame = pd.read_csv(REAL / model / "rhat.csv")
        worst = frame.loc[frame.rhat.idxmax()]
        summary_rows.append(
            [
                model.upper(),
                number(worst.rhat),
                str(int((frame.rhat > 1.01).sum())),
                str(int((frame.rhat > 1.10).sum())),
                esc(worst.parameter),
                "fail",
            ]
        )
        for row in frame.itertuples():
            detail_rows.append([model.upper(), esc(row.parameter), number(row.rhat)])
    write_tabular(
        "real_convergence.tex",
        [
            "Model",
            r"Maximum $\widehat R$",
            "Count $>1.01$",
            "Count $>1.10$",
            "Worst recorded parameter",
            "Status",
        ],
        summary_rows,
        "lrrrrc",
    )
    write_tabular(
        "real_rhat_all.tex",
        ["Model", "Recorded parameter", r"$\widehat R$"],
        detail_rows,
        "llr",
    )


def build_real_fit_metrics() -> None:
    frame = load_real("fit_metrics.csv")
    pivot = frame.pivot(index="metric", columns="model", values="value")
    labels = {
        "outcome_msd": "Outcome MSD",
        "covariance_msd": "Covariance MSD",
        "covariance_msrd": "Covariance MSRD",
    }
    rows = []
    for metric, row in pivot.iterrows():
        rows.append([esc(labels.get(metric, metric))] + [number(row[m]) for m in ["M0", "M1", "M2", "M3"]])
    write_tabular(
        "real_fit_metrics.tex",
        ["Metric", "M0", "M1", "M2", "M3"],
        rows,
        "lrrrr",
    )


def build_real_hyperparameters() -> None:
    frame = load_real("hyperparameters.csv")
    rows = [
        [
            esc(row.model),
            esc(row.parameter),
            number(row.mean),
            number(row.sd),
            f"[{number(row.q025)}, {number(row.q975)}]",
        ]
        for row in frame.itertuples()
    ]
    write_tabular(
        "real_hyperparameters.tex",
        ["Model", "Parameter", "Mean", "SD", r"Central 95\% interval"],
        rows,
        "llrrr",
    )


def build_real_metadata() -> None:
    frame = load_real("run_metadata.csv")
    def compact_seeds(value: str) -> str:
        seeds = [seed.strip() for seed in value.split(",") if seed.strip()]
        return seeds[0] + "--" + seeds[-1] if len(seeds) > 1 else value

    rows = [
        [
            esc(row.model),
            str(int(row.chains)),
            f"{int(row.iterations):,}",
            f"{int(row.burn):,}",
            compact_seeds(row.seeds),
            str(int(row.analysis_subjects)),
            str(int(row.visits)),
        ]
        for row in frame.itertuples()
    ]
    write_tabular(
        "real_metadata.tex",
        ["Model", "Chains", "Iterations", "Burn-in", "Seeds", "Subjects", "Visits"],
        rows,
        r"lrrrp{0.26\linewidth}rr",
    )


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    build_preprocessing()
    build_accuracy()
    build_sensitivity()
    build_predictive()
    build_real_coefficients()
    build_convergence()
    build_real_fit_metrics()
    build_real_hyperparameters()
    build_real_metadata()


if __name__ == "__main__":
    main()
