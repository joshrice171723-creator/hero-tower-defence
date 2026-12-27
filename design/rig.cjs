const fs = require('node:fs')
const assert = require('node:assert/strict')
const {execFileSync} = require('node:child_process')
const read = path => fs.readFileSync(path,'utf8')
const source = name => read('live/src/StarterPlayer/StarterPlayerScripts/'+name+'.luau')
function section(text, start, end) {
  const i = text.indexOf(start), j = text.indexOf(end,i)
  assert(i >= 0 && j > i, 'Missing game section '+start)
  return text.slice(i,j)
}
const game = [
  section(read('live/src/ReplicatedStorage/Shared/HeroTiers.luau'),'local groups=', 'local byCode'),
  section(source('Figures'),'local V,F,R,rgb','local battleScale'),
  section(source('Cast'),'local entries=', 'function Cast.profile'),
  section(source('HeroStandby'),'local Hero=', 'return Hero'),
  'local Profiles = (function() local P={}\n'+source('PremiumProfiles').slice(source('PremiumProfiles').indexOf('local motion='))+'\nend)()',
  'local Elder={}',section(source('RootElderFX'),'function Elder.chest','-- The allied source'),
  source('UnitMotion').replace(/^local (\w+)=require\(.*$/gm,(_,name)=>name==='RootElder'?'local RootElder=Elder':name==='Profiles'?'':'local '+name+'=noFX').replace(/return Motion\s*$/,'')
].join('\n')
const script = 'work/luau/preview.luau'
fs.writeFileSync(script,read('design/rig.luau').replace('-- GAME SOURCES',()=>game))
const output = execFileSync('work/luau/luau.exe',[script],{encoding:'utf8',maxBuffer:32*1024*1024,stdio:['ignore','pipe','inherit']})
const rigs = {}
let rig, frames
for (const line of output.trim().split(/\r?\n/)) {
  const [type,key,...data] = line.split('\t')
  const numbers = values => values.map(value=>{
    assert(Number.isFinite(Number(value)),line)
    return +Number(value).toFixed(5)
  })
  switch(type) {
    case 'hero':
      rig = rigs[key] = {parts:[],pivots:{},clips:{},durations:{}}
      break
    case 'part': {
      const [shape,...rest] = data
      const values = numbers(rest)
      rig.parts.push({joint:key,shape,size:values.slice(0,3),color:values.slice(3,6),matrix:values.slice(6)})
      break
    }
    case 'pivot': rig.pivots[key] = numbers(data); break
    case 'clip':
      rig.durations[key] = Number(data[0])/24
      frames = rig.clips[key] = Array.from({length:Number(data[0])},()=>({}))
      break
    case 'pose': frames[key][data[0]] = numbers(data.slice(1)); break
    default: throw Error(line)
  }
}
assert(Object.keys(rigs).length)
for (const [id,r] of Object.entries(rigs)) {
  assert.equal(Object.keys(r.pivots).length,6)
  assert(r.parts.length && r.parts.every(p=>r.pivots[p.joint] && p.matrix.length===16))
  for (const name of ['Idle','Run','Attack','Cast']) {
    const clip = r.clips[name]
    assert(clip.every(f=>Object.keys(r.pivots).every(k=>f[k]?.length===16)),id+name)
    assert(clip.some(f=>JSON.stringify(f)!==JSON.stringify(clip[0])),id+name)
  }
}
fs.writeFileSync('design/rigs.js','window.rigs='+JSON.stringify(rigs)+';\n')
console.log('Verified all hero motion clips')
