"""Run from repository root. Applies the optional server hooks in memory only."""
from pathlib import Path
import re
import subprocess

root = Path("live/src/ServerScriptService")
tests = Path("tests/duel")


def with_hooks(source):
    if "local voteSerial=0" in source:
        return source
    lines = source.splitlines(True)
    out = []
    cursor = 0
    for hunk in (tests / "competition.patch").read_text().split("\n@@ ")[1:]:
        header, body = hunk.split("\n", 1)
        start = int(header.split(",")[0][1:]) - 1
        out.extend(lines[cursor:start])
        cursor = start
        for line in body.splitlines():
            if line[0] != "+":
                assert lines[cursor].rstrip("\n") == line[1:], "Reconcile DuelServer hook drift"
                cursor += 1
            if line[0] != "-":
                out.append(line[1:] + "\n")
    return "".join(out + lines[cursor:])


def run(src):
    js = """
import {LuauState} from 'luau-web'
import fs from 'node:fs'
const vm = await LuauState.createAsync({print: console.log})
await vm.loadstring(fs.readFileSync(0,'utf8'),'competitive',true)()
"""
    subprocess.run(["node","--input-type=module","-e",js], input=src, text=True, check=True)


def module(name):
    return (root / ("Duel" + name + ".luau")).read_text()


run("local Rating=(function()\n"+module("Rating")+"\nend)()\nlocal Ledger=(function()\n"+module("Ledger")+"\nend)()\n"+(tests/"league.lua").read_text())

# Reuse the existing Roblox service doubles and settlement counters.
exec((tests/"series.py").read_text().split("def run(case):")[0])
fixture = "local now=1700000000\nlocal os={time=function()return now end,clock=os.clock}\n"+fixture.replace(src, with_hooks(src))
run(fixture.replace("-- CASE", (tests/"replay.lua").read_text()))

def scenario(body):
    run(fixture.replace("-- CASE",body))


scenario("""
input("join",1,true)
input("join",1,true)
step(1)
assert(packet.phase=="queue" and packet.searchWindow==50 and #packet.roster==1)
input("cancelSearch")
assert(not server:contains(p) and users[p].inLobby and not users[p].duelSearching)
input("join",1,true)
server:leave(p)
assert(not server:contains(p))
now+=1
p={UserId=1,DisplayName="Reconnected"}
users[p]={inLobby=true,match=hub}
input("join",1,true)
assert(not server:contains(p))
added(p)
input("join",1,true)
assert(server:contains(p))
local pending
task.spawn=function(fn) pending=fn end
server:input(other,"join",1,true)
step(1)
assert(packet.confirming and pending)
input("cancelSearch")
task.spawn=function(fn,...) fn(...) end
pending()
assert(not server:contains(p) and not server:contains(other))
assert(not users[p].duelSearching and not users[other].duelSearching)
assert(commits==0 and applied==0)
print("PASS duplicate join, cancel, reconnect identity, cancellation during delayed claim")
""")

scenario("""
input("join",1,true)
server:input(other,"join",1,true)
step(1)
assert(packet.phase=="draft")
server:leave(other)
assert(packet.phase=="ended" and packet.forfeit and not packet.casualRematch)
assert(packet.season.games==0 and commits==1 and applied==2)
added(other)
server:input(other,"join",1,true)
assert(not server:contains(other) and commits==1)
print("PASS draft disconnect, single forfeit, no placement credit, rejoin lock")
""")


scenario("""
input("join",1,true)
now+=120
server:input(other,"join",1,true)
step(1)
assert(not server:contains(p) and users[p].inLobby and not users[p].duelSearching)
assert(server:contains(other) and commits==0 and applied==0)
print("PASS expired search removed before pairing with new opponent")
""")
