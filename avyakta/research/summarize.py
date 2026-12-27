"""Paired seed summaries for the offline Avyakta 0.4 study."""
import argparse
import csv
import math
from pathlib import Path
from statistics import fmean

if __package__:
    from .analyze import summarize
else:
    from analyze import summarize

DESIGN = "seed arm seconds shift policy intervene recall residents".split()
METRICS = ("ms_per_second adaptation mean_hunger mean_health post_hunger early_hunger late_hunger "
           "hunger_mae risk_brier position_mae food_mae hp_mae agency_brier agency_accuracy "
           "false_agency ambiguous predictions executed blocked delayed replaced meal_time "
           "meal_path eligible_births meals").split()
POLICY = dict(A="scripted", B="no_self", C="adaptive", D="no_memory",
              F="frozen", U="adaptive", N="scripted", R="scripted", S="scripted")
PANELS = {"development": {41000, 41001}, "held_out": set(range(51000, 51006))}
PRIMARY = {("CB", "agency_brier"), ("CD", "post_hunger"), ("RS", "meal_time")}
PAIRS = ["CB", "CD", "RS", "CA", "CF", "CU", "RN", "SN"]


def read_worlds(folders):
    panels = {}
    for folder in folders:
        with (folder / "worlds.csv").open(encoding="utf-8-sig", newline="") as stream:
            reader = csv.DictReader(stream, strict=True)
            if reader.fieldnames != DESIGN + METRICS:
                raise ValueError(f"Unexpected study header in {folder}")
            for row in reader:
                if None in row or None in row.values():
                    raise ValueError(f"Malformed row in {folder}")
                seed, arm = int(row["seed"]), row["arm"]
                label = f"{seed} {arm}"
                if arm not in POLICY or POLICY[arm] != row["policy"]:
                    raise ValueError(f"Invalid policy for {label}")
                if (int(row["intervene"]) != int(arm in "BCDF") or
                        row["recall"] != {"R": "accurate", "S": "shuffled"}.get(arm, "none")):
                    raise ValueError(f"Condition mismatch for {label}")
                shift, duration, population = (int(row[k]) for k in ("shift", "seconds", "residents"))
                if not 0 <= shift <= duration - 10 or (arm in "NRS" and shift != 0):
                    raise ValueError(f"Unexpected shift for {label}")
                panel = next((p for p, seeds in PANELS.items() if seed in seeds), "exploratory")
                expected = 30 if panel == "held_out" and arm not in "NRS" else 0
                if (panel == "exploratory" or population != 100 or duration != 60
                        or expected != shift):
                    panel = f"exploratory_{population}_{duration}_{shift}"
                group = panels.setdefault(panel, {}).setdefault(seed, {})
                if arm in group:
                    raise ValueError(f"Duplicate world {label}")
                values = {k: float(row[k]) if row[k] else None for k in METRICS}
                for key, value in values.items():
                    if value is None:
                        if key in ("mean_hunger", "mean_health", "ms_per_second") or (
                                shift and key in ("post_hunger", "early_hunger", "late_hunger", "adaptation")):
                            raise ValueError(f"Missing {key} for {label}")
                        continue
                    if not math.isfinite(value) or (value < 0 and key != "adaptation"):
                        raise ValueError(f"Invalid {key} for {label}")
                    if key in METRICS[2:7] + ["risk_brier", "agency_brier", "agency_accuracy",
                                            "false_agency", "ambiguous"] and value > 1:
                        raise ValueError(f"Out of range {key} for {label}")
                if shift and abs(values["late_hunger"] - values["early_hunger"]
                                 - values["adaptation"]) > 1e-8:
                    raise ValueError(f"Inconsistent adaptation for {label}")
                if values["meal_time"] is not None and values["meal_time"] > 15:
                    raise ValueError(f"Invalid restricted meal time for {label}")
                births, meals = values["eligible_births"], values["meals"]
                if births is not None and meals is not None and meals > births:
                    raise ValueError(f"Meals exceed eligible births for {label}")
                values["meal_fraction"] = meals / births if births and meals is not None else None
                if not shift:
                    for key in ("post_hunger", "early_hunger", "late_hunger", "adaptation"):
                        values[key] = None
                group[arm] = values
    if not panels:
        raise ValueError("No study worlds")
    return panels


def fmt(x):
    return "" if x is None else f"{x:.10g}"


def write_csv(path, header, rows):
    with path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(header.split())
        writer.writerows(rows)


def run(output, folders):
    panels = read_worlds(folders)
    means, differences, effects = [], [], []
    md = ["# Paired pilot results", "",
          "Each difference is treatment minus control. Negative values favor the treatment "
          "for all three primary endpoints. Intervals resample whole seed blocks 10,000 times. "
          "They are descriptive and pointwise. See PROTOCOL.md for the locked analysis.", ""]
    for name in sorted(PANELS.keys() | panels.keys()):
        groups = panels.get(name, {})
        seeds = sorted(groups)
        md.extend(["## " + name.replace("_", " ").capitalize(), "",
                   "Seeds observed • " + (", ".join(map(str, seeds)) or "none"), ""])
        for seed in sorted(PANELS.get(name, set(seeds))):
            absent = sorted(POLICY.keys() - groups.get(seed, {}).keys())
            if absent:
                md.append(f"- Missing conditions for seed {seed} • {', '.join(absent)}")
        md.extend(["", "| Contrast | Primary outcome | Pairs | Mean difference | 95% interval |",
                   "|---|---|---:|---:|---:|"])
        for arm in POLICY:
            for key in METRICS + ["meal_fraction"]:
                sample = [groups[s][arm][key] for s in seeds if arm in groups[s]
                          and groups[s][arm][key] is not None]
                if sample:
                    means.append([name, arm, key, len(sample), fmt(fmean(sample))])
        # Group columns by identical eligible seed sets so each draw resamples
        # all complete contrasts jointly. Null outcomes are never zero-filled.
        batches = {}
        for pair in PAIRS:
            treatment, control = pair
            for key in METRICS + ["meal_fraction"]:
                delta = {}
                for seed in seeds:
                    group = groups[seed]
                    x = group.get(treatment, {}).get(key)
                    y = group.get(control, {}).get(key)
                    if x is None or y is None:
                        continue
                    delta[seed] = x - y
                    differences.append([name, seed, treatment, control, key, fmt(x), fmt(y), fmt(x-y)])
                if delta:
                    batches.setdefault(tuple(delta), {})[pair, key] = tuple(delta.values())
        stats = {}
        for included, columns in batches.items():
            for k, result in zip(columns, summarize(list(zip(*columns.values())))):
                stats[k] = (len(included), *result)
        requested = PRIMARY - ({("CD", "post_hunger")} if name == "development" else set())
        for pair, key in sorted(stats.keys() | requested):
            count, estimate, lo, hi = stats.get((pair, key), (0, None, None, None))
            primary = (pair, key) in PRIMARY
            effects.append([name, *pair, key, int(primary), count, fmt(estimate), fmt(lo), fmt(hi)])
            if primary:
                limits = "—" if lo is None else f"[{lo:+.5g}, {hi:+.5g}]"
                value = "—" if estimate is None else f"{estimate:+.5g}"
                md.append(f"| {pair[0]} − {pair[1]} | {key} | {count} | {value} | {limits} |")
        md.append("")
    md.extend(["A = scripted, B = no self-model, C = full, D = no episodic memory, "
               "F = frozen, U = full without intervention. R = accurate, S = shuffled, N = no recall.",
               "", "A dash means an estimate or interval was unavailable. Missing data are excluded "
               "pairwise. The development seeds are separate from the six planned held-out seeds. "
               "Tiny panels can produce unstable or collapsed intervals. These outcomes describe "
               "simulation behavior only.", ""])
    output.mkdir(parents=True, exist_ok=True)
    write_csv(output / "means.csv", "panel arm outcome seeds mean", means)
    write_csv(output / "differences.csv",
              "panel seed treatment control outcome treatment_value control_value difference", differences)
    write_csv(output / "effects.csv",
              "panel treatment control outcome primary seeds difference lower_95 upper_95", effects)
    (output / "summary.md").write_text("\n".join(md), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("runs", type=Path, nargs="+")
    args = parser.parse_args()
    try:
        run(args.output, args.runs)
    except (ValueError, csv.Error, OSError) as exc:
        parser.error(str(exc))
