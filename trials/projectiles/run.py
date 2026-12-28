"""Build a temporary Luau harness from reviewed, hash-locked sources."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import tempfile
import urllib.request

HERE = Path(__file__).resolve().parent
DEV = "982e2757b519d6e764e13beb14e3a7f09d0985ac"
FAST = "ba6c23024e0541cc3523b40bd99d44c607f2595c"
BLOBS = {
    "live/src/ServerScriptService/Engine.luau": "fba818ba969886e0fccd227b7111fd147705bcd1",
    "live/src/StarterPlayer/StarterPlayerScripts/TowerSpellFX.luau": "21ecce62db4c6eb6561470fdde4ae465e230f096",
    "live/src/StarterPlayer/StarterPlayerScripts/TowerSpellProfiles.luau": "23f538567c984dbc98f98b17d8fd2cb68e730515",
    "src/init.luau": "22f3f8ed309c5a6aa83cebe45142517167fa0f54",
    "src/BaseCastSerial.luau": "431556d7ca74acfa898c76d03eb4834324470613",
    "src/SerialSimulation.luau": "f8b74dc84e62b8899e58db9a709a71b33f45a480",
    "src/DefaultConfigs.luau": "8657bb190b3cc7c999b49a00466085dc9d3e505e",
    "src/Config.luau": "35524a084ce1797076411ab4950a5c947627cbd7",
    "src/FastCastEnums.luau": "6bb04785b84dd6e766bcefdf84c5c2eb03c54108",
    "src/ActiveCast.luau": "21bded75b2aa1e2675653e3d5f00e02ef3cbc5ce"
}

def read_sources(folder):
    sources = {}
    for path, sha in BLOBS.items():
        if folder:
            data = (folder / path).read_bytes()
        elif path.startswith("src/"):
            url = f"https://raw.githubusercontent.com/weenachuangkud/FastCast2/{FAST}/{path}"
            with urllib.request.urlopen(url, timeout=20) as response:
                data = response.read()
        else:
            data = subprocess.check_output(["git", "show", f"{DEV}:{path}"], cwd=HERE)
        if hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest() != sha:
            raise ValueError(f"Unreviewed source for {path}")
        sources[Path(path).stem] = data.decode()
    return sources

def assemble(src):
    def lines(name, start, end):
        return "\n".join(src[name].splitlines()[start-1:end])

    chunks = [(HERE / "mock.luau").read_text()]
    for name in ("FastCastEnums", "Config", "DefaultConfigs", "ActiveCast",
                 "SerialSimulation", "BaseCastSerial", "init", "TowerSpellProfiles"):
        chunks.append(f"modules.{name} = (function()\n{src[name]}\nend)()")
    dev = (HERE / "dev.luau").read_text()
    for start, end in [(63,63), (115,115), (342,396), (589,591)]:
        dev = dev.replace(f"-- ENGINE {start}", lines("Engine", start, end))
    for start, end in [(108,120), (159,187), (281,335), (387,452)]:
        dev = dev.replace(f"-- FX {start}", lines("TowerSpellFX", start, end))
    chunks.extend([dev, (HERE / "trial.luau").read_text()])
    return "\n".join(chunks)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--luau", default="luau")
    parser.add_argument("--offline", type=Path, help="Root with the locked src/ and live/ files")
    args = parser.parse_args()
    source = assemble(read_sources(args.offline))
    with tempfile.TemporaryDirectory(dir=HERE) as folder:
        path = Path(folder) / "trial.luau"
        path.write_text(source)
        subprocess.run([args.luau, str(path)], check=True, timeout=30)
