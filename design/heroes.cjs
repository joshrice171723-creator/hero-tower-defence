// Build offline hero profiles from the live Rojo project. No network requests.
const fs=require('node:fs'),z=require('node:zlib'),path=require('node:path'),assert=require('node:assert');
process.chdir(path.resolve(__dirname,'..'));
const root='live/src/StarterPlayer/StarterPlayerScripts/',shared='live/src/ReplicatedStorage/Shared/';
const lua=(n,p=root)=>fs.readFileSync(p+n+'.luau','utf8'),rows={},meta={},sources={},spells={},units={},heroes={};
function write(p,s){if(fs.existsSync(p)&&fs.readFileSync(p,'utf8')===s)return;fs.writeFileSync(p+'.tmp',s);fs.renameSync(p+'.tmp',p)}
for(let [i,m] of [...lua('HeroTiers',shared).matchAll(/(Free|Pass|Legendary)=\{([^}]+)\}/g)].entries())
 for(const [,key] of m[2].matchAll(/"(\w+)"/g))meta[key]=[i<3?'Sun':'Moon',m[1]==='Pass'?'Battle Pass':m[1]];
const w=Object.fromEntries([...lua('VertexCounts').matchAll(/\["([^"]+)"\]\s*=\s*(\d+)/g)].map(m=>[m[1],+m[2]]));
for(const [,id,name,target,description] of lua('SpellBook',shared).matchAll(/^spell\("(\w+)","([^"]*)","([^"]*)","((?:[^"\\]|\\.)*)"/gm))spells[id]={id,name,description:description.replace(/\\"/g,'"'),src:'../'+shared+'SpellBook.luau'};
for(let l of lua('Catalog',shared).split('\n')){let id=l.match(/^\s*(\w+) = \{/)?.[1];if(meta[id]&&l.includes('hero=true'))units[id]=l}
for(let file of fs.readdirSync(root).filter(f=>/^((CastData\d*|ArmyData|PilotData)\.luau)$/.test(f))){
 for(let l of fs.readFileSync(root+file,'utf8').split('\n')){
 let name=l.match(/^(?:\["([^"]+)"\]|(\w+))=\{/)?.slice(1).find(Boolean);if(!name||!l.includes('chunks='))continue;
 let data=l.split('chunks={')[1].split('}')[0].replace(/["\s,]/g,'');
 rows[name]={data,file,raw:l.slice(0,l.indexOf('chunks='))};
 }}
const related={};
for(let file of fs.readdirSync(root).filter(f=>f.endsWith('.luau')&&fs.statSync(root+f).size<450000)){
 const s=fs.readFileSync(root+file,'utf8');
 if(/FX|Motion|Aura|Profile|Standby|Gallery|Figures|Cast\.|Rig|Anim|Bowstring|Ability/.test(file))
 related[file]=s;
}
fs.mkdirSync('design/models',{recursive:true});
function decode(r){return z.zstdDecompressSync(Buffer.from(r.data,'base64'))}
for(const [id,[team,tier]] of Object.entries(meta)){
 const u=units[id],name=u.match(/\bname="([^"]+)"/)[1],parts=[],textures={},assets=[],seen=new Set();
 function link(type,f,base=root){let p='../'+base+f;if(!seen.has(p)&&fs.existsSync(p.slice(3))){seen.add(p);assets.push({type,title:f,path:p})}}
 for(let f of ['Catalog','SpellBook','HeroTiers'])link('Game data',f+'.luau',shared);
 for(let f of ['HeroStandby','Figures','Cast','UnitMotion','HeroAbilityFX','PortraitData'])link('Shared',f+'.luau');
 for(let [f,s] of Object.entries(related))if(new RegExp('\\b'+id+'\\b').test(s)||f.includes(id))link('Hero reference',f);
 if(tier!=='Free')link('Illustration','Premium'+team+(tier==='Battle Pass'?'Pass':tier)+'.luau');
 let tris=0,vertices=0;
 for(const [key,r] of Object.entries(rows)){
 if(!key.startsWith(id+'_')||!r.raw.includes('triangles='))continue;
 const num=k=>+r.raw.match(new RegExp(k+'=(\\d+)'))[1],vec=k=>r.raw.match(new RegExp(k+'=\\{([^}]+)'))[1].split(',').map(Number),
 texture=r.raw.match(/texture="([^"]+)"/)[1],v=num('vertices'),n=num('triangles'),buf=decode(r);
 assert.equal(buf.length,v*12+n*18,key);
 if(!textures[texture]){const tr=rows[texture],pixels=decode(tr),width=+tr.raw.match(/width=(\d+)/)[1];assert.equal(pixels.length,width*width*4); textures[texture]={width,rgba:pixels.toString('base64')};link('Texture',tr.file)}
 for(let j=v*12;j<buf.length;j+=6){let ix=buf.readUInt16LE(j);assert(ix>=1&&ix<=v,key)}
 parts.push({joint:key.slice(5),origin:vec('origin'),pivot:vec('pivot'),texture,v,data:buf.toString('base64')});
 tris+=n;vertices+=w[key]||v;link('Model',r.file)
 }
 const ids=[...new Set([...u.matchAll(/(?:skills|abilities)=\{([^}]+)\}/g)].flatMap(m=>[...m[1].matchAll(/"(\w+)"/g)].map(x=>x[1])).filter(k=>k!=='AInv'))];
 if(!parts.length)console.warn('No detailed mesh',id);
 const url='models/'+id+'.js';
 write('design/'+url,'window.heroMesh("'+id+'",'+JSON.stringify({textures,parts})+');');
 heroes[id]={name,team,tier,stats:{Triangles:tris,'Counted vertices':vertices,'Mesh slots':parts.length,'Budget points':Math.round(tris+.4*vertices),Range:u.match(/\brange=([\d.]+)/)?.[1]||'—',Speed:u.match(/\bspeed=([\d.]+)/)?.[1]||'—'},assets,abilities:ids.map(k=>spells[k]||{id:k,name:k,description:'Referenced by the hero. No spell description in this catalog.',src:'../'+shared+'Catalog.luau'}),models:[...(parts.length?[{label:'Detailed mesh',url}]:[]),{label:'Fallback model',url:'../'+root+'HeroStandby.luau'}],animations:['Idle','Run','Attack','Cast']}
}
write('design/heroes.js','window.heroData='+JSON.stringify(heroes)+';');
console.log(Object.keys(heroes).length,'heroes',Object.keys(spells).length,'spells',Object.values(heroes).reduce((a,h)=>a+h.stats.Triangles,0),'triangles');
