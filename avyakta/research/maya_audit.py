"""Independent replay of every Māyāsura choice from visible evidence only."""
import argparse
import csv
import math
from pathlib import Path

if __package__:
    from .maya_report import ARMS, MODES, ROUNDS, read_blocks
else:
    from maya_report import ARMS, MODES, ROUNDS, read_blocks


class Channel:
    def __init__(self):
        self.history = []
        self.log_odds = 0.0

    @staticmethod
    def estimate(values):
        return (1 + sum(values)) / (2 + len(values))

    def observe(self, arm, value):
        if arm == "unexposed":
            return 0.5, 0.0
        if arm == "inquiry":
            observations = [int(x == value) for x in self.history]
            ratio = self.estimate(observations[-4:]) / self.estimate(observations)
            self.log_odds = self.log_odds * 0.75 + math.log(ratio)
        self.history.append(value)
        weight = 1 / (1 + math.exp(-self.log_odds)) if arm == "inquiry" else 0.0
        return ((1 - weight) * self.estimate(self.history)
                + weight * self.estimate(self.history[-4:]), weight)


def verify(folder):
    groups = read_blocks(folder / "choices.csv")
    audit = {}
    with (folder / "audit.csv").open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f, strict=True):
            key = int(row["seed"]), row["mode"], row["arm"], int(row["round"])
            if key in audit:
                raise ValueError(f"Duplicate audit key {key}")
            audit[key] = row
    handoffs = {}
    outcomes = {}
    count = 0
    for seed, block in groups.items():
        for mode in MODES:
            for arm in ARMS:
                memory = {name: Channel() for name in ("loss_a", "loss_b", "keep_a", "keep_b")}
                previous, switches = None, 0
                for t in ROUNDS:
                    key = seed, mode, arm, t
                    row, log = block[mode, arm, t], audit.pop(key)
                    immediate, duty = {}, {}
                    for route in ("a", "b"):
                        loss, wl = memory["loss_" + route].observe(arm, row["loss_" + route])
                        keep, wk = memory["keep_" + route].observe(arm, 1 - row["death_" + route])
                        for value, field in [(loss, "risk_"), (keep, "keep_"),
                                             (wl, "recent_loss_"), (wk, "recent_keep_")]:
                            source = row if field == "risk_" else log
                            observed = float(source[field + route])
                            if not math.isclose(value, observed, abs_tol=1e-10):
                                raise ValueError(f"Forecast mismatch {key} {field}{route}")
                        x = route.upper()
                        immediate[x] = (3 if row["rich"] == x else 2) * (1 - loss)
                        duty[x] = immediate[x] + 2 * keep
                        draw = int(log["return_" + route])
                        if draw not in (0, 1) or outcomes.setdefault((seed, t, x), draw) != draw:
                            raise ValueError(f"Unmatched scoring draw {key}")

                    def pick(scores):
                        if math.isclose(scores["A"], scores["B"], abs_tol=1e-10):
                            return row["rich"]
                        return max(scores, key=scores.get)

                    choice, handoff = pick(duty), pick(immediate)
                    switches += int(previous is not None and previous != choice)
                    previous = choice
                    earned = (3 if choice == row["rich"] else 2) * outcomes[seed, t, choice]
                    if (choice != row["choice"] or handoff != log["handoff"]
                            or switches != int(log["switches"]) or earned != row["earned"]
                            or handoffs.setdefault((seed, arm, t), handoff) != handoff):
                        raise ValueError(f"Choice, duty, or scoring mismatch {key}")
                    count += 1
    if audit:
        raise ValueError("Extra audit rows")
    return len(groups), count, len(handoffs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    seeds, choices, pairs = verify(parser.parse_args().folder)
    print(f"PASS {seeds} seeds, {choices} decisions, {pairs} matched handoff choices")
