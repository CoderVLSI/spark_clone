"""Check every panel observation and reconstruct the run summaries."""
import argparse
import csv
from decimal import Decimal
from pathlib import Path

if __package__:
    from .analyze import COUNTS, OUTCOMES, read_runs
else:
    from analyze import COUNTS, OUTCOMES, read_runs

CAUSES = ("age", "hunger", "fire", "flood", "war")
CUMULATIVE = set(COUNTS) - {"tales"}


def audit(folder):
    groups = read_runs(folder / "runs.csv")
    runs = {(seed, *arm): row for seed, group in groups.items() for arm, row in group.items()}
    last = {}
    sums = {key: dict.fromkeys(OUTCOMES, Decimal(0)) for key in runs}
    n = 0
    with (folder / "panel.csv").open(encoding="utf-8-sig", newline="") as fp:
        rows = csv.DictReader(fp, strict=True)
        fields = {"seed", "recall", "sharing", "second", "deer", "immature", "known_sites", *COUNTS, *OUTCOMES}
        if set(rows.fieldnames or ()) != fields or len(rows.fieldnames) != len(fields):
            raise ValueError("Unexpected panel header")
        for n, data in enumerate(rows, 1):
            if None in data or None in data.values():
                raise ValueError(f"Malformed observation {n}")
            row = {k: Decimal(v) if k in (*OUTCOMES, "known_sites") else int(v) for k, v in data.items()}
            key = row["seed"], row["recall"], row["sharing"]
            prev = last.get(key, {})
            if key not in runs or row["second"] != prev.get("second", 0) + 1:
                raise ValueError(f"Unknown arm or discontinuous time at observation {n}")
            for k in CUMULATIVE:
                if row[k] < prev.get(k, 0):
                    raise ValueError(f"Decreasing {k} at observation {n}")
            if (sum(row[k] for k in CAUSES) != row["rebirths"]
                    or row["recalled_births"] > row["rebirths"]
                    or (not row["recall"] and row["recalled_births"])
                    or (not row["sharing"] and row["shares"])):
                raise ValueError(f"Inconsistent events at observation {n}")
            limits = {"deer": 24, "known_sites": 16, "immature": runs[key]["agents"],
                      "tales": runs[key]["agents"], **dict.fromkeys(OUTCOMES, 1)}
            if any(not 0 <= row[k] <= bound for k, bound in limits.items()):
                raise ValueError(f"Out-of-range measurement at observation {n}")
            for k in OUTCOMES:
                sums[key][k] += row[k]
            last[key] = row

    for key, run in runs.items():
        if key not in last or last[key]["second"] != run["seconds"]:
            raise ValueError(f"Missing seconds for {key}")
        if any(last[key][k] != run[k] for k in COUNTS):
            raise ValueError(f"Final counts disagree for {key}")
        for k in OUTCOMES:
            # Panel and run files each round independently to nine decimal places.
            if abs(sums[key][k] / run["seconds"] - run[k]) > Decimal("1e-9"):
                raise ValueError(f"Mean of {k} disagrees for {key}")
    print(f"PASS {folder} · {len(runs)} runs · {n} one-second observations")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folders", type=Path, nargs="+")
    for folder in parser.parse_args().folders:
        audit(folder)
