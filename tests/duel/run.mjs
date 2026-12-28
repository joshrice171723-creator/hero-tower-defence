import {LuauState} from 'luau-web'
import fs from 'node:fs'
let l=await LuauState.createAsync({print:console.log})
for(let file of process.argv.slice(2)){
let f=l.loadstring(fs.readFileSync(file,'utf8'),file,true)
if(file.startsWith('tests/duel/')) await f()
}
