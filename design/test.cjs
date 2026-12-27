const {chromium}=require('playwright'),assert=require('node:assert/strict'),{pathToFileURL}=require('node:url');
(async()=>{const b=await chromium.launch({executablePath:process.env.BROWSER_EXE});try{
const p=await b.newPage({viewport:{width:1200,height:740}}),errors=[];
p.on('pageerror',e=>errors.push(e.message));await p.goto(pathToFileURL(__dirname+'/index.html').href);
assert.equal(await p.locator('.tile').count(),50);
await p.selectOption('select','Moon');assert.equal(await p.locator('.tile').count(),25);
await p.fill('input','Emoo');await p.locator('.tile').first().click();assert.match(await p.innerText('dialog'),/Comet Archer/);await p.keyboard.press('Escape');
await p.click('[data-g=Illustrations]');assert.equal(await p.locator('.tile').count(),30);
await p.selectOption('select','Pass');assert.equal(await p.locator('.tile').count(),20);
await p.selectOption('select','Legendary');assert.equal(await p.locator('.tile').count(),10);
await p.locator('.tile').first().click();await p.getByText('View standard portrait').click();await p.getByText('View illustration').click();await p.keyboard.press('Escape');
await p.click('[data-g=HUD]');assert.equal(await p.locator('.tile').count(),21);
await p.click('[data-g=All]');await p.evaluate(()=>Promise.all(Array.from(document.images,i=>i.decode())));await p.click('[data-g=Heroes]');
await p.screenshot({path:'work/gallery-check.jpg',quality:75});await p.setViewportSize({width:390,height:844});
for(let t of ['Heroes','HUD','Modules','Screens','Shop','Colors']){await p.click('[data-g='+t+']');assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),t)}
assert.deepEqual(errors,[]);console.log('Gallery OK')}finally{await b.close()}})().catch(e=>{console.error(e);process.exitCode=1})
