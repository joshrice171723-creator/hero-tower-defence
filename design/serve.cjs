// Local library only. Serve gallery, references and readable game sources.
const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),{execFileSync}=require('node:child_process');
process.chdir(path.join(__dirname,'..'));
const addr='127.0.0.1',port=49381,root=process.cwd(),py=process.env.HTD_PYTHON||'python';
const run=(cmd,args)=>execFileSync(cmd,args,{windowsHide:true,stdio:'inherit'});
let version=Date.now(),error='',timer;
function refresh(){
 try{
  for(let f of ['heroes','rig','refresh-art'])run(process.execPath,['design/'+f+'.cjs']);
  run(py,['design/index.py']);version=Date.now();error='';console.log('Updated',version)
 }catch(e){error='Source update failed. Check work/library.err.';console.error(e.message)}
}
if(process.argv.includes('--build')){refresh();process.exit(error?1:0)}
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css','.png':'image/png','.jpg':'image/jpeg','.luau':'text/plain','.json':'application/json'};
const app=http.createServer((req,res)=>{
 res.setHeader('Cache-Control','no-store');res.setHeader('X-Content-Type-Options','nosniff');
 function abort(n){res.writeHead(n);res.end()}
 if(req.headers.host!==addr+':'+port||!['GET','HEAD'].includes(req.method)||req.headers['sec-fetch-site']==='cross-site')return abort(403);
 let f;try{f=decodeURIComponent(new URL(req.url,'http://'+addr).pathname).slice(1)}catch{return abort(400)}
 if(f==='version'){res.setHeader('Content-Type','application/json');return res.end(JSON.stringify({version,error}))}
 if(!f){res.writeHead(302,{Location:'/design/index.html'});return res.end()}
 if(!/^[a-zA-Z0-9 _./-]+$/.test(f)||f.includes('..')||!(/^(design\/.+\.(js|html|css|png|jpg|json)|outputs\/[^/]+\.(jpg|png)|live\/src\/.+\.luau)$/.test(f)))return abort(404);
 try{
  const real=fs.realpathSync(f);if(!real.startsWith(root+path.sep)||!fs.statSync(real).isFile())return abort(404);
  res.setHeader('Content-Type',types[path.extname(f)]);fs.createReadStream(real).on('error',()=>res.destroy()).pipe(res)
 }catch{abort(404)}
});
app.listen(port,addr,()=>{
 fs.watch('live/src',{recursive:true},(_,name)=>{if(name&&!name.endsWith('.luau'))return;clearTimeout(timer);timer=setTimeout(refresh,1600)});
 refresh();
});
