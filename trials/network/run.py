"""Offline Luau runner. Only load reviewed source at the recorded revisions."""
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import os
import subprocess

root = Path(__file__).resolve().parent
src = root.parents[1] / 'live/src'


def checked(path, expected):
    text = path.read_text(encoding='utf-8')
    if sha256(text.encode()).hexdigest() != expected:
        raise ValueError(f'Unexpected source at {path}. Check the pinned revision.')
    return text


frame = checked(src / 'ReplicatedStorage/Shared/Frame.luau',
                'b1afbbe683a892f06b46739e7f09d7a29bd7b336fa1ddb8e02a633c2e8ebcec0')
main = checked(src / 'ServerScriptService/Main.server.luau',
               '773e20c7b313e1a74b68de55229be6f394a1ff80d4ba909c6ac24f98fb8ca7e3')
client = checked(root / 'gen/Client.luau',
                 '569276a2fedd5d3a582fca9a8497f2b80aac02fe6872152259fc96614dad00c8')
server = checked(root / 'gen/Server.luau',
                 '886d4b84424f08eb12500c18013600c3eb8c7fc5710c0332b6d9925c32bbee6f')

# Only the pure number predicate and token bucket from Main. Never start the game.
lines = main.splitlines()
source = '\n'.join([
    'local Frame = (function()', frame, 'end)()',
    lines[133], 'local function spend(limit, now)', *lines[258:262],
    'return true end',
    'local function makeServer(game, _G, CFrame)', server, 'end',
    'local function makeClient(game, _G, CFrame)', client, 'end',
    (root / 'trial.luau').read_text(encoding='utf-8'),
])
with TemporaryDirectory(dir=root) as folder:
    script = Path(folder) / 'offline.luau'
    script.write_text(source, encoding='utf-8')
    subprocess.run([os.environ.get('LUAU', 'luau'), str(script)], check=True)
