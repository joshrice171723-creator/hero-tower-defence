"""Run from the new round2 folder. No modification to the parent harness."""
import argparse
import csv
from collections import defaultdict
import io
import math
from pathlib import Path
from statistics import mean
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT.parent))
import run

parser = argparse.ArgumentParser()
parser.add_argument("--luau", default="luau")
parser.add_argument("--offline", type=Path)
args = parser.parse_args()
src = run.assemble(run.read_sources(args.offline))
prior = (ROOT.parent/"trial.luau").read_text()
assert src.endswith(prior)
with tempfile.TemporaryDirectory(dir=ROOT) as folder:
    path = Path(folder)/"replay.luau"
    path.write_text(src.removesuffix(prior) + (ROOT/"compare.luau").read_text())
    trace = subprocess.check_output([args.luau, str(path)], text=True, timeout=30)
(ROOT/"trace.csv").write_text(trace)
groups = defaultdict(list)
samples = defaultdict(dict)
for row in csv.DictReader(io.StringIO(trace)):
    if row["mode"] == "visual":
        samples[row["code"],row["step"]][row["arm"]] = (float(row["x"]),float(row["y"]))
    if row["event"] != "-":
        groups[row["mode"],row["arm"]].append(row)
for (case,arm),rows in groups.items():
    good = [r for r in rows if r["event"]==r["truth"]]
    errors = [1000*abs(float(r["contact_s"])-float(r["true_s"])) for r in good]
    print(f"{case:8} {arm:6} {len(good)}/{len(rows)} correct   matched MAE {mean(errors):.4f} ms   max {max(errors):.4f} ms   {sum(int(r['queries']) for r in rows)} queries")
    assert len(rows)==(2 if case=="visual" else 48)
    if case=="moving" and arm=="fast":
        for r in rows[:6]:
            print("  ", r["index"],r["event"],r["contact_s"],r["true_s"])
delta=max(math.dist(s["native"],s["fast"]) for s in samples.values())
assert len(samples)==48 and delta<1e-7
print(f"Visual gap across {len(samples)} tick pairs <= 0.0000001 studs")
print("All FastCast2 collision samples match a native end-pose control within 0.0000001 studs.")
with (ROOT/"contacts.csv").open("w", newline="") as file:
    writer = csv.DictWriter(file, fieldnames=list(row), lineterminator="\n")
    writer.writeheader()
    for rows in groups.values():
        writer.writerows(rows)
