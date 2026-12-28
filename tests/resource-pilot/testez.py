"""Wrap exact TestEZ source in memory. Never run upstream setup scripts."""
from pathlib import Path
from subprocess import check_output

HERE = Path(__file__).resolve().parent
TESTEZ = "6c424186fde426c53541c0c848aa76f2da2bc22c"


def render(checkout):
    def git(*args):
        return check_output(["git", "-C", checkout, *args], text=True)

    if git("rev-parse", "HEAD").strip() != TESTEZ:
        raise ValueError("Expected TestEZ v0.4.2")
    factories = []
    for path in git("ls-tree", "-r", "--name-only", TESTEZ, "src").splitlines():
        if path in ("src/init.lua", "src/Reporters/TeamCityReporter.lua",
                    "src/Reporters/TextReporterQuiet.lua"):
            continue
        parent = "packageRoot.Reporters" if "/Reporters/" in path else "packageRoot"
        body = git("show", f"{TESTEZ}:{path}")
        factories.append(f'module({parent}, "{Path(path).stem}", function(script)\n{body}\nend)')
    return (HERE / "bridge.luau").read_text().replace("-- TESTEZ_FACTORIES", "\n".join(factories))
