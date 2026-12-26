"""Reproduce the paired Avyakta pilot report using only Python's standard library."""
import argparse
import csv
import math
import random
from decimal import Decimal, InvalidOperation
from pathlib import Path
from statistics import fmean

HEADER = ("seed,recall,sharing,seconds,agents,rebirths,age,hunger,fire,flood,war,"
          "shares,recalled_births,mean_hunger,starving_fraction,migrations,wars,"
          "harvests,hunts,tales").split(",")
OUTCOMES = ("mean_hunger", "starving_fraction")
COUNTS = [k for k in HEADER[5:] if k not in OUTCOMES]
ARMS = {(0, 0): "Neither", (1, 0): "Recall", (0, 1): "Sharing", (1, 1): "Both"}
EFFECTS = ("Recall", "Sharing", "Interaction")
RESAMPLES = 10_000
RNG_SEED = 3621


def read_runs(path):
    groups = {}
    design = None
    with path.open(encoding="utf-8-sig", newline="") as fp:
        rows = csv.reader(fp, strict=True)
        if next(rows, None) != HEADER:
            raise ValueError("Expected header " + ",".join(HEADER))
        for line, values in enumerate(rows, 2):
            if len(values) != len(HEADER):
                raise ValueError(f"Row {line} has {len(values)} columns, expected {len(HEADER)}")
            try:
                row = {k: Decimal(v) if k in OUTCOMES else int(v)
                       for k, v in zip(HEADER, values)}
            except (InvalidOperation, ValueError) as exc:
                raise ValueError(f"Invalid number on row {line}") from exc
            if any(not row[k].is_finite() or not 0 <= row[k] <= 1 for k in OUTCOMES):
                raise ValueError(f"Outcome outside [0, 1] on row {line}")
            if row["tales"] > row["agents"]:
                raise ValueError(f"Too many current tale recipients on row {line}")
            if any(row[k] < 0 for k in COUNTS):
                raise ValueError(f"Negative count on row {line}")
            seed, arm = row["seed"], (row["recall"], row["sharing"])
            if arm not in ARMS:
                raise ValueError(f"Expected binary flags on row {line}")
            size = (row["seconds"], row["agents"])
            if min(size) <= 0 or (design and design != size):
                raise ValueError(f"Invalid or inconsistent run dimensions on row {line}")
            design = size
            if row["rebirths"] != sum(row[k] for k in ("age", "hunger", "fire", "flood", "war")):
                raise ValueError(f"Death causes do not sum to rebirths on row {line}")
            if row["recalled_births"] > row["rebirths"] or (
                    not arm[0] and row["recalled_births"]) or (not arm[1] and row["shares"]):
                raise ValueError(f"Inconsistent intervention counts on row {line}")
            group = groups.setdefault(seed, {})
            if arm in group:
                raise ValueError(f"Duplicate {ARMS[arm]} run for seed {seed}")
            group[arm] = row
    if not groups:
        raise ValueError("No runs found")
    for seed, group in groups.items():
        if len(group) != len(ARMS):
            raise ValueError(f"Incomplete four-run block for seed {seed}")
    return dict(sorted(groups.items()))


def contrasts(group, metric):
    base, recall, sharing, both = (group[arm][metric] for arm in ARMS)
    return (float(((recall - base) + (both - sharing)) / 2),
            float(((sharing - base) + (both - recall)) / 2),
            float((both - sharing) - (recall - base)))


def quantile(sorted_values, p):
    i = (len(sorted_values) - 1) * p
    lo, hi = math.floor(i), math.ceil(i)
    return sorted_values[lo] + (i - lo) * (sorted_values[hi] - sorted_values[lo])


def summarize(per_seed):
    # Sample entire seed blocks together across outcomes. Avoid treating the
    # agents interacting in a world, or its successive ticks, as replicates.
    n = len(per_seed)
    columns = list(zip(*per_seed))
    if n == 1:
        return [(v[0], None, None) for v in columns]
    rng = random.Random(RNG_SEED)
    samples = [[] for _ in columns]
    for _ in range(RESAMPLES):
        idx = rng.choices(range(n), k=n)
        for col, sample in zip(columns, samples):
            sample.append(fmean(col[i] for i in idx))
    results = []
    for col, sample in zip(columns, samples):
        sample.sort()
        results.append((fmean(col), quantile(sample, .025), quantile(sample, .975)))
    return results


def fmt(x, signed=True):
    if x is None:
        return "—"
    if x == 0:
        return "0"
    return format(x, "+.4g" if signed else ".4g").replace("-", "−")


def table(caption, headers, rows):
    head = "".join(f'<th scope="col">{h}</th>' for h in headers)
    body = ""
    for label, *values in rows:
        cells = "".join(f"<td>{v}</td>" for v in values)
        body += f'<tr><th scope="row">{label}</th>{cells}</tr>'
    return (f'<div class="scroll" tabindex="0" role="region" aria-label="{caption}">'
            f'<table><caption>{caption}</caption><thead><tr>{head}</tr></thead>'
            f'<tbody>{body}</tbody></table></div>')


def forest(title, stats, color):
    extent = max(abs(v) for row in stats for v in row if v is not None) or 0.01

    def xpos(value):
        return 412 + 218 * value / extent

    elements = [
        f'<svg role="img" aria-label="{title} effects. Values in the table below." '
        'viewBox="0 0 700 211"><title>Paired means and 95% intervals</title>',
        '<path d="M412 15V165" stroke="#354f46" stroke-dasharray="4 4"/>'
    ]
    for i, (label, (mean, low, high)) in enumerate(zip(EFFECTS, stats)):
        y = 38 + 52 * i
        elements.append(f'<text x="8" y="{y+6}">{label}</text>'
                        f'<path d="M194 {y}H630" stroke="#c6cfc8"/>')
        if low is not None:
            elements.append(f'<path d="M{xpos(low)} {y}H{xpos(high)}'
                            f'M{xpos(low)} {y-7}v14M{xpos(high)} {y-7}v14" '
                            f'stroke="{color}" stroke-width="3"/>')
        elements.append(f'<circle cx="{xpos(mean)}" cy="{y}" r="7" fill="{color}"/>')
    for v in [-extent, 0, extent]:
        elements.append(f'<text x="{xpos(v)}" y="197" text-anchor="middle">{fmt(v)}</text>')
    return "".join(elements) + "</svg>"


STYLE = """
*{box-sizing:border-box}body{margin:0;background:#f7f5ec;color:#173831;font:17px/1.56 system-ui,sans-serif}
main,header div{max-width:960px;margin:auto;padding:32px clamp(18px,5vw,65px)}
header{background:#113e35;color:#fffdf3;border-bottom:6px solid #e8ad60}
h1,h2{font:normal clamp(30px,5vw,50px)/1.12 Georgia,serif;margin:14px 0}
h2{font-size:32px}h3{font-size:19px}small{font-size:13px;letter-spacing:.11em;font-weight:700}
header small{color:#ffcf91}section{margin:28px 0 48px;break-inside:avoid}
.scroll{overflow:auto}table{font-size:15px;border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}
tr{border-bottom:1px solid #bbc9bd}td,th{text-align:right;padding:8px;white-space:nowrap}
th:first-child,caption{text-align:left}caption{font-weight:700;padding:12px 0}
thead{background:#e0eade}svg{max-width:100%;display:block;margin:20px auto;width:720px;fill:#173831;font-size:18px}
aside{border-left:4px solid #b95a36;padding:5px 20px;background:#f2e9d9}
footer{border-top:2px solid #173831;font-size:15px}
@media print{header,header small{background:white;color:#173831}body{font-size:14px}section{margin:14px 0}}
"""


def report(groups, estimates):
    n = len(groups)
    first = next(iter(groups.values()))[0, 0]
    seconds, agents = first["seconds"], first["agents"]
    means = [[label] + [fmt(fmean(g[arm][k] for g in groups.values()), False)
                       for arm in ARMS]
             for label, k in zip(("Mean hunger", "High hunger fraction"), OUTCOMES)]
    summary = table("Mean of the runs in each condition", ["Outcome", *ARMS.values()], means)
    totals = [[("Deaths from " + k if k in HEADER[6:11] else k.replace("_", " ")).capitalize()]
              + [f"{sum(g[arm][k] for g in groups.values()):,}" for arm in ARMS] for k in COUNTS]
    counts = table("Raw totals across seeds", ["Event", *ARMS.values()], totals)
    sections = []
    for i, (label, color) in enumerate([("Mean hunger", "#036751"), ("High hunger fraction", "#a34020")]):
        stats = estimates[i*3:i*3+3]
        data = [[name, *(fmt(x) for x in values)] for name, values in zip(EFFECTS, stats)]
        effects = table("Paired effects in original units", ["Contrast", "Estimate", "2.5%", "97.5%"], data)
        sections.append(f'<section><small>{"PRIMARY" if i == 0 else "SECONDARY"}</small>'
                        f'<h2>{label}</h2>{forest(label, stats, color)}{effects}</section>')
    warning = ('<aside>One seed cannot estimate seed-to-seed uncertainty. Intervals are omitted.</aside>'
               if n == 1 else "")
    r, s, interaction = (fmt(v[0]) for v in estimates[:3])
    return f"""<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Avyakta | Hunger, recall and sharing</title><style>{STYLE}</style>
<header><div><small>AVYAKTA &nbsp; / &nbsp; PAIRED SIMULATION STUDY</small>
<h1>Can memory or sharing reduce hunger?</h1>
<p>{n} matched seed blocks · {4*n} runs · {agents} residents per run · {seconds} simulated seconds each</p></div></header>
<main><h2>What changed</h2>
<p>Mean hunger changed by <strong>{r}</strong> with recall and <strong>{s}</strong> with sharing,
averaged over the other setting. The interaction was <strong>{interaction}</strong>.
A negative main effect means lower hunger on the 0–1 scale.</p>
<p>Recall lets newborns retain fruit tree locations known in the preceding life.
Sharing permits a resident to spend one food unit to reduce another resident’s hunger. Each seed runs once under each combination.</p>
{summary}
<p>Mean hunger averages all residents at each sampled second. High hunger is the fraction of
resident observations at or above 0.92. A change of 0.01 in that fraction equals one percentage point.</p>
{warning}
<p>Dots show mean paired differences. Bars show 95% bootstrap intervals. The vertical line marks zero.
Each chart has its own scale. A collapsed bar means the reported limits coincide.</p>
{''.join(sections)}
<section><h2>Event ledger</h2>
<p>Counts sum across runs in a condition. Rebirths count completed lives, including multiple lives of one resident. The tales row counts residents with a known storyteller at the final second.</p>
{counts}</section>
<footer><h2>How to read this study</h2>
<p>Within each seed, each main effect averages two differences with that setting switched on versus off.
The interaction subtracts the recall effect without sharing from the recall effect with sharing.
Each seed has equal weight.</p>
<p>Where estimable, percentile limits use {RESAMPLES:,} draws of {n} seed blocks with replacement,
random seed {RNG_SEED} and linear interpolation. All four runs move together. Intervals are pointwise
and can be unstable with few seeds. Identical results across seeds can produce a zero-width interval.</p>
<p>Matching seeds aligns starting conditions. Decisions can change subsequent random draws.
These intervals describe variation among sampled worlds under fixed rules.
They exclude uncertainty in those rules and cannot establish human behavior, consciousness or spiritual claims.</p></footer>
</main></html>
"""


def analyze(path, output):
    groups = read_runs(path)
    pairs = [tuple(v for metric in OUTCOMES for v in contrasts(group, metric))
             for group in groups.values()]
    estimates = summarize(pairs)
    output.mkdir(parents=True, exist_ok=True)
    labels = [(k, effect.lower()) for k in OUTCOMES for effect in EFFECTS]
    with (output / "contrasts.csv").open("w", encoding="utf-8", newline="") as fp:
        writer = csv.writer(fp, lineterminator="\n")
        writer.writerow(["seed", "outcome", "effect", "difference"])
        for seed, row in zip(groups, pairs):
            writer.writerows((seed, *label, x) for label, x in zip(labels, row))
    with (output / "estimates.csv").open("w", encoding="utf-8", newline="") as fp:
        writer = csv.writer(fp, lineterminator="\n")
        writer.writerow(["outcome", "effect", "seeds", "estimate", "lower_95", "upper_95"])
        writer.writerows((*label, len(groups), *stats) for label, stats in zip(labels, estimates))
    (output / "report.html").write_text(report(groups, estimates), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    try:
        analyze(args.runs, args.output)
    except (ValueError, OSError, csv.Error) as error:
        parser.error(str(error))
