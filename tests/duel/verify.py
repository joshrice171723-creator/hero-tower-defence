"""Run from the repository root with Rojo on PATH after installing luau-web 1.5.1 under tests/duel."""
from pathlib import Path
from subprocess import run
import sys
root = Path('tests/duel')
run([sys.executable,'-X','utf8',root/'build_tree.py'],check=True)
scripts = sorted(str(p) for p in Path('live/src').rglob('*.luau') if p.name in {
    'DuelClient.luau','DuelDraft.luau','DuelMap.luau','DuelServer.luau',
    'DuelCadence.luau','SocialHub.luau','Main.server.luau','Meridian.luau','Engine.luau','Spells.luau','DuelQuill.luau','DuelSFX.luau',
})
assert len(scripts) == 12
run(['node',root/'run.mjs',*scripts],check=True)
print('PASS compiled 12 changed Luau scripts',flush=True)
for name in ['sound','secondary','parity','motionRepair','handoff','hud','pair','touch','tag','search','walk','searchUI','friendly','exit','menu']:
    run([sys.executable,'-X','utf8',root/(name+'.py')],check=True)
run(['node',root/'check.mjs'],check=True)
