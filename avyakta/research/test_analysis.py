"""Synthetic checks for the offline paired analysis."""
import csv
import tempfile
import unittest
from pathlib import Path

if __package__:
    from . import analyze as pilot
else:
    import analyze as pilot


def rows(seeds=(7, 3)):
    return [dict.fromkeys(pilot.HEADER, 0) | {
        "seed": seed, "recall": r, "sharing": s, "agents": 100, "seconds": 60,
        "shares": 5*s, "age": 1, "rebirths": 1, "recalled_births": r}
        for seed in seeds for r, s in pilot.ARMS]


class PilotTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.dst = Path(folder.name)
        self.path = self.dst / "runs.csv"

    def write(self, data):
        with self.path.open("w", newline="") as fp:
            writer = csv.DictWriter(fp, pilot.HEADER)
            writer.writeheader()
            writer.writerows(data)

    def run_report(self, data):
        self.write(data)
        pilot.analyze(self.path, self.dst)
        with (self.dst / "estimates.csv").open(newline="") as fp:
            return list(csv.DictReader(fp))

    def test_paired_factorial(self):
        data = rows()
        # Effects for seed 7 are -.15, -.05 and +.10. Seed 3 has no effect.
        for row, value in zip(data, [.6, .4, .5, .4, .2, .2, .2, .2]):
            row["mean_hunger"] = value
        result = self.run_report(data)
        self.assertEqual([float(row["estimate"]) for row in result[:3]], [-.075, -.025, .05])
        self.assertEqual(float(result[0]["lower_95"]), -.15)
        self.assertEqual(float(result[0]["upper_95"]), 0)
        self.assertEqual(result, self.run_report(reversed(data)))
        with (self.dst / "contrasts.csv").open() as fp:
            contrasts = list(csv.DictReader(fp))
        self.assertEqual(len(contrasts), 12)
        self.assertEqual(contrasts[0]["seed"], "3")
        self.assertEqual(float(contrasts[8]["difference"]), .1)

    def test_zero(self):
        result = self.run_report(rows())
        self.assertEqual(len(result), 6)
        for row in result:
            self.assertEqual([float(row[k]) for k in ("estimate", "lower_95", "upper_95")], [0]*3)
        report = (self.dst / "report.html").read_text(encoding="utf-8")
        self.assertEqual(report.count("<svg"), 2)
        self.assertNotIn("NaN", report)
        self.assertNotIn("<script", report)

    def test_one_seed(self):
        result = self.run_report(rows([1]))
        self.assertEqual(result[0]["lower_95"], "")
        self.assertEqual(result[0]["upper_95"], "")

    def test_integrity(self):
        for data in [[], rows()[:-1], rows() + rows()[:1]]:
            self.write(data)
            with self.assertRaises(ValueError):
                pilot.read_runs(self.path)
        for k, bad in [("agents", 50), ("recall", 2), ("seconds", 0), ("mean_hunger", "NaN"),
                       ("age", 2), ("recalled_births", 1), ("shares", 1), ("hunts", -1),
                       ("starving_fraction", 1.5), ("mean_hunger", "inf")]:
            with self.subTest(key=k):
                data = rows()
                data[0][k] = bad
                self.write(data)
                with self.assertRaises(ValueError):
                    pilot.read_runs(self.path)


if __name__ == "__main__":
    unittest.main()
