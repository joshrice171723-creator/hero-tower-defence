"""Exercise the existing and complementary checks on a disposable Rojo project."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import build_tree
import dev_build


class DevBuildTests(unittest.TestCase):
    def setUp(self):
        root = Path.cwd()
        self.rojo = shutil.which(os.environ.get("ROJO", "rojo"))
        self.assertIsNotNone(self.rojo, "Rojo 7.8.1 required")
        self.rojo = str(Path(self.rojo).resolve())
        # Keep Git revision lookup inside the checkout. All writes use a temporary tree.
        temp = tempfile.TemporaryDirectory(dir=root)
        self.addCleanup(temp.cleanup)
        os.chdir(temp.name)
        self.addCleanup(os.chdir, root)
        self.output = Path("out")
        self.scripts = Path("live/src/StarterPlayer/StarterPlayerScripts")
        self.scripts.mkdir(parents=True)
        self.quill = self.scripts / "DuelQuill.luau"
        self.quill.write_text("return require(script.Parent.Pieces)\n", encoding="utf-8")
        (self.scripts / "Pieces.luau").write_text("return {}\n", encoding="utf-8")
        self.mapping = {p.stem: {"$path": p.relative_to("live").as_posix()}
                        for p in self.scripts.iterdir()}
        self.write_project()

    def write_project(self):
        tree = {"StarterPlayer": {"$className": "StarterPlayer",
                                  "StarterPlayerScripts": {"$className": "StarterPlayerScripts",
                                                           **self.mapping}}}
        project = {"name": "Fixture", "tree": {"$className": "DataModel", **tree}}
        Path("live/default.project.json").write_text(json.dumps(project), encoding="utf-8")

    def rejected(self, reason):
        with self.assertRaisesRegex(ValueError, reason):
            dev_build.build(self.output, self.rojo)
        self.assertFalse((self.output / "receipt.json").exists())

    def test_missing_sibling(self):
        self.quill.write_text("return require(script.Parent.Missing)", encoding="utf-8")
        self.rejected("Missing sibling ModuleScript")

    def test_unmapped_source(self):
        del self.mapping["Pieces"]
        self.write_project()
        self.rejected("Unmapped source")

    def test_missing_file(self):
        self.quill.unlink()
        self.rejected("Missing project source")

    def test_swapped_paths(self):
        paths = self.mapping
        paths["Pieces"], paths["DuelQuill"] = paths["DuelQuill"], paths["Pieces"]
        self.write_project()
        # The existing gate follows the project mapping and accepts this swap.
        subprocess.run([sys.executable, build_tree.__file__], check=True,
                       env={**os.environ, "ROJO": self.rojo})
        self.rejected("Rojo path or class mismatch")

    def test_unlisted_id(self):
        self.quill.write_text('return "rbxassetid://123456"', encoding="utf-8")
        self.rejected("Unlisted literal asset")

    def test_tool_drift(self):
        with patch.object(dev_build, "VERSION", "Rojo 0.0.0"):
            self.rejected("Expected Rojo")

    def test_reuse_and_drift(self):
        dev_build.build(self.output, self.rojo)
        dev_build.verify(self.output, self.rojo)
        for path, field in [(self.quill, "inputs"), (self.output / "Test.rbxlx", "outputs"),
                            (self.output / "map.json", "outputs")]:
            with self.subTest(path=path):
                original = path.read_bytes()
                path.write_bytes(b"!" + original[1:])
                with self.assertRaisesRegex(ValueError, field):
                    dev_build.verify(self.output, self.rojo)
                path.write_bytes(original)
        receipt = self.output / "receipt.json"
        record = json.loads(receipt.read_text(encoding="utf-8"))
        record["commit"] = "0" * 40
        receipt.write_text(json.dumps(record), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "commit"):
            dev_build.verify(self.output, self.rojo)


if __name__ == "__main__":
    unittest.main()
