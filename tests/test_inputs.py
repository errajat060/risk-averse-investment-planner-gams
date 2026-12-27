import unittest
import zipfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MODEL = (ROOT / "Risk_Averse_Investment_Planner.gms").read_text(
    encoding="utf-8"
)
INPUT = ROOT / "Topic3_Input.xlsx"


class ModelInputTests(unittest.TestCase):
    def test_gams_model_contains_core_formulation(self):
        for expected in (
            "CVAR_EXCESS",
            "solve ISLAND using LP minimizing OBJ",
            "COST_DEF",
            "BALANCE",
            "CVAR",
        ):
            with self.subTest(expected=expected):
                self.assertIn(expected.lower(), MODEL.lower())

    def test_input_is_a_readable_excel_workbook(self):
        self.assertTrue(INPUT.is_file())
        with zipfile.ZipFile(INPUT) as workbook:
            names = set(workbook.namelist())
            self.assertIn("xl/workbook.xml", names)
            self.assertTrue(
                any(name.startswith("xl/worksheets/sheet") for name in names)
            )


if __name__ == "__main__":
    unittest.main()
