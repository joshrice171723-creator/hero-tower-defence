import fs from 'node:fs'
import {LuauState} from 'luau-web'
const read = path => fs.readFileSync(path, 'utf8')
const client = '../../live/src/StarterPlayer/StarterPlayerScripts/'
const moduleSource = (name, file) => 'local '+name+' = (function()\n'+read(file)+'\nend)()\n'
const state = await LuauState.createAsync()
try {
  const field = read(client + 'Field.client.luau')
  state.loadstring(field, 'Field.client', true)
  const gate = field.slice(field.indexOf('    if follow and not choosing and not armed then\n        local nudge'), field.indexOf('    cam.Focus=CFrame.new(center)'))
  if (!gate.includes('Pulse.offset(renderTime)')) throw Error('Check Field gate')
  const source = [
    read('fixture.luau'),
    moduleSource('Pulse',client+'CombatPulse.luau'),
    'local function fieldOffset(renderTime, follow, choosing, armed)\nlocal cam={CFrame=CFrame.new()}\n'+gate+'\nreturn cam.CFrame.X end',
    moduleSource('Impulse','Impulse.luau'),
    moduleSource('InstanceModule','upstream/CameraShakeInstance.lua'),
    'script.CameraShakeInstance=InstanceModule; local function require(value) return value end',
    moduleSource('Presets','upstream/CameraShakePresets.lua'),
    'script.CameraShakePresets=Presets',
    moduleSource('Shaker','upstream/init.lua'),
    read('cases.luau')
  ].join('\n')
  const run = async () => (await state.loadstring(source,'pilot',true)()).join('|')
  const result = await run()
  if (result !== await run()) throw Error('Replay differed')
  const [sweep,csv] = result.split('|')
  fs.writeFileSync('phases.csv', sweep)
  for (const shots of [1,32]) {
    const peaks = sweep.trim().split('\n').slice(1).map(s=>s.split(',').map(Number))
      .filter(r=>r[1]===shots).map(r=>r[2]).sort((a,b)=>a-b)
    console.log(shots,'shots, 128 phases, median / max (studs) / count > 0.10',
      (peaks[63]+peaks[64])/2,peaks.at(-1),peaks.filter(x=>x>.10).length)
  }
  fs.writeFileSync('traces.csv', csv)
  fs.writeFileSync('Frostgate-camera.html', read('template.html').replace('MEASURED_TRACES',csv))
  console.log('PASS identical replay across two independent runs')
  const rows = csv.trim().split('\n').slice(1).map(s=>s.split(','))
  const summary = ['scenario,method,peak_studs,max_step_studs,last_nonzero_ms']
  for (const name of new Set(rows.map(r=>r[0]))) {
    const data = rows.filter(r=>r[0]===name)
    for (const [i,method] of ['DEV','Shaker','Impulse'].entries()) {
      const values = data.map(r=>Number(r[2+i]))
      const peak = Math.max(...values.map(Math.abs))
      const step = Math.max(...values.map((x,j)=>Math.abs(x-(values[j-1]??0))))
      const last = data[values.findLastIndex(x=>x!==0)]?.[1] ?? 'none'
      summary.push([name,method,peak.toFixed(6),step.toFixed(6),last].join(','))
    }
  }
  console.log(summary.join('\n'))
  fs.writeFileSync('metrics.csv', summary.join('\n')+'\n')
} finally { state.destroy() }
