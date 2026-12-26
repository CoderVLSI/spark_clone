"""Exploratory check of whether the treatment changes site knowledge."""
import argparse
import csv
from collections import defaultdict
from decimal import Decimal
from pathlib import Path

from analyze import contrasts, summarize
from audit import audit


def check(folder):
    audit(folder)
    groups = defaultdict(dict)
    with (folder / "panel.csv").open(encoding="utf-8-sig", newline="") as fp:
        for row in csv.DictReader(fp):
            arm = int(row["recall"]), int(row["sharing"])
            d = groups[int(row["seed"])].setdefault(arm, {"sites": Decimal(0)})
            d["sites"] += Decimal(row["known_sites"])
            d["seconds"] = int(row["second"])
    pairs = []
    for seed in sorted(groups):
        for d in groups[seed].values():
            d["sites"] /= d["seconds"]
        pairs.append(contrasts(groups[seed], "sites"))
    estimate, low, high = summarize(pairs)[0]
    limits = f" [{low:.3f}, {high:.3f}]" if low is not None else ""
    print(f"Recall effect on mean number of known sites per resident: {estimate:+.3f}{limits}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folders", type=Path, nargs="+")
    for folder in parser.parse_args().folders:
        check(folder)
