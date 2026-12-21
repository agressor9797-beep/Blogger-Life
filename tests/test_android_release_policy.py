"""Standard-library tests: python3 -m unittest discover -s tests -p test_android_release_policy.py."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

S = importlib.util.spec_from_file_location("policy", Path(__file__).resolve().parents[1]/"tools/android_release_policy.py")
P = importlib.util.module_from_spec(S)
S.loader.exec_module(P)


def tags(*codes):
    return "".join(f'{"a"*40}\trefs/tags/{P.TAG_PREFIX}{c}\n' for c in codes)


def plan():
    return {"versionCode": 100, "versionName": "0.9.24", "notes": "Описание выпуска."}


class TestReleasePolicy(unittest.TestCase):
    def read(self, record):
        with tempfile.TemporaryDirectory() as td:
            p = Path(td)/"plan.json"
            p.write_text(json.dumps(record), encoding="utf-8")
            return P.read_plan(p)

    def test_exact_identity(self):
        self.assertEqual(self.read(plan()), (100, "0.9.24", "Описание выпуска."))
        self.assertNotEqual(P.PACKAGE, P.QA_PACKAGE)
        self.assertNotEqual(P.PACKAGE, "com.bloggerlife.atelier.sound57.livestudio")

    def test_code_bounds_and_types(self):
        for invalid in [True, 99, -100, 2_100_000_001, 100.0, "100", None]:
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                self.read(plan() | {"versionCode": invalid})

    def test_version_name_and_note_validation(self):
        for change in [{"versionName": "'&$(false)"}, {"versionName": "0.9.24-beta"}, {"versionName": []},
                       {"versionName": " 0.9.24"}, {"notes": ""}, {"notes": "x"*5001}, {"notes": "a\x00b"}, {"extra": True}]:
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.read(plan() | change)

    def test_first_release_must_be_100(self):
        P.guard(100, "")
        with self.assertRaisesRegex(ValueError, "first stable"):
            P.guard(101, "")

    def test_monotonic_not_lexical(self):
        P.guard(1001, tags(998, 999, 1000))
        P.guard(103, tags(102, 100))
        with self.assertRaisesRegex(ValueError, "must exceed existing 1000"):
            P.guard(997, tags(998, 999, 1000))

    def test_never_overwrite_existing(self):
        for n in [100, 998]:
            with self.subTest(n=n), self.assertRaisesRegex(ValueError, "will not overwrite"):
                P.guard(n, tags(100, 998))

    def test_reserved_tag_namespace_fails_closed(self):
        for codes in [("junior",), ("0100",), (99,), ("",), (100, 100), (2_100_000_001,)]:
            with self.subTest(codes=codes), self.assertRaises(ValueError):
                P.guard(123, tags(*codes))

    def test_malformed_listing_fails_closed(self):
        with self.assertRaises(ValueError):
            P.guard(123, "not a valid git listing")

    def test_qa_preset_sandbox(self):
        lines = [
            'name="AtelierSound57OpenGLES"', 'package/unique_name="com.bloggerlife.atelier.sound57.gles"',
            'version/name="0.9.23-sound-test"', 'version/code=57', 'package/name="Atelier №57 · Звуки Ателье"',
            'package/signed=false', 'permissions/internet=false',
        ]
        for package in (P.PACKAGE, P.QA_PACKAGE):
            with tempfile.TemporaryDirectory() as td:
                p = Path(td)/"export_presets.cfg"
                p.write_text("\n".join(lines), encoding="utf-8")
                P.adjust_preset(p, 103, "0.9.25", package)
                new = p.read_text(encoding="utf-8")
                self.assertIn(f'package/unique_name="{package}"', new)
                self.assertIn("version/code=103", new)
                self.assertIn("package/signed=false", new)
                self.assertIn("permissions/internet=false", new)
                with self.assertRaises(ValueError):
                    P.adjust_preset(p, 104, "0.9.26", package)


if __name__ == "__main__":
    unittest.main()
