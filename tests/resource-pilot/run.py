"""Run a paired fault-injection trial in a disposable snapshot."""
import json
import platform
import shutil
import statistics
import subprocess
import tempfile
import time
from pathlib import Path

from checks import BASE, BINARIES, Rejected, baseline, build_checked, digest, verify
from testez import HERE, render

REPO = HERE.parents[1]
TRIAL = REPO / ".git/trial"
COMBAT = Path("live/src/ReplicatedStorage/Shared/CombatMath.luau")
RATING = Path("live/src/ServerScriptService/DuelRating.luau")
PROJECT = Path("live/default.project.json")


def timed(action, *args):
    start = time.perf_counter_ns()
    outcome = "accepted"
    try:
        action(*args)
    except Rejected as failure:
        outcome = str(failure)
    return outcome, round((time.perf_counter_ns() - start) / 1e6, 3)


def inject(root, case):
    if case == "interval":
        replace_once(root / COMBAT, "math.max(.1,", "math.max(.01,")
    elif case == "expiry":
        replace_once(root / RATING, ">= 3600", "> 3600")
    elif case in ("omission", "swap"):
        project = json.loads((root / PROJECT).read_text())
        shared = project["tree"]["ReplicatedStorage"]["Shared"]
        if case == "omission":
            del shared["CombatMath"]
        else:
            shared["CombatMath"], shared["Circles"] = shared["Circles"], shared["CombatMath"]
        (root / PROJECT).write_text(json.dumps(project))
    elif case in ("stale", "rebuilt"):
        with (root / COMBAT).open("a") as file:
            file.write("\n-- synthetic edit\n")
    elif case == "tampered":
        replace_once(root / "Test.rbxlx", "function CombatMath.armorFactor(armor)",
                     "function CombatMath.armorFactor(arm0r)")
    elif case == "wrong base":
        replace_once(root / "receipt.json", BASE, "0" * 40)


def replace_once(path, old, new):
    source = path.read_bytes()
    if source.count(old.encode()) != 1:
        raise ValueError(f"Unexpected fixture source in {path}")
    path.write_bytes(source.replace(old.encode(), new.encode()))


def trial(root):
    if subprocess.check_output(["git", "rev-parse", "HEAD:live"], cwd=REPO) != \
            subprocess.check_output(["git", "rev-parse", BASE + ":live"], cwd=REPO):
        raise ValueError("Wrong DEV tree")
    if subprocess.check_output(["git", "status", "--porcelain", "--untracked-files=all",
                                "--", "live"], cwd=REPO):
        raise ValueError("Use a clean checkout")
    for name, expected in BINARIES.items():
        if digest(Path(shutil.which(name))) != expected:
            raise ValueError(f"Wrong {name} binary")
    tracked = subprocess.check_output(["git", "ls-files", "-z", "live"], cwd=REPO, text=True)
    for file in tracked.rstrip("\0").split("\0"):
        (root / file).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(REPO / file, root / file)
    (root / "runner.luau").write_text(render(TRIAL / "testez"))
    shutil.copyfile(HERE / "regression.spec.luau", root / "regression.spec.luau")
    backup = root / "clean"
    backup.mkdir()
    output = {"python": platform.python_version(), "machine": platform.machine(), "cases": {}}

    def compare(case, fresh, expected, repeats=1):
        for relative in (COMBAT, RATING, PROJECT):
            shutil.copyfile(REPO / relative, root / relative)
        if not fresh:
            for file in backup.iterdir():
                shutil.copyfile(file, root / file.name)
        inject(root, case)
        simple, checked, outputs = [], [], []
        for index in range(repeats):
            methods = [(baseline, (root, fresh), simple, "accepted"),
                       (build_checked if fresh else verify, (root,), checked, expected)]
            if index % 2:
                methods.reverse()
            for method, args, samples, target in methods:
                result, ms = timed(method, *args)
                samples.append(ms)
                if result != target:
                    raise RuntimeError(f"{case} {method.__name__}: expected {target}, got {result}")
                if case == "clean":
                    outputs.append(digest(root / "Test.rbxlx"))
                if method is build_checked and result == "spec":
                    report = (root / "test.txt").read_text()
                    expected_name = {"interval": "enforces the minimum attack interval",
                                     "expiry": "rejects an operation aged 3600 seconds"}[case]
                    if "7 passed, 1 failed, 0 skipped" not in report or "[-] " + expected_name not in report:
                        raise RuntimeError(report)
                if method is build_checked and expected != "accepted" and (root / "receipt.json").exists():
                    raise RuntimeError("Receipt survived a failed build")
        row = {"baseline": "accepted", "checked": expected, "fresh": fresh,
               "baseline_ms": simple, "checked_ms": checked}
        if outputs:
            row["distinct_place_hashes"] = len(set(outputs))
            if len(set(outputs)) != 1:
                raise RuntimeError("Clean builds differ")
        output["cases"][case] = row
        print(case, expected, statistics.median(simple), statistics.median(checked), flush=True)

    compare("clean", True, "accepted", 5)
    verify(root)
    output["receipt"] = json.loads((root / "receipt.json").read_text())
    output["suite"] = (root / "test.txt").read_text()
    output["scripts"] = len(list((root / "live/src").rglob("*.luau")))
    for file in ("Test.rbxlx", "receipt.json", "map.json"):
        shutil.copyfile(root / file, backup / file)
    for case, outcome in [("interval", "spec"), ("expiry", "spec"), ("omission", "mapping"),
                          ("swap", "mapping"), ("rebuilt", "accepted")]:
        compare(case, True, outcome)
    compare("unchanged", False, "accepted", 5)
    compare("stale", False, "input_sha256")
    compare("tampered", False, "artifact_sha256")
    compare("wrong base", False, "base")
    (TRIAL / "results.json").write_text(json.dumps(output, indent=2) + "\n")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=TRIAL) as scratch:
        trial(Path(scratch))
