"""Additional offline DEV check for the mirrored Rojo project."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import xml.etree.ElementTree as ET

import build_tree

HERE = Path(__file__).resolve().parent
ASSETS = HERE / "dev_assets.json"
LIVE = build_tree.project.parent
VERSION = "Rojo 7.8.1"
ASSET_ID = re.compile(r"rbxassetid://([0-9]+)", re.IGNORECASE)


def digest(path):
    result = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            result.update(block)
    return result.hexdigest()


def check_assets(sources, manifest):
    for path, source in sources.items():
        for asset in set(ASSET_ID.findall(source)):
            if not manifest.get(path, {}).get(asset):
                raise ValueError(f"Unlisted literal asset {asset} in {path}")


def mapped_scripts(node, parent=()):
    for child in node.get("children", []):
        path = parent + (child["name"],)
        for filename in child.get("filePaths", []):
            yield path, child["className"], filename.replace("\\", "/")
        yield from mapped_scripts(child, path)


def check_map(sources, sourcemap):
    # This project mirrors live/src. A project-file swap can still produce valid XML.
    classes = {".client": "LocalScript", ".server": "Script"}
    expected = set()
    for filename in sources:
        name = Path(filename).relative_to("src").with_suffix("")
        kind = classes.get(name.suffix, "ModuleScript")
        if name.suffix in classes:
            name = name.with_suffix("")
        expected.add((name.parts, kind, filename))
    actual = list(mapped_scripts(sourcemap))
    if len(actual) != len(set(actual)):
        raise ValueError("Duplicate Rojo script mapping")
    mismatch = expected.symmetric_difference(actual)
    if mismatch:
        raise ValueError(f"Rojo path or class mismatch near {min(mismatch)}")


def inputs(rojo):
    version = subprocess.check_output([rojo, "--version"], text=True).strip()
    if version != VERSION:
        raise ValueError(f"Expected {VERSION}, got {version}")
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    files = sorted(p for p in LIVE.rglob("*") if p.is_file())
    if not build_tree.project.is_file() or not files:
        raise ValueError("Run from the project root with live/ checked out")
    return {
        "commit": commit,
        "rojo": version,
        "rojo_sha256": digest(Path(rojo)),
        "checks": {p.name: digest(p) for p in (Path(__file__), Path(build_tree.__file__), ASSETS)},
        "inputs": {p.as_posix(): digest(p) for p in files},
    }


def receipt(folder, snapshot):
    outputs = {name: digest(folder / name) for name in ("Test.rbxlx", "map.json")}
    return {**snapshot, "outputs": outputs}


def build(folder, rojo):
    folder.mkdir(parents=True, exist_ok=False)
    before = inputs(rojo)
    sources = {p.relative_to(LIVE).as_posix(): p.read_text(encoding="utf-8")
               for p in (LIVE / "src").rglob("*.luau")}
    tree = json.loads(build_tree.project.read_text(encoding="utf-8"))["tree"]
    try:
        mapped = build_tree.check_sources(tree, sources)
    except KeyError as error:
        raise ValueError(f"Missing project source {error}") from error
    check_assets(sources, json.loads(ASSETS.read_text(encoding="utf-8")))
    place = folder / "Test.rbxlx"
    mapping = folder / "map.json"
    subprocess.run([rojo, "build", build_tree.project, "-o", place], check=True)
    subprocess.run([rojo, "sourcemap", build_tree.project, "-o", mapping], check=True)
    record = receipt(folder, before)
    check_map(sources, json.loads(mapping.read_text(encoding="utf-8")))
    build_tree.check_place(ET.parse(place).getroot(), mapped, sources)
    if receipt(folder, inputs(rojo)) != record:
        raise ValueError("Inputs or outputs changed during build")
    (folder / "receipt.json").write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
    print(f"PASS DEV build, {len(sources)} canonical paths. Receipt in {folder}")


def verify(folder, rojo):
    recorded = json.loads((folder / "receipt.json").read_text(encoding="utf-8"))
    current = receipt(folder, inputs(rojo))
    if recorded != current:
        fields = sorted(k for k in recorded.keys() | current.keys() if recorded.get(k) != current.get(k))
        raise ValueError(f"Stale DEV receipt. Check {fields} and rebuild in a fresh directory.")
    print("PASS DEV receipt", current["commit"], current["outputs"]["Test.rbxlx"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["build", "verify"])
    parser.add_argument("folder", type=Path, help="Output directory outside the checkout")
    args = parser.parse_args()
    folder = args.folder.resolve()
    if folder.is_relative_to(Path.cwd()):
        parser.error("Choose a directory outside the checkout")
    if Path.cwd() != HERE.parents[1]:
        parser.error("Run from the project root")
    rojo = shutil.which(os.environ.get("ROJO", "rojo"))
    if not rojo:
        parser.error(f"Set ROJO or put {VERSION} on PATH")
    try:
        paths = ["live", "tests/duel/dev_build.py", "tests/duel/build_tree.py", "tests/duel/dev_assets.json"]
        if subprocess.check_output(["git", "status", "--porcelain", "--untracked-files=all", "--", *paths]):
            raise ValueError("Commit the reviewed build inputs and checks before handoff")
        if args.action == "build":
            build(folder, rojo)
        else:
            verify(folder, rojo)
    except (ValueError, OSError, subprocess.CalledProcessError, ET.ParseError) as error:
        parser.exit(1, f"DEV check failed: {error}\n")


if __name__ == "__main__":
    main()
