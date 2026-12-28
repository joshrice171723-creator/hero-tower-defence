import {LuauState} from 'luau-web'
import {readFileSync} from 'node:fs'
const read = name => readFileSync(new URL(name,import.meta.url),'utf8')
const vm = await LuauState.createAsync({print: console.log})
await vm.loadstring(read('pool.lua').replace('-- BODY',()=>read('ArgentRift.luau')),'pool',true)()
vm.destroy()
