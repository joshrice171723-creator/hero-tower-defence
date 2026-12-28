"""Load the pinned Git objects, never local install hooks or working tree scripts."""
import io
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PIN = "77e603534ff4013f4049611826ff0309d6000b15"


def bundle(repo):
    data = subprocess.check_output(["git", "-C", repo, "archive", PIN, "src", "LICENSE"])
    yield (HERE / "host.luau").read_text()
    with tarfile.open(fileobj=io.BytesIO(data)) as source:
        assert source.extractfile("LICENSE").read() == (HERE / "Fusion-LICENSE.txt").read_bytes()
        for file in source:
            if file.isfile() and file.name.endswith(".luau"):
                module = Path(file.name).relative_to("src").with_suffix("")
                if module.name == "init":
                    module = module.parent
                name = "" if module == Path(".") else module.as_posix()
                yield f'register("{name}", function(script, require)'
                yield source.extractfile(file).read().decode()
                yield "end)"
    yield "local Fusion = import(root)"
    yield 'assert(Fusion.version.major == 0 and Fusion.version.minor == 3)'
    yield "local Hud = (function()"
    yield (HERE / "Hud.luau").read_text()
    yield "end)()"
    yield "local UDim2 = {fromOffset = function(x,y) return {X=x,Y=y} end}"
    yield "Color3.fromRGB = vector.create"
    yield "Enum.Font.GothamBold = 2"
    yield "local Widget = (function()"
    yield (HERE / "Widget.luau").read_text()
    yield "end)()"
    yield (HERE / "test.luau").read_text()
    yield (HERE / "widget_test.luau").read_text()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=HERE) as temp:
        script = Path(temp) / "trial.luau"
        script.write_text("\n".join(bundle(sys.argv[1])))
        result = subprocess.run([sys.argv[2], str(script)], text=True, stdout=subprocess.PIPE, timeout=45)
        print(result.stdout, end="")
        result.check_returncode()
        (HERE / "results.tsv").write_text(result.stdout)
