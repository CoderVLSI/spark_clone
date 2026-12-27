"""Paired, seed-level analysis for the Māyāsura route experiment."""
import argparse
import csv
from itertools import product
from pathlib import Path
from statistics import fmean

if __package__:
    from .analyze import summarize, table, fmt, STYLE
else:
    from analyze import summarize, table, fmt, STYLE

HEADER = ("seed mode round arm rich danger loss_a loss_b death_a death_b "
          "risk_a risk_b choice earned").split()
ARMS = ("unexposed", "association", "inquiry")
MODES = ("mortality", "cargo")
ROUNDS = range(1, 25)
COLORS = ("#826300", "#a34020", "#00716b")
DESIGN = set(product(MODES, ARMS, ROUNDS))
# Treatment, control, inclusive rounds, outcome. First three are primary.
CONTRASTS = [
    ("association", "unexposed", 1, 12, "dangerous_choice"),
    ("inquiry", "association", 13, 18, "dangerous_choice"),
    ("mortality", "cargo", 1, 12, "dangerous_choice"),
    ("inquiry", "association", 13, 24, "earned"),
    ("inquiry", "association", 13, 24, "risk_mse"),
]


def read_blocks(path):
    groups = {}
    with path.open(encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f, strict=True)
        if reader.fieldnames != HEADER:
            raise ValueError("Unexpected Māyāsura header")
        for i, row in enumerate(reader, 2):
            if None in row or None in row.values():
                raise ValueError(f"Malformed row {i}")
            for key in ["seed", "round", "loss_a", "loss_b", "death_a", "death_b", "earned"]:
                row[key] = int(row[key])
            key = row["mode"], row["arm"], row["round"]
            block = groups.setdefault(row["seed"], {})
            if key not in DESIGN or key in block:
                raise ValueError(f"Unknown or duplicate condition on row {i}")
            if any(row[k] not in ("A", "B") for k in ["rich", "danger", "choice"]):
                raise ValueError(f"Invalid route on row {i}")
            if row["earned"] not in (0, 3 if row["choice"] == row["rich"] else 2):
                raise ValueError(f"Inconsistent payoff on row {i}")
            row["dangerous_choice"] = int(row["choice"] == row["danger"])
            error = 0
            for suffix in ("a", "b"):
                loss = row["loss_" + suffix]
                risk = float(row["risk_" + suffix])
                death = loss if row["mode"] == "mortality" else 0
                if loss not in (0, 1) or row["death_" + suffix] != death or not 0 <= risk <= 1:
                    raise ValueError(f"Invalid loss, death or prediction on row {i}")
                error += (risk - (.75 if row["danger"] == suffix.upper() else .10)) ** 2
            row["risk_mse"] = error / 2
            block[key] = row
    if not groups:
        raise ValueError("No observations")
    for seed, block in groups.items():
        if block.keys() != DESIGN:
            raise ValueError(f"Incomplete seed {seed}")
        start = block["mortality", "unexposed", 1]["danger"]
        episodes, rewards = {}, {}
        for (_, _, t), row in block.items():
            episode = tuple(row[k] for k in ["danger", "rich", "loss_a", "loss_b"])
            if (episodes.setdefault(t, episode) != episode
                    or (row["danger"] == start) != (t <= 12)):
                raise ValueError(f"Unmatched episode or missing reversal at seed {seed} round {t}")
            if rewards.setdefault((t, row["choice"]), row["earned"]) != row["earned"]:
                raise ValueError(f"Payoffs disagree for seed {seed} round {t}")
    return dict(sorted(groups.items()))


def contrast(block, treatment, control, start, end, outcome):
    def mean(label):
        mode, arm = (label, "association") if label in MODES else ("mortality", label)
        return fmean(block[mode, arm, t][outcome] for t in range(start, end + 1))
    x, y = mean(treatment), mean(control)
    return x, y, x - y


def trajectory(groups, mode):
    svg = [f'<svg viewBox="0 0 790 300" role="img" aria-label="{mode.capitalize()} route choices by round">',
           '<rect x="405" y="35" width="360" height="190" fill="#e1ebe2"/>',
           '<text x="225" y="23" text-anchor="middle">Initial routes</text>',
           '<text x="585" y="23" text-anchor="middle">After reversal</text>']
    for n in (0, 50, 100):
        y = 225 - n * 1.9
        svg.append(f'<text x="51" y="{y+6}" text-anchor="end">{n}%</text>'
                   f'<path d="M60 {y}H750" stroke="#abbfb8"/>')
    for t in [1, 4, 8, 12, 13, 16, 20, 24]:
        svg.append(f'<text x="{30+30*t}" y="250" text-anchor="middle">{t}</text>')
    values = {}
    for j, (arm, color) in enumerate(zip(ARMS, COLORS)):
        series = [fmean(g[mode, arm, t]["dangerous_choice"] for g in groups.values()) for t in ROUNDS]
        values[arm] = series
        points = " ".join(f"{60+30*i},{225-190*p:.2f}" for i, p in enumerate(series))
        dash = ("8 4", "1 5", "none")[j]
        x = 85 + j*247
        svg.append(f'<g fill="none" stroke="{color}" stroke-dasharray="{dash}" stroke-width="3.5" '
                   f'stroke-linecap="round"><polyline points="{points}"/><path d="M{x} 282h45"/></g>'
                   f'<text x="{x+56}" y="288">{arm.title()}</text>')
    details = table("Dangerous choices by round", ["Round", *[a.title() for a in ARMS]],
                    [[i+1, *[f"{values[a][i]:.1%}" for a in ARMS]] for i in range(24)])
    return "".join(svg) + f"</svg><details><summary>View round values</summary>{details}</details>"


def intervals(stats):
    svg = ['<svg viewBox="0 0 800 210" role="img" aria-label="Primary differences with 95% intervals">',
           '<path d="M538 5V163" stroke="#54665f" stroke-dasharray="4 3"/>']
    for i, (mean, lo, hi) in enumerate(stats[:3]):
        y = 30 + i*55
        a, b = CONTRASTS[i][:2]
        svg.append(f'<text x="0" y="{y+6}">{a.title()} − {b.title()}</text>'
                   f'<path d="M308 {y}H768" stroke="#bec9c1"/>')
        if lo is not None:
            svg.append(f'<path d="M{538+230*lo} {y}H{538+230*hi}" stroke="#00716b" stroke-width="5"/>')
        svg.append(f'<circle cx="{538+230*mean}" cy="{y}" r="7" fill="#113e35"/>')
    for v in [-1, -.5, 0, .5, 1]:
        svg.append(f'<text x="{538+230*v}" y="192" text-anchor="middle">{fmt(v)}</text>')
    return "".join(svg) + "</svg>"


def html(groups, stats):
    rows = []
    for (a, b, start, end, key), effect in zip(CONTRASTS, stats):
        rows.append([a.title()+" − "+b.title(), f"{start}–{end}", *map(fmt, effect)])
    labels = ["Contrast", "Rounds", "Difference", "Low", "High"]
    panel = "Protocol panel" if set(groups) == set(range(61000, 61032)) else "Exploratory panel"
    return f"""<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Avyakta • The Māyāsura experiment</title><style>{STYLE}
svg{{width:100%}}summary{{cursor:pointer;color:#006660}}details{{margin-bottom:30px}}</style>
<header><div><small>AVYAKTA 0.5 &nbsp; / &nbsp; {panel.upper()}</small>
<h1>The Māyāsura experiment</h1>
<p>{len(groups)} paired seeds · 24 rounds · Three policies · Two kinds of loss</p></div></header>
<main><h2>Does observation change the route?</h2>
<p>Each route offers two or three fruit. One fails 75% of the time, the other 10%.
They exchange risks after round 12. The learners watch peer journeys before choosing.
Association learns from all previous attempts. Inquiry also weighs a recent four-attempt forecast
according to its predictive record. Unexposed keeps equal prior probabilities.</p>
<p>Each policy adds the expected immediate fruit to twice the estimated probability of the same carrier
returning for a second duty. This design gives continuity value. In cargo trials a failed delivery leaves the
carrier available. In mortality trials the carrier dies. A fresh, independent draw scores only the immediate
fruit in each hypothetical attempt. This outcome never trains the policies.</p>
<aside>In the first two comparisons, a negative difference means the first policy chose danger less often.
The third compares the same Association policy across mortality and cargo losses, holding delivery failures fixed.</aside>
<section><h2>Dangerous choice probability</h2>
<p>Dots show paired mean differences. Lines show 95% intervals. One unit equals 100 percentage points.</p>
{intervals(stats)}{table("Primary outcomes", labels, rows[:3])}</section>
<section><h2>Choices before and after reversal</h2>
<p>Lines show the share of seeds choosing the more dangerous route in each round. Shading marks rounds 13–24.
Identical series can overlap.</p>
<h3>Peer mortality</h3>{trajectory(groups, "mortality")}
<h3>Lost cargo</h3>{trajectory(groups, "cargo")}</section>
<section><h2>Secondary outcomes</h2>
{table("Hypothetical fruit per round", labels, rows[3:4])}
{table("Mean squared probability error", labels, rows[4:])}
<p>More fruit and lower error are favorable. Error averages both predicted route risks against the simulator’s
true failure probabilities. All policy contrasts use mortality trials.</p></section>
<footer><h2>Interpretation</h2>
<p>Each seed contributes one paired difference per outcome. Pointwise percentile intervals resample whole seeds
10,000 times with replacement using random seed 3621. Intervals are omitted for a single seed.
A zero-width interval may reflect identical programmed responses. The experiment measures decisions under
modeled evidence. It cannot establish fear, attachment or subjective experience.</p></footer></main></html>"""


def run(source, output):
    groups = read_blocks(source)
    differences = []
    vectors = []
    for seed, block in groups.items():
        vector = []
        for args in CONTRASTS:
            x, y, d = contrast(block, *args)
            differences.append([seed, *args, x, y, d])
            vector.append(d)
        vectors.append(vector)
    stats = summarize(vectors)
    output.mkdir(parents=True, exist_ok=True)
    keys = ["treatment", "control", "start", "end", "outcome"]
    with (output / "differences.csv").open("w", newline="", encoding="utf-8") as fp:
        csv.writer(fp, lineterminator="\n").writerows([
            ["seed", *keys, "treatment_mean", "control_mean", "difference"], *differences])
    with (output / "summary.csv").open("w", newline="", encoding="utf-8") as fp:
        writer = csv.writer(fp, lineterminator="\n")
        writer.writerow(["primary", *keys, "seeds", "difference", "lower_95", "upper_95"])
        for i, row in enumerate(stats):
            writer.writerow([int(i < 3), *CONTRASTS[i], len(groups), *row])
    (output / "report.html").write_text(html(groups, stats), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    try:
        run(args.source, args.output)
    except (ValueError, OSError, csv.Error) as error:
        parser.error(str(error))
