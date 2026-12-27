"""Synthetic blocks with known phase contrasts."""
import csv
import tempfile
import unittest
from pathlib import Path

if __package__:
    from . import maya_report as report
else:
    import maya_report as report


def fixture(seed):
    for mode, arm, t in sorted(report.DESIGN):
        danger = "A" if t <= 12 else "B"
        # The blind policy always takes the larger offer. Association always
        # chooses B. Inquiry switches immediately on reversal.
        choice = "A" if arm == "unexposed" or (arm == "inquiry" and t > 12) else "B"
        yield [seed, mode, t, arm, "A", danger, 1, 0, int(mode == "mortality"), 0,
               .10 if choice == "A" else .75, .75 if choice == "A" else .10,
               choice, 3 if choice == "A" else 2]


class MayaReportTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.out = Path(folder.name)
        self.src = self.out / "rounds.csv"
        self.rows = list(fixture(7))

    def write(self, rows):
        with self.src.open("w", newline="") as fp:
            writer = csv.writer(fp)
            writer.writerow(report.HEADER)
            writer.writerows(rows)

    def summarize(self):
        report.run(self.src, self.out)
        with (self.out / "summary.csv").open(newline="") as fp:
            return list(csv.DictReader(fp))

    def test_known_contrasts(self):
        self.write(list(reversed(self.rows)) + list(fixture(4)))
        stats = self.summarize()
        for i, expected in enumerate([-1, -1, 0, 1, -.65**2]):
            self.assertEqual(stats[i]["seeds"], "2")
            for key in ["difference", "lower_95", "upper_95"]:
                self.assertAlmostEqual(float(stats[i][key]), expected)
        with (self.out / "differences.csv").open(newline="") as fp:
            pairs = list(csv.DictReader(fp))
        self.assertEqual(len(pairs), 10)
        self.assertEqual(pairs[0]["seed"], "4")
        html = (self.out / "report.html").read_text(encoding="utf-8")
        self.assertEqual(html.count("<svg"), 3)
        self.assertNotIn("<script", html)

    def test_single_seed(self):
        self.write(self.rows)
        self.assertTrue(all(r["lower_95"] == r["upper_95"] == "" for r in self.summarize()))

    def test_invalid_pairing(self):
        for rows in [[], self.rows[:-1], self.rows + [self.rows[0]]]:
            self.write(rows)
            with self.assertRaises(ValueError):
                report.read_blocks(self.src)
        for index, value in [(4, "B"), (5, "B"), (8, 1), (10, "nan"), (13, 0)]:
            with self.subTest(column=index):
                first = self.rows[0].copy()
                first[index] = value
                self.write([first, *self.rows[1:]])
                with self.assertRaises(ValueError):
                    report.read_blocks(self.src)


if __name__ == "__main__":
    unittest.main()
