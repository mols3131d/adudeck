"""Run the same CLI and check the evidence used in the lesson."""

from pathlib import Path
import subprocess
import sys
import unittest


def run_lab(year: int, *options: str) -> str:
    return subprocess.check_output(
        [sys.executable, str(Path(__file__).with_name("scan.py")), str(year), *options],
        text=True,
    )


class ScanTests(unittest.TestCase):
    def test_baseline_and_filtered_scan(self):
        for args, counts, emitted in [
            ((), "6 | 4 | 33.33", 6),
            (("--known-only",), "4 | 4 | 0.0", 4),
        ]:
            with self.subTest(args=args):
                output = run_lab(2025, *args)
                self.assertIn(counts, output.splitlines())
                # Match only the scan, not the echoed SQL or execution timings.
                scan = output.partition("TABLE_SCAN")[2]
                self.assertIn("READ_PARQUET", scan)
                self.assertRegex(scan, r"Projections:\s+income")
                self.assertRegex(scan, r"activity_year\s*=\s*2025")
                self.assertIn(f"{emitted} rows", scan)
                self.assertEqual("income IS NOT NULL" in scan, bool(args))

    def test_all_missing_is_not_empty(self):
        self.assertIn("2 | 0 | 100.0", run_lab(2024).splitlines())
        self.assertIn("0 | 0 | NULL", run_lab(2024, "--known-only").splitlines())

    def test_absent_year_has_no_rate(self):
        self.assertIn("0 | 0 | NULL", run_lab(2023).splitlines())


if __name__ == "__main__":
    unittest.main()
