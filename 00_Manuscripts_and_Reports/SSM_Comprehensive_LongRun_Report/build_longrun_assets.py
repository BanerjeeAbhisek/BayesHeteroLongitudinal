from __future__ import annotations

from pathlib import Path
import math

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap, LogNorm


ROOT = Path(__file__).resolve().parent
LONG = ROOT / "source_data" / "longrun"
INITIAL = ROOT / "source_data" / "publication"
TABLES = ROOT / "tables"
FIGURES = ROOT / "figures"
DERIVED = ROOT / "source_data" / "derived"

NAVY = "#17365D"
TEAL = "#087E8B"
ORANGE = "#E07A2D"
RED = "#B23A48"
PALE = "#EAF2F8"
MODELS = ["M0", "M1", "M2", "M3"]
SCENARIOS = ["D0", "D1", "D2", "D3"]
TARGETS = ["beta", "theta", "nu"]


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
    if not np.isfinite(value):
        return "NA"
    if value == 0:
        return "0"
    if abs(value) >= 10000 or abs(value) < 0.001:
        return f"{value:.2e}"
    return f"{value:.{digits}f}"


def write_tabular(filename: str, headers: list[str], rows: list[list[object]], alignment: str) -> None:
    lines = [
        rf"\begin{{tabular}}{{{alignment}}}",
        r"\toprule",
        " & ".join(headers) + r" \\",
        r"\midrule",
    ]
    lines.extend(" & ".join(str(cell) for cell in row) + r" \\" for row in rows)
    lines.extend([r"\bottomrule", r"\end{tabular}", ""])
    (TABLES / filename).write_text("\n".join(lines), encoding="utf-8")


def load_long_summary() -> pd.DataFrame:
    frame = pd.read_csv(LONG / "tables" / "longrun_accuracy_summary.csv")
    frame["model"] = frame["model"].str.upper()
    frame["scenario"] = frame["scenario"].str.upper()
    frame["target"] = frame["target"].str.lower()
    frame["metric"] = frame["metric"].str.upper()
    return frame


def load_initial_summary() -> pd.DataFrame:
    frame = pd.read_csv(INITIAL / "simulation_accuracy_summary.csv")
    frame["model"] = frame["model"].str.upper()
    frame["scenario"] = frame["scenario"].str.upper()
    frame["target"] = frame["target"].str.lower()
    frame["metric"] = frame["metric"].str.upper()
    return frame


def long_metric_pivot(metric: str, value: str) -> pd.DataFrame:
    frame = load_long_summary()
    selected = frame[frame["metric"].eq(metric.upper())]
    return selected.pivot(index=["scenario", "model"], columns="target", values=value).reset_index()


def build_accuracy_tables() -> None:
    coverage = long_metric_pivot("ASD", "coverage")
    coverage_rows = []
    for row in coverage.itertuples():
        coverage_rows.append([
            row.scenario,
            row.model,
            number(row.beta),
            number(row.theta),
            number(row.nu),
        ])
    write_tabular(
        "longrun_coverage.tex",
        ["Scenario", "Model", r"$\beta$", r"$\theta$", r"$\nu$"],
        coverage_rows,
        "llrrr",
    )

    for metric in ["AAD", "ASD"]:
        pivot = long_metric_pivot(metric, "mean")
        rows = []
        for row in pivot.itertuples():
            rows.append([
                row.scenario,
                row.model,
                number(row.beta),
                number(row.theta),
                number(row.nu),
            ])
        write_tabular(
            f"longrun_{metric.lower()}.tex",
            ["Scenario", "Model", r"$\beta$", r"$\theta$", r"$\nu$"],
            rows,
            "llrrr",
        )

    rows = []
    for model in MODELS:
        group = coverage[coverage["model"].eq(model)]
        rows.append([
            model,
            number(group.beta.mean()),
            number(group.theta.mean()),
            number(group.nu.mean()),
            number(group[["beta", "theta", "nu"]].to_numpy().min()),
            number(group[["beta", "theta", "nu"]].to_numpy().mean()),
        ])
    write_tabular(
        "longrun_model_coverage_summary.tex",
        ["Model", r"Mean $\beta$", r"Mean $\theta$", r"Mean $\nu$", "Minimum", "Overall mean"],
        rows,
        "lrrrrr",
    )

    old = load_initial_summary()
    new = load_long_summary()
    keys = ["scenario", "model", "target", "metric"]
    compare = new.merge(old, on=keys, suffixes=("_long", "_initial"))
    compare = compare[compare["metric"].eq("ASD")].copy()
    compare["delta"] = compare["coverage_long"] - compare["coverage_initial"]
    rows = []
    target_symbols = {"beta": r"$\beta$", "theta": r"$\theta$", "nu": r"$\nu$"}
    for target in TARGETS:
        group = compare[compare["target"].eq(target)]
        rows.append([
            target_symbols[target],
            number(group.coverage_initial.mean()),
            number(group.coverage_long.mean()),
            f"{group.delta.mean():+.3f}",
            str(int((group.delta > 0).sum())),
            str(int((group.delta < 0).sum())),
        ])
    write_tabular(
        "initial_vs_longrun_coverage.tex",
        ["Target", "Initial mean", "Long-run mean", "Difference", "Cells improved", "Cells worsened"],
        rows,
        "lrrrrr",
    )

    replicate = pd.read_csv(LONG / "tables" / "longrun_accuracy_replicates.csv")
    runtime = replicate.groupby("model").elapsed_seconds.agg(["min", "mean", "max"]) / 3600
    runtime_rows = [
        [model.upper(), number(row["min"], 2), number(row["mean"], 2), number(row["max"], 2)]
        for model, row in runtime.iterrows()
    ]
    write_tabular(
        "longrun_runtime.tex",
        ["Model", "Minimum hours", "Mean hours", "Maximum hours"],
        runtime_rows,
        "lrrr",
    )


def load_long_real(filename: str) -> pd.DataFrame:
    frames = []
    for model in ["m0", "m1", "m2", "m3"]:
        frame = pd.read_csv(LONG / "real_data" / model / filename)
        if "model" in frame.columns:
            frame["model"] = model.upper()
        else:
            frame.insert(0, "model", model.upper())
        frames.append(frame)
    return pd.concat(frames, ignore_index=True)


def build_real_tables() -> None:
    coefficients = load_long_real("coefficients.csv")
    coefficient_rows = []
    for row in coefficients.itertuples():
        coefficient_rows.append([
            row.model,
            esc(row.term),
            number(row.mean),
            number(row.sd),
            f"[{number(row.q025)}, {number(row.q975)}]",
            "yes" if row.q025 > 0 or row.q975 < 0 else "no",
        ])
    write_tabular(
        "longrun_real_coefficients.tex",
        ["Model", "Term", "Mean", "SD", r"Central 95\% interval", "Excludes zero"],
        coefficient_rows,
        "llrrrc",
    )

    convergence_rows = []
    detail_rows = []
    for model in ["m0", "m1", "m2", "m3"]:
        frame = pd.read_csv(LONG / "real_data" / model / "rhat.csv")
        worst = frame.loc[frame.rhat.idxmax()]
        convergence_rows.append([
            model.upper(),
            number(worst.rhat),
            str(int((frame.rhat > 1.01).sum())),
            str(int((frame.rhat > 1.10).sum())),
            str(len(frame)),
            esc(worst.parameter),
            "fail",
        ])
        for row in frame.itertuples():
            detail_rows.append([model.upper(), esc(row.parameter), number(row.rhat)])
    write_tabular(
        "longrun_real_convergence.tex",
        ["Model", r"Maximum $\widehat R$", "$>1.01$", "$>1.10$", "Monitored", "Worst parameter", "Status"],
        convergence_rows,
        "lrrrrlc",
    )
    write_tabular(
        "longrun_real_rhat_all.tex",
        ["Model", "Parameter", r"$\widehat R$"],
        detail_rows,
        "llr",
    )

    hyper = load_long_real("hyperparameters.csv")
    hyper_rows = [
        [row.model, esc(row.parameter), number(row.mean), number(row.sd), f"[{number(row.q025)}, {number(row.q975)}]"]
        for row in hyper.itertuples()
    ]
    write_tabular(
        "longrun_real_hyperparameters.tex",
        ["Model", "Parameter", "Mean", "SD", r"Central 95\% interval"],
        hyper_rows,
        "llrrr",
    )

    fit = load_long_real("fit_metrics.csv")
    pivot = fit.pivot(index="metric", columns="model", values="value")
    labels = {
        "outcome_msd": "Outcome mean squared deviation",
        "covariance_msd": "Covariance mean squared deviation",
        "covariance_msrd": "Covariance mean squared relative deviation",
    }
    fit_rows = []
    for metric, row in pivot.iterrows():
        fit_rows.append([esc(labels.get(metric, metric))] + [number(row[m]) for m in MODELS])
    write_tabular(
        "longrun_real_fit_metrics.tex",
        ["Metric", *MODELS],
        fit_rows,
        "lrrrr",
    )

    metadata = load_long_real("run_metadata.csv")
    metadata_rows = []
    for row in metadata.itertuples():
        seeds = [x.strip() for x in str(row.seeds).split(",")]
        metadata_rows.append([
            row.model,
            str(int(row.chains)),
            f"{int(row.iterations):,}",
            f"{int(row.burn):,}",
            f"{int(row.iterations-row.burn):,}",
            f"{seeds[0]}--{seeds[-1]}",
            str(int(row.analysis_subjects)),
            str(int(row.visits)),
        ])
    write_tabular(
        "longrun_real_metadata.tex",
        ["Model", "Chains", "Iterations", "Burn-in", "Retained/chain", "Seed range", "Subjects", "Visits"],
        metadata_rows,
        r"lrrrrp{0.20\linewidth}rr",
    )


def read_and_prepare_real_data() -> tuple[pd.DataFrame, pd.DataFrame] | tuple[None, None]:
    candidates = [
        ROOT.parent.parent / "01_Authoritative_LongRun" / "SSM_LongRun_Hellbender" / "data" / "raw" / "anish.ced.cohort.0.csv",
    ]
    source = next((p for p in candidates if p.exists()), None)
    if source is None:
        return None, None
    raw = pd.read_csv(source)
    cols = ["IDM", "TIME_AGE", "ATTT", "BSTOTR", "H3EDGRD"]
    dat = raw[cols].copy()
    bad = dat.loc[dat.isna().any(axis=1), "IDM"].unique()
    dat = dat.loc[~dat.IDM.isin(bad)].sort_values(["IDM", "TIME_AGE"])
    grid = np.sort(dat.TIME_AGE.unique())
    good = dat.groupby("IDM").TIME_AGE.apply(lambda x: np.array_equal(np.sort(x.to_numpy()), grid))
    dat = dat[dat.IDM.isin(good[good].index)]
    static = dat.groupby("IDM").ATTT.std().eq(0)
    analysis = dat[~dat.IDM.isin(static[static].index)].copy()
    return raw, analysis


def build_real_descriptives() -> None:
    raw, analysis = read_and_prepare_real_data()
    if raw is None or analysis is None:
        return
    DERIVED.mkdir(parents=True, exist_ok=True)
    visit = analysis.groupby("TIME_AGE").ATTT.agg(["count", "mean", "std", "median", "min", "max"]).reset_index()
    visit.to_csv(DERIVED / "real_data_visit_summary.csv", index=False)
    baseline = analysis.sort_values(["IDM", "TIME_AGE"]).groupby("IDM").first().reset_index()
    overall = pd.DataFrame([
        ["Raw longitudinal rows", len(raw)],
        ["Raw subjects", raw.IDM.nunique()],
        ["Analysis rows", len(analysis)],
        ["Analysis subjects", analysis.IDM.nunique()],
        ["Visits per subject", analysis.TIME_AGE.nunique()],
        ["ATTT mean", analysis.ATTT.mean()],
        ["ATTT SD", analysis.ATTT.std()],
        ["ATTT median", analysis.ATTT.median()],
        ["ATTT range", f"{analysis.ATTT.min():.0f}--{analysis.ATTT.max():.0f}"],
        ["BSTOTR mean (subject level)", baseline.BSTOTR.mean()],
        ["BSTOTR SD (subject level)", baseline.BSTOTR.std()],
        ["H3EDGRD mean (subject level)", baseline.H3EDGRD.mean()],
        ["H3EDGRD SD (subject level)", baseline.H3EDGRD.std()],
    ], columns=["item", "value"])
    overall.to_csv(DERIVED / "real_data_overall_summary.csv", index=False)
    rows = []
    for item, value in overall.itertuples(index=False):
        if isinstance(value, str):
            formatted = esc(value)
        else:
            formatted = number(value, 2)
        rows.append([esc(item), formatted])
    write_tabular("real_data_descriptives.tex", ["Quantity", "Value"], rows, r"p{0.68\linewidth}r")

    fig, axes = plt.subplots(2, 2, figsize=(11, 8.2), constrained_layout=True)
    rng = np.random.default_rng(20260825)
    ids = baseline.IDM.to_numpy()
    chosen = rng.choice(ids, size=min(80, len(ids)), replace=False)
    for _, g in analysis[analysis.IDM.isin(chosen)].groupby("IDM"):
        axes[0, 0].plot(g.TIME_AGE, g.ATTT, color="#9FBAD0", alpha=.22, linewidth=.7)
    trend = analysis.groupby("TIME_AGE").ATTT.agg(["mean", "median"])
    axes[0, 0].plot(trend.index, trend["mean"], color=RED, linewidth=2.4, marker="o", label="Mean")
    axes[0, 0].plot(trend.index, trend["median"], color=NAVY, linewidth=2.0, linestyle="--", marker="s", label="Median")
    axes[0, 0].set(title="Observed trajectories (deterministic sample)", xlabel="Age", ylabel="ATTT T-score")
    axes[0, 0].legend(frameon=False)

    axes[0, 1].hist(analysis.ATTT, bins=np.arange(49.5, 100.6, 2), color="#BCD6E8", edgecolor="white")
    axes[0, 1].axvline(analysis.ATTT.mean(), color=RED, linewidth=2, label=f"Mean = {analysis.ATTT.mean():.1f}")
    axes[0, 1].set(title="Outcome distribution", xlabel="ATTT T-score", ylabel="Observations")
    axes[0, 1].legend(frameon=False)

    within_sd = analysis.groupby("IDM").ATTT.std()
    axes[1, 0].hist(within_sd, bins=28, color="#B8DED8", edgecolor="white")
    axes[1, 0].axvline(within_sd.median(), color=ORANGE, linewidth=2, label=f"Median = {within_sd.median():.1f}")
    axes[1, 0].set(title="Within-subject standard deviation", xlabel="Subject-specific SD", ylabel="Subjects")
    axes[1, 0].legend(frameon=False)

    corrs = analysis.groupby("IDM").apply(lambda g: g.ATTT.iloc[:-1].corr(g.ATTT.iloc[1:]), include_groups=False)
    corrs = corrs.replace([np.inf, -np.inf], np.nan).dropna()
    axes[1, 1].hist(corrs, bins=np.linspace(-1, 1, 25), color="#F1C6A8", edgecolor="white")
    axes[1, 1].axvline(corrs.median(), color=RED, linewidth=2, label=f"Median = {corrs.median():.2f}")
    axes[1, 1].set(title="Raw subject lag-1 correlation", xlabel="Correlation", ylabel="Subjects")
    axes[1, 1].legend(frameon=False)

    for ax in axes.flat:
        ax.spines[["top", "right"]].set_visible(False)
        ax.grid(axis="y", color="#E5E5E5", linewidth=.6)
    fig.suptitle("Recovered real-data descriptive structure", fontsize=15, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_16_real_data_descriptives.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_16_real_data_descriptives.png", dpi=220, bbox_inches="tight")
    plt.close(fig)


def annotated_heatmap(ax, matrix: pd.DataFrame, title: str, vmin: float, vmax: float, cmap, fmt: str = ".2f") -> None:
    values = matrix.to_numpy(dtype=float)
    image = ax.imshow(values, vmin=vmin, vmax=vmax, cmap=cmap, aspect="auto")
    ax.set_xticks(range(len(matrix.columns)), matrix.columns)
    ax.set_yticks(range(len(matrix.index)), matrix.index)
    ax.set_title(title, fontweight="bold")
    midpoint = (vmin + vmax) / 2
    for i in range(values.shape[0]):
        for j in range(values.shape[1]):
            color = "white" if values[i, j] < midpoint - .12 * (vmax-vmin) else "black"
            ax.text(j, i, format(values[i, j], fmt), ha="center", va="center", color=color, fontsize=8)
    return image


def build_accuracy_figures() -> None:
    summary = load_long_summary()
    cov = summary[summary.metric.eq("ASD")]
    index = pd.MultiIndex.from_product([SCENARIOS, MODELS], names=["scenario", "model"])
    labels = [f"{s}/{m}" for s, m in index]
    fig, axes = plt.subplots(1, 3, figsize=(13.4, 7.4), constrained_layout=True)
    cmap = LinearSegmentedColormap.from_list("coverage", [RED, "#F4D06F", "#B8DED8", TEAL])
    last = None
    for ax, target, symbol in zip(axes, TARGETS, [r"$\beta$", r"$\theta$", r"$\nu$"]):
        matrix = cov[cov.target.eq(target)].set_index(["scenario", "model"])["coverage"].reindex(index).to_numpy().reshape(16, 1)
        frame = pd.DataFrame(matrix, index=labels, columns=[symbol])
        last = annotated_heatmap(ax, frame, f"Coverage for {symbol}", .40, 1.00, cmap)
        ax.axvline(-.5, color="none")
    fig.colorbar(last, ax=axes, shrink=.72, label="Empirical 95% interval coverage")
    fig.suptitle("Long-run parameter-recovery coverage by model and scenario", fontsize=15, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_10_longrun_coverage_heatmaps.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_10_longrun_coverage_heatmaps.png", dpi=220, bbox_inches="tight")
    plt.close(fig)

    old = load_initial_summary()
    merged = summary.merge(old, on=["scenario", "model", "target", "metric"], suffixes=("_long", "_initial"))
    merged = merged[merged.metric.eq("ASD")].copy()
    merged["delta"] = merged.coverage_long - merged.coverage_initial
    fig, axes = plt.subplots(1, 3, figsize=(13.4, 7.4), constrained_layout=True)
    delta_cmap = LinearSegmentedColormap.from_list("delta", [RED, "white", TEAL])
    last = None
    for ax, target, symbol in zip(axes, TARGETS, [r"$\beta$", r"$\theta$", r"$\nu$"]):
        matrix = merged[merged.target.eq(target)].set_index(["scenario", "model"])["delta"].reindex(index).to_numpy().reshape(16, 1)
        frame = pd.DataFrame(matrix, index=labels, columns=[symbol])
        last = annotated_heatmap(ax, frame, f"Long - initial: {symbol}", -.20, .20, delta_cmap, "+.2f")
    fig.colorbar(last, ax=axes, shrink=.72, label="Coverage difference")
    fig.suptitle("Change from the initial 500-iteration run to the 10,000-iteration run", fontsize=15, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_11_longrun_coverage_change.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_11_longrun_coverage_change.png", dpi=220, bbox_inches="tight")
    plt.close(fig)

    aad = summary[summary.metric.eq("AAD")]
    fig, axes = plt.subplots(1, 3, figsize=(13.4, 7.4), constrained_layout=True)
    for ax, target, symbol in zip(axes, TARGETS, [r"$\beta$", r"$\theta$", r"$\nu$"]):
        values = aad[aad.target.eq(target)].set_index(["scenario", "model"])["mean"].reindex(index).to_numpy().reshape(16, 1)
        logged = np.log10(np.maximum(values, 1e-4))
        frame = pd.DataFrame(logged, index=labels, columns=[symbol])
        image = ax.imshow(frame.to_numpy(), cmap="YlOrRd", aspect="auto")
        ax.set_xticks([0], [symbol])
        ax.set_yticks(range(16), labels)
        ax.set_title(f"Mean AAD for {symbol}", fontweight="bold")
        for i, value in enumerate(values.ravel()):
            ax.text(0, i, number(value, 2), ha="center", va="center", fontsize=8,
                    color="white" if logged.ravel()[i] > np.median(logged) else "black")
        fig.colorbar(image, ax=ax, shrink=.68, label="log10(AAD)")
    fig.suptitle("Long-run absolute estimation error (smaller is better)", fontsize=15, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_12_longrun_aad_heatmaps.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_12_longrun_aad_heatmaps.png", dpi=220, bbox_inches="tight")
    plt.close(fig)

    replicate = pd.read_csv(LONG / "tables" / "longrun_accuracy_replicates.csv")
    fig, ax = plt.subplots(figsize=(9.5, 5.6), constrained_layout=True)
    data = [replicate.loc[replicate.model.eq(m.lower()), "elapsed_seconds"] / 3600 for m in MODELS]
    box = ax.boxplot(data, tick_labels=MODELS, patch_artist=True, showmeans=True,
                     meanprops={"marker": "D", "markerfacecolor": RED, "markeredgecolor": "white"})
    for patch, color in zip(box["boxes"], ["#9FBAD0", "#B8DED8", "#F1C6A8", "#D7C3E8"]):
        patch.set_facecolor(color)
    ax.set(title="Wall-clock time per 10,000-iteration simulation fit", xlabel="Fitted model", ylabel="Hours")
    ax.spines[["top", "right"]].set_visible(False)
    ax.grid(axis="y", color="#E5E5E5")
    fig.savefig(FIGURES / "Figure_17_longrun_runtime.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_17_longrun_runtime.png", dpi=220, bbox_inches="tight")
    plt.close(fig)


def build_real_figures() -> None:
    coef = load_long_real("coefficients.csv")
    terms = list(coef.term.unique())
    fig, axes = plt.subplots(1, len(terms), figsize=(13.2, 5.6), constrained_layout=True)
    for ax, term in zip(axes, terms):
        part = coef[coef.term.eq(term)].set_index("model").reindex(MODELS).reset_index()
        y = np.arange(len(part))
        ax.errorbar(part["mean"], y,
                    xerr=[part["mean"] - part.q025, part.q975 - part["mean"]],
                    fmt="o", color=NAVY, ecolor=TEAL, capsize=4, linewidth=2)
        ax.axvline(0, color=RED, linestyle="--", linewidth=1.2)
        ax.set_yticks(y, part.model)
        ax.invert_yaxis()
        ax.set_title(term, fontweight="bold")
        ax.set_xlabel("Posterior mean and central 95% interval")
        ax.spines[["top", "right"]].set_visible(False)
        ax.grid(axis="x", color="#E5E5E5")
    fig.suptitle("Provisional real-data fixed-effect summaries", fontsize=15, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_13_real_coefficients.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_13_real_coefficients.png", dpi=220, bbox_inches="tight")
    plt.close(fig)

    rows = []
    for model in ["m0", "m1", "m2", "m3"]:
        frame = pd.read_csv(LONG / "real_data" / model / "rhat.csv")
        frame["model"] = model.upper()
        rows.append(frame)
    rhat = pd.concat(rows, ignore_index=True)
    rhat = rhat.sort_values(["model", "rhat"], ascending=[True, False]).reset_index(drop=True)
    fig, axes = plt.subplots(2, 2, figsize=(12.5, 8.6), constrained_layout=True)
    for ax, model in zip(axes.flat, MODELS):
        part = rhat[rhat.model.eq(model)].sort_values("rhat")
        colors = [RED if x > 1.10 else ORANGE if x > 1.01 else TEAL for x in part.rhat]
        ax.barh(part.parameter, part.rhat, color=colors)
        for y, value in enumerate(part.rhat):
            ax.text(value, y, f" {value:.3f}", va="center", ha="left", fontsize=7)
        ax.axvline(1.01, color=ORANGE, linestyle="--", linewidth=1)
        ax.axvline(1.10, color=RED, linestyle=":", linewidth=1.4)
        ax.set_xlim(.99, max(1.15, part.rhat.max() * 1.16))
        ax.set_title(f"{model}: max = {part.rhat.max():.3f}", fontweight="bold")
        ax.set_xlabel(r"Classical unsplit $\widehat R$")
        ax.spines[["top", "right"]].set_visible(False)
        ax.grid(axis="x", color="#E5E5E5")
    fig.suptitle("Real-data convergence failures after 10,000 iterations per chain", fontsize=15, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_14_real_rhat.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_14_real_rhat.png", dpi=220, bbox_inches="tight")
    plt.close(fig)


def build_trace_montage() -> None:
    try:
        import pypdfium2 as pdfium
    except ImportError:
        return
    selections = {
        "M0: sigma.s[1]": ("m0", [7, 18, 29, 40]),
        "M1: sigma": ("m1", [7, 20, 33, 46]),
        "M2: beta[1]": ("m2", [1, 15, 29, 43]),
        "M3: tau.e": ("m3", [15, 32, 49, 66]),
    }
    fig, axes = plt.subplots(4, 4, figsize=(15.5, 12.2), constrained_layout=True)
    for row, (label, (model, pages)) in enumerate(selections.items()):
        pdf = pdfium.PdfDocument(str(LONG / "real_data" / model / "diagnostics.pdf"))
        for col, page_number in enumerate(pages):
            image = pdf[page_number - 1].render(scale=.72).to_pil().convert("RGB")
            axes[row, col].imshow(image)
            axes[row, col].axis("off")
            axes[row, col].set_title(f"{label}; chain {col+1}", fontsize=9, fontweight="bold")
    fig.suptitle("Selected real-data traces demonstrating cross-chain disagreement", fontsize=16, fontweight="bold", color=NAVY)
    fig.savefig(FIGURES / "Figure_15_real_trace_montage.pdf", bbox_inches="tight")
    fig.savefig(FIGURES / "Figure_15_real_trace_montage.png", dpi=180, bbox_inches="tight")
    plt.close(fig)


def validate_inputs() -> None:
    required = [
        LONG / "tables" / "longrun_accuracy_replicates.csv",
        LONG / "tables" / "longrun_accuracy_summary.csv",
        LONG / "tables" / "longrun_accuracy_cell_counts.csv",
        LONG / "tables" / "longrun_real_convergence_summary.csv",
    ]
    for model in ["m0", "m1", "m2", "m3"]:
        for name in ["coefficients.csv", "hyperparameters.csv", "fit_metrics.csv", "rhat.csv", "run_metadata.csv", "diagnostics.pdf"]:
            required.append(LONG / "real_data" / model / name)
    missing = [str(path) for path in required if not path.exists()]
    if missing:
        raise FileNotFoundError("Missing report inputs:\n" + "\n".join(missing))


def main() -> None:
    TABLES.mkdir(parents=True, exist_ok=True)
    FIGURES.mkdir(parents=True, exist_ok=True)
    validate_inputs()
    build_accuracy_tables()
    build_real_tables()
    build_real_descriptives()
    build_accuracy_figures()
    build_real_figures()
    build_trace_montage()
    print("Built long-run report tables and figures")


if __name__ == "__main__":
    main()
