"""Build the offline Luau fixture from reviewed, pinned sources. No network."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
DEV = "982e2757b519d6e764e13beb14e3a7f09d0985ac"


def verified(raw, expected):
    if hashlib.sha256(raw).hexdigest() != expected:
        raise ValueError("Source digest differs from the reviewed code")
    return raw.decode()


def server_source(name, digest):
    path = f"live/src/ServerScriptService/{name}.luau"
    raw = subprocess.check_output(["git", "show", f"{DEV}:{path}"], cwd=HERE)
    return verified(raw, digest)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile_store", type=Path)
    parser.add_argument("--luau", default="luau")
    args = parser.parse_args()
    upstream = verified(args.profile_store.read_bytes(),
                        "ad43737203688b8e88cab34ebe8c483000c157e53bfb41e35f1b49ee89d0c95f")
    wallet = server_source("RepickWallet",
                           "1b45039c4cd6f1a476fdb4a86ccf66531db4dd7bc48c92e554be81e6846a2c4b")
    duel = server_source("DuelServer",
                         "ca241a8da8323f24c6274f71a0e80649ffa5464a3253abc4cc455e27eda495cd")
    preset = duel[duel.index("local function validRow(row)"):duel.index("local profiles,editors=")]
    fixture = (HERE / "fixture.luau").read_text()
    for name, source in [("PROFILESTORE", upstream), ("WALLET", wallet), ("PRESET", preset)]:
        marker = "-- INSERT " + name
        assert fixture.count(marker) == 1
        fixture = fixture.replace(marker, source + "\n")
    with tempfile.TemporaryDirectory(dir=HERE) as directory:
        entry = Path(directory) / "trial.luau"
        entry.write_text(fixture + (HERE / "cases.luau").read_text())
        subprocess.run([args.luau, str(entry)], timeout=10, check=True)


if __name__ == "__main__":
    main()
