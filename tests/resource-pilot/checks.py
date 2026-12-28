"""Offline validation for the pinned project's explicit one-script-per-file layout."""
import hashlib
import json
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path

from testez import TESTEZ

BASE = "982e2757b519d6e764e13beb14e3a7f09d0985ac"
BUILD = ["rojo", "build", "live", "-o", "Test.rbxlx"]
MAP = ["rojo", "sourcemap", "live", "-o", "map.json"]
TEST = ["luau", "runner.luau"]
BINARIES = {
    "rojo": "a8b7d86abd6d4fded83975acb6849562f693f875eb0c37c14e728ef25cbb79f7",
    "luau": "36e58b900fb32d04ca141fb0c38ed38d3f8e23fb79a96ddf0577d2b64db8ee09",
}


class Rejected(Exception):
    pass


def digest(path):
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def inputs(root):
    paths = sorted(path for path in (root / "live").rglob("*") if path.is_file())
    files = {str(p.relative_to(root)): digest(p) for p in paths}
    return hashlib.sha256(json.dumps(files, sort_keys=True).encode()).hexdigest()


def expected_scripts(root):
    classes = {".client": "LocalScript", ".server": "Script"}
    for path in (root / "live/src").rglob("*.luau"):
        name = path.relative_to(root / "live/src").with_suffix("")
        cls = classes.get(name.suffix, "ModuleScript")
        yield str(name.with_suffix("")), cls, str(path.relative_to(root / "live"))


def mapped_scripts(node, prefix=""):
    for child in node.get("children", []):
        key = prefix + child["name"]
        for path in child.get("filePaths", []):
            yield key, child["className"], path
        yield from mapped_scripts(child, key + "/")


def built_scripts(node, prefix=""):
    for child in node.findall("Item"):
        key = prefix + child.findtext("Properties/*[@name='Name']")
        if child.get("class") in ("Script", "LocalScript", "ModuleScript"):
            yield key, child.get("class"), child.findtext("Properties/*[@name='Source']")
        yield from built_scripts(child, key + "/")


def validate_contents(root):
    expected = sorted(expected_scripts(root))
    mapping = json.loads((root / "map.json").read_text())
    if sorted(mapped_scripts(mapping)) != expected:
        raise Rejected("mapping")
    paths = {(name, cls): path for name, cls, path in expected}
    for name, cls, source in built_scripts(ET.parse(root / "Test.rbxlx")):
        path = paths.pop((name, cls), None)
        if not path or (root / "live" / path).read_text() != source:
            raise Rejected("embedded source")
    if paths:
        raise Rejected("missing script")
    return len(expected)


def invoke(root, command):
    return subprocess.run(command, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, timeout=45)


def baseline(root, fresh):
    if fresh:
        invoke(root, BUILD).check_returncode()
    if (root / "Test.rbxlx").stat().st_size == 0:
        raise Rejected("empty")


def record(root, source_hash):
    artifact = root / "Test.rbxlx"
    return {
        "base": BASE, "input_sha256": source_hash, "testez_commit": TESTEZ,
        "commands": [BUILD, MAP, TEST], "binary_sha256": BINARIES,
        "runner_sha256": digest(root / "runner.luau"),
        "spec_sha256": digest(root / "regression.spec.luau"),
        "sourcemap_sha256": digest(root / "map.json"),
        "artifact_bytes": artifact.stat().st_size, "artifact_sha256": digest(artifact),
    }


def build_checked(root):
    receipt = root / "receipt.json"
    receipt.unlink(missing_ok=True)
    before = inputs(root)
    baseline(root, True)
    invoke(root, MAP).check_returncode()
    count = validate_contents(root)
    result = invoke(root, TEST)
    (root / "test.txt").write_text(result.stdout)
    if result.returncode:
        if " failed, " in result.stdout and "Incomplete or failing suite" in result.stdout:
            raise Rejected("spec")
        raise RuntimeError(result.stdout)
    if before != inputs(root):
        raise Rejected("source changed during build")
    receipt.write_text(json.dumps(record(root, before), indent=2) + "\n")
    return count


def verify(root):
    receipt = json.loads((root / "receipt.json").read_text())
    actual = record(root, inputs(root))
    if receipt != actual:
        key = next((k for k, v in actual.items() if receipt.get(k) != v), "extra field")
        raise Rejected(key)
