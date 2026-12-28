from pathlib import Path
import subprocess

server = Path("live/src/ServerScriptService")
source = ""
for name in ("Rating", "Ledger", "Global"):
    body = (server / f"Duel{name}.luau").read_text()
    source += f"local {name}=(function()\n{body}\nend)()\n"
source += Path("tests/duel/global.lua").read_text()
js = """
import {LuauState} from 'luau-web'
import fs from 'node:fs'
const vm = await LuauState.createAsync({print: console.log})
await vm.loadstring(fs.readFileSync(0,'utf8'),'cross-server',true)()
"""
subprocess.run(["node","--input-type=module","-e",js],input=source,text=True,check=True)
