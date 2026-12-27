"""Synthetic fixtures only. No Godot trial or network connection is used."""
import csv
import tempfile
import unittest
from pathlib import Path

if __package__:
    from . import summarize as study
else:
    import summarize as study


def fixture(seed, arm):
    shift = 30 if seed >= 51000 and arm not in "NRS" else 0
    data = dict.fromkeys(study.METRICS, None)
    data.update(seed=seed, arm=arm, seconds=60, shift=shift, policy=study.POLICY[arm],
                intervene=int(arm in "BCDF"), recall={"R":"accurate", "S":"shuffled"}.get(arm, "none"),
                residents=100, ms_per_second=1, mean_hunger=.25, mean_health=.99,
                meals=1, eligible_births=2, meal_time=10 if arm == "R" else 13)
    if shift:
        data.update(early_hunger=.1, late_hunger=.2, adaptation=.1,
                    post_hunger=.21 if arm == "C" else .22)
    if arm in "BCDFU":
        data["agency_brier"] = .25 if arm == "B" else (.2 if seed == 51000 else .1)
    return data


class StudyTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name)

    def write(self, rows):
        with (self.path / "worlds.csv").open("w", newline="") as fp:
            writer = csv.DictWriter(fp, study.DESIGN + study.METRICS)
            writer.writeheader()
            writer.writerows(rows)

    def test_estimates(self):
        self.write(fixture(s, arm) for s in [41000, 51000, 51001] for arm in "BCDRS")
        study.run(self.path, [self.path])
        with (self.path / "effects.csv").open() as fp:
            estimates = {(row["panel"], row["outcome"]): row
                         for row in csv.DictReader(fp) if row["primary"] == "1"}
        brier = estimates["held_out", "agency_brier"]
        self.assertAlmostEqual(float(brier["difference"]), -.1)
        self.assertAlmostEqual(float(brier["lower_95"]), -.15)
        self.assertAlmostEqual(float(brier["upper_95"]), -.05)
        self.assertEqual(estimates["development", "agency_brier"]["upper_95"], "")
        self.assertNotIn(("development", "post_hunger"), estimates)
        self.assertEqual(estimates["held_out", "meal_time"]["difference"], "-3")
        self.assertEqual(estimates["held_out", "post_hunger"]["difference"], "-0.01")

    def test_structural_missing(self):
        self.write([fixture(51000, "N") | {"eligible_births":0, "meals":0, "meal_time":None}])
        values = study.read_worlds([self.path])["held_out"][51000]["N"]
        self.assertIsNone(values["meal_fraction"])
        self.assertIsNone(values["agency_brier"])

    def test_invalid(self):
        row = fixture(51000, "C")
        for rows in ([row, row], [row | {"agency_brier":"nan"}], [row | {"intervene":0}],
                     [row | {"adaptation":.01}], [row | {"meals":100}]):
            self.write(rows)
            with self.assertRaises(ValueError):
                study.read_worlds([self.path])


if __name__ == "__main__":
    unittest.main()
