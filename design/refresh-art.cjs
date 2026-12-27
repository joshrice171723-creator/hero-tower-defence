// Refresh the same RGBA assets that Roblox reads. Requires Node 24+.
const fs=require('node:fs'),z=require('node:zlib'),assert=require('node:assert');
const client='live/src/StarterPlayer/StarterPlayerScripts/',shared='live/src/ReplicatedStorage/Shared/';
const read=f=>fs.readFileSync(f,'utf8'),unpack=s=>z.zstdDecompressSync(Buffer.from(s,'base64'));
function write(f,b){if(fs.existsSync(f)&&fs.readFileSync(f).equals(Buffer.from(b)))return;fs.writeFileSync(f+'.tmp',b);fs.renameSync(f+'.tmp',f)}
function u(n){let b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
function chunk(k,b){const x=Buffer.concat([Buffer.from(k),b]);return Buffer.concat([u(b.length),x,u(z.crc32(x))])}
function png(w,h,rgba){
 assert.equal(w*h*4,rgba.length);const rows=[];
 for(let y=0;y<h;y++)rows.push(Buffer.from([0]),rgba.subarray(y*w*4,(y+1)*w*4));
 return Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u(w),u(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',z.deflateSync(Buffer.concat(rows),{level:2})),chunk('IEND',Buffer.alloc(0))])
}
const lib=JSON.parse(read('design/art/catalog.js').slice(14)),prior=new Map(lib.map(a=>[a[0]+a[1],a])),items=[],names={};
for(const l of read(shared+'Catalog.luau').split('\n')){
 let k=l.match(/^\s*(?:\["(\w+)"\]|(\w+))\s*=\s*\{/),n=l.match(/\bname\s*=\s*"([^"]+)"/);
 if(k&&n)names[k[1]||k[2]]=n[1]
}
function add(g,k,w,h,data){
 let p=prior.get(g+k),file=p?.[3]||g+'-'+k+'.png';
 write('design/art/'+file,png(+w,+h,unpack(data)));items.push([g,k,names[k]||k,file,+w,+h])
}
for(let [,k,w,data] of read(client+'PortraitData.luau').matchAll(/\["(\w+)"\]=\{(\d+),"([^"]+)"/g))add('Portraits',k,w,w,data);
for(let f of fs.readdirSync(client+'ShopArt').filter(f=>/^\w+\.luau$/.test(f)).sort()){
 let m=read(client+'ShopArt/'+f).match(/\{(\d+),(\d+),"([^"]+)"/);if(m)add('Shop',f.slice(0,-5),...m.slice(1))
}
add('HUD','Crown',512,464,read(client+'CrownArt.luau').split('"')[1]);
const premium={};
for(const side of ['Sun','Moon'])for(const tier of ['Pass','Legendary']){
 const mod='Premium'+side+tier,[,list,b64]=read(client+mod+'.luau').match(/return\s*\{"([^"]+)","([^"]+)"/),ids=list.split(','),raw=unpack(b64);
 assert.equal(raw.length,800*160*Math.ceil(ids.length/5)*4);
 ids.forEach((k,i)=>{
  assert(/^\w+$/.test(k));const a=Buffer.alloc(160*160*4);
  for(let y=0;y<160;y++){let at=((Math.floor(i/5)*160+y)*800+i%5*160)*4;raw.copy(a,y*640,at,at+640)}
  write('design/premium/'+k+'.png',png(160,160,a));premium[k]=mod
 })
}
assert(items.length>1);write('design/art/catalog.js','window.assets='+JSON.stringify(items));write('design/premium/sources.json',JSON.stringify(premium,null,2))
