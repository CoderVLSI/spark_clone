"""Negative controls for verifying the one-second records."""
import csv
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

if __package__:
    from .audit import audit
else:
    from audit import audit


class AuditTests(unittest.TestCase):
    def test_reject_corrupt_panel(self):
        src = Path(__file__).parent / "pilot"
        with TemporaryDirectory() as dest:
            folder = Path(dest)
            # Only the first complete block is needed.
            for name, length in [("runs.csv", 4), ("panel.csv", 480)]:
                with (src / name).open() as f:
                    reader = csv.DictReader(f)
                    rows = [next(reader) for _ in range(length)]
                with (folder / name).open("w", newline="") as f:
                    writer = csv.DictWriter(f, rows[0].keys())
                    writer.writeheader()
                    writer.writerows(rows)
            audit(folder)
            for key, value in [("second", "0"), ("age", "8"), ("mean_hunger", "0"),
                               ("shares", "42"), ("known_sites", "17")]:
                with self.subTest(key=key):
                    with (folder / "panel.csv").open("w", newline="") as f:
                        writer = csv.DictWriter(f, rows[0].keys())
                        writer.writeheader()
                        writer.writerow(rows[0] | {key: value})
                        writer.writerows(rows[1:])
                    with self.assertRaises(ValueError):
                        audit(folder)
