"""Exercise end-to-end replay and adversarial changes to recorded forecasts."""
import csv
import tempfile
import unittest
from pathlib import Path

if __package__:
    from .maya_audit import verify
else:
    from maya_audit import verify


class MayaAuditTests(unittest.TestCase):
    def test_forecast_and_handoff_checks(self):
        data = Path(__file__).parent / "maya05" / "data"
        self.assertEqual(verify(data), (32, 4608, 2304))
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            contents = {}
            for name in ["audit.csv", "choices.csv"]:
                with (data / name).open() as f:
                    records = list(csv.reader(f))
                contents[name] = [records[0]] + [r for r in records[1:] if r[0] == "61000"]
                with (folder / name).open("w", newline="") as f:
                    csv.writer(f).writerows(contents[name])
            self.assertEqual(verify(folder), (1, 144, 72))
            for name, key, value in [("audit.csv", "handoff", "bad"),
                                     ("audit.csv", "recent_loss_b", "0.9"),
                                     ("choices.csv", "risk_a", "0.91")]:
                with self.subTest(key=key):
                    content = contents[name]
                    changed = content[1].copy()
                    changed[content[0].index(key)] = value
                    with (folder / name).open("w", newline="") as f:
                        csv.writer(f).writerows([content[0], changed, *content[2:]])
                    with self.assertRaises(ValueError):
                        verify(folder)
                    with (folder / name).open("w", newline="") as f:
                        csv.writer(f).writerows(content)
