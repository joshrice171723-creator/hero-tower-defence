const {chromium}=require('playwright'),assert=require('node:assert/strict'),{pathToFileURL}=require('node:url');
(async()=>{const b=await chromium.launch({executablePath:process.env.BROWSER_EXE,args:['--enable-unsafe-swiftshader']});try{
const p=await b.newPage({viewport:{width:1220,height:820}}),errors=[];
p.on('pageerror',e=>{console.log(e.message);errors.push(e.message)});await p.goto(process.argv[2]||pathToFileURL(__dirname+'/index.html').href);
await p.fill('input','Emoo');await p.locator('.tile').first().click();
await p.waitForFunction(()=>document.querySelectorAll('dialog canvas[data-ready]').length===2,null,{timeout:12000});
await p.waitForTimeout(350);await p.screenshot({path:'work/profile.jpg',quality:85});
for(let a of ['Run','Attack','Cast']){await p.selectOption('dialog select',a);await p.waitForTimeout(150)}
await p.getByText('Pause',{exact:true}).click();let snap=()=>p.evaluate(()=>[...document.querySelectorAll('dialog canvas')].map(c=>c.toDataURL()));await p.waitForTimeout(150);
let before=await snap();await p.locator('dialog canvas').first().press('ArrowLeft');await p.waitForTimeout(350);let after=await snap();assert(before.every((v,i)=>v!==after[i]&&v.length>4000));
await p.setViewportSize({width:390,height:844});await p.waitForTimeout(150);assert(await p.evaluate(()=>document.querySelector('dialog').scrollWidth<=innerWidth));
assert.deepEqual(errors,[]);console.log('Synchronized models and controls passed')}finally{await b.close()}})().catch(e=>{console.error(e);process.exitCode=1})
