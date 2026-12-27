function showProfile(card,hero,root){
 const {name,team,tier,stats={},abilities=[],assets=[],models=[],animations=[]}=hero;
 dlg.classList.add('profile');
 dlg.classList.toggle('moon',team==='Moon'||team===2);
 dlg.setAttribute('aria-labelledby','heroName');
 function add(parent,tag,cls,text){
   const el=create(tag,text);el.className=cls;parent.append(el);return el
 }
 function link(parent,title,path){
   const el=add(parent,'a','',title);el.href=path;el.target='_blank';el.rel='noopener';return el
 }
 const heading=add(root,'div','identity');
 add(heading,'small','',[team,tier,card.key].filter(Boolean).join('   ·   '));
 add(heading,'h2','',name).id='heroName';
 const display=add(root,'div','display');
 const art=add(display,'div','artwork');
 const variants=library.filter(x=>['Heroes','Portraits'].includes(x.group)&&x.key===card.key);
 function paint(item){
   const frame=preview(item);
   art.replaceChildren(frame);
   const links=add(art,'div','artLinks');
   const other=variants.find(x=>x!==item);
   if(other)add(links,'button','',other.kind==='Illustration'?'View illustration':'View standard portrait').onclick=()=>paint(other);
   if(item.file)link(links,'Full image',item.file);
   if(item.src)link(links,'Art source','../live/src/StarterPlayer/StarterPlayerScripts/'+item.src+'.luau')
 }
 paint(card);
 const stage=add(display,'section','stage');
 const labels=Object.entries(stats);
 if(labels.length){
   const row=add(root,'dl','stats');
   for(const [key,value] of labels){
     const cell=add(row,'div','');add(cell,'dt','',key);add(cell,'dd','',value)
   }
 }
 add(root,'h3','','Abilities');
 const cards=add(root,'div','abilities');
 if(!abilities.length)add(cards,'p','','No ability details available.');
 for(const ability of abilities){
   const article=add(cards,'article','');
   add(article,'strong','',ability.name||ability.id);
   add(article,'p','',ability.description||'No description available.');
   if(ability.src)link(article,'View source · '+ability.id,ability.src);
   else add(article,'small','',ability.id)
 }
 const files=add(root,'details','files');
 add(files,'summary','','Linked assets ('+assets.length+')');
 if(!assets.length)add(files,'p','','No linked assets.');
 for(const asset of assets)link(files,asset.type+' · '+asset.title,asset.path);
 return setupModels(stage,models,animations,card.key,add,link)
}

function setupModels(stage,models,animations,key,add,link){
 if(!models.length||!window.makeHeroViewer){
   add(stage,'p','',models.length?'Model viewer unavailable.':'No 3D models available.');
   for(const model of models)link(stage,model.label,model.url);
   return ()=>{}
 }
 const panels=add(stage,'div','panels'),views=[];
 const state={yaw:0,pitch:0,zoom:1,animation:animations[0]||'',time:0};
 let playing=animations.length>0&&!matchMedia('(prefers-reduced-motion: reduce)').matches;
 let frame,previous,closed=false;
 function draw(now){
   if(closed)return;
   if(playing&&previous!=null)state.time+=(now-previous)/1000;
   previous=now;
   for(const view of views)view.update(state);
   frame=playing?requestAnimationFrame(draw):null
 }
 function refresh(){
   if(frame==null&&!closed)frame=requestAnimationFrame(draw)
 }
 function rotate(dx,dy){
   state.yaw+=dx*.012;state.pitch=Math.max(-1.4,Math.min(1.4,state.pitch+dy*.012));refresh()
 }
 const resize=new ResizeObserver(refresh);
 for(const model of models){
   const panel=add(panels,'div','panel');
   link(panel,model.label,model.url);
   const canvas=add(panel,'canvas','');
   canvas.setAttribute('aria-label',model.label+' · Drag or use arrow keys to rotate');
   canvas.tabIndex=0;
   try{views.push(window.makeHeroViewer(canvas,model,key))}
   catch{canvas.remove();add(panel,'p','','Cannot display this model.');continue}
   resize.observe(canvas);
   let drag;
   canvas.onpointerdown=e=>{
     if(!e.isPrimary)return;
     canvas.setPointerCapture(e.pointerId);drag=e
   };
   canvas.onpointermove=e=>{
     if(drag?.pointerId!==e.pointerId)return;
     rotate(e.clientX-drag.clientX,e.clientY-drag.clientY);drag=e
   };
   canvas.onlostpointercapture=()=>{drag=null};
   canvas.onkeydown=e=>{
     const delta={ArrowLeft:[-10,0],ArrowRight:[10,0],ArrowDown:[0,10],ArrowUp:[0,-10]}[e.key];
     if(delta){e.preventDefault();rotate(...delta)}
   };
   canvas.onwheel=e=>{e.preventDefault();zoom.value=state.zoom*Math.exp(-e.deltaY*.001);zoom.oninput()}
 }
 const tools=add(stage,'div','controls');
 if(animations.length){
   add(stage,'small','hint','Motion preview • procedural, no live Roblox Animator');
   const select=add(tools,'select','');select.setAttribute('aria-label','Animation');
   for(const clip of animations)add(select,'option','',clip);
   select.onchange=()=>{state.animation=select.value;state.time=0;previous=null;refresh()};
   const play=add(tools,'button','',playing?'Pause':'Play');
   play.onclick=()=>{playing=!playing;previous=null;play.textContent=playing?'Pause':'Play';refresh()};
   add(tools,'button','','Restart').onclick=()=>{state.time=0;previous=null;refresh()}
 }else add(tools,'span','','No animations available');
 const camera=add(stage,'div','controls');
 const label=add(camera,'label','','Zoom');
 const zoom=add(label,'input','');zoom.type='range';zoom.min=.5;zoom.max=3;zoom.step=.05;zoom.value=1;
 zoom.oninput=()=>{state.zoom=Number(zoom.value);refresh()};
 add(camera,'button','','Reset view').onclick=()=>{state.yaw=state.pitch=0;zoom.value=1;zoom.oninput()};
 add(stage,'small','hint',models.length>1?'Drag either model to rotate both.':'Drag the model to rotate.');
 refresh();
 return ()=>{closed=true;cancelAnimationFrame(frame);resize.disconnect();for(const view of views)view.destroy()}
}
