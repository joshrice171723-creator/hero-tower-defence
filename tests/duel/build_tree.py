"""Run at repo root with Rojo on PATH. Always build into an empty directory."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET

project = Path("live/default.project.json")
scripts = ("StarterPlayer", "StarterPlayerScripts")
sibling = re.compile(
    r"""\brequire\s*\(\s*script\.Parent(?:\.([A-Za-z_]\w*)|:WaitForChild\s*\(\s*["']([^"']+)["'])"""
)


def check_sources(tree, sources):
    mapped = {}

    def visit(node, path):
        if "$path" in node:
            mapped[path] = node["$path"]
        for name, child in node.items():
            if not name.startswith("$") and isinstance(child, dict):
                visit(child, path + (name,))

    visit(tree, ())
    missing = sorted(set(sources) - set(mapped.values()))
    if missing:
        raise ValueError(f"Unmapped source files {missing}")
    required = {scripts + ("DuelQuill",)}
    for path, filename in mapped.items():
        for direct, waited in sibling.findall(sources[filename]):
            required.add(path[:-1] + (direct or waited,))
    for path in sorted(required):
        filename = mapped.get(path, "")
        if not filename.endswith(".luau") or filename.endswith((".client.luau", ".server.luau")):
            raise ValueError(f"Missing sibling ModuleScript {'/'.join(path)}")
    print(f"PASS {len(mapped)} mappings and {len(required)} sibling modules")
    return mapped


def check_place(root, mapped, sources):
    found = {}

    def visit(parent, path):
        for item in parent.findall("Item"):
            key = path + (item.findtext("Properties/*[@name='Name']", ""),)
            if key in mapped:
                if key in found:
                    raise ValueError(f"Duplicate script {key}")
                found[key] = item
            visit(item, key)

    visit(root, ())
    for path, filename in mapped.items():
        kind = ("LocalScript" if filename.endswith(".client.luau") else
                "Script" if filename.endswith(".server.luau") else "ModuleScript")
        item = found.get(path)
        if item is None or item.get("class") != kind:
            raise ValueError(f"Expected {kind} at {'/'.join(path)}")
        code = item.findtext("Properties/*[@name='Source']")
        if code != sources[filename]:
            raise ValueError(f"Built source differs at {'/'.join(path)}")
    print(f"PASS {len(found)} built scripts including DuelClient and DuelQuill siblings")


def main():
    sources = {p.relative_to(project.parent).as_posix(): p.read_text(encoding="utf-8")
               for p in (project.parent / "src").rglob("*.luau")}
    mapped = check_sources(json.loads(project.read_text(encoding="utf-8"))["tree"], sources)
    with tempfile.TemporaryDirectory() as folder:
        place = Path(folder) / "clean.rbxlx"
        subprocess.run([os.environ.get("ROJO", "rojo"), "build", project, "-o", place], check=True)
        check_place(ET.parse(place).getroot(), mapped, sources)
        print("Place SHA256", hashlib.sha256(place.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
