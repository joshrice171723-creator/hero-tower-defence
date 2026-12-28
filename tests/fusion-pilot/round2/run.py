"""Run with python3 -B run.py /path/to/Fusion /path/to/luau"""
from pathlib import Path
from importlib.util import module_from_spec, spec_from_file_location
import subprocess
import sys
import tempfile

here=Path(__file__).resolve().parent
spec=spec_from_file_location("pilot",here.parent/"run.py")
pilot=module_from_spec(spec)
spec.loader.exec_module(pilot)
# Keep the original loader, exact upstream entry point and both original modules.
# Replace the two round-one test files in the in-memory bundle only.
parts=list(pilot.bundle(sys.argv[1]))
assert parts[-2:]==[(here.parent/name).read_text() for name in ("test.luau","widget_test.luau")]
with tempfile.TemporaryDirectory(dir=here) as temp:
    trial=Path(temp)/"replay.luau"
    trial.write_text("\n".join(parts[:-2]+[(here/"compare.luau").read_text()]))
    data=subprocess.check_output([sys.argv[2],str(trial)],text=True,timeout=45)
    (here/"stream.tsv").write_text(data)
