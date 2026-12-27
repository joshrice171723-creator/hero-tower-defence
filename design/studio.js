const $=s=>document.querySelector(s),grid=$('#grid'),q=$('input'),sel=$('select'),dlg=$('dialog');
let tab='Heroes',list=[],at=0;
const create=(tag,text)=>{const el=document.createElement(tag);if(text!=null)el.textContent=text;return el};
const atlas=new Image(); atlas.src='art/260.png';
function cut(canvas,[x,y,w,h]){canvas.width=w;canvas.height=h;const draw=()=>canvas.getContext('2d').drawImage(atlas,x,y,w,h,0,0,w,h);if(atlas.naturalWidth)draw();else atlas.addEventListener('load',draw,{once:true})}
cut($('#crest'),[0,0,280,98]);
function preview(a){
 const f=create('div');f.className='pic';
 if(a.crop){const c=create('canvas');cut(c,a.crop);f.append(c)}
 else if(a.file){let i=create('img');i.src=a.file;i.alt=a.title;f.append(i)}
 else if(a.group==='Colors')f.style.background=a.key;
 else f.hidden=true;
 return f
}
const matches=(a,g)=>g==='Illustrations'?a.kind==='Illustration':g==='All'||a.group===g;
const groups=['Heroes','Illustrations','Portraits','Shop','HUD','Colors','Screens','Modules','All'];
for(let g of groups){
 let b=create('button',g);b.dataset.g=g;
 b.append(create('small',library.filter(a=>matches(a,g)).length));
 b.onclick=()=>{tab=g;sel.selectedIndex=0;q.value='';render()};$('nav').append(b)
}
function render(){
 let s=q.value.toLowerCase().trim();sel.hidden=!['Heroes','Illustrations'].includes(tab);sel.querySelector('option:nth-child(4)').disabled=tab==='Illustrations';
 for(const b of document.querySelectorAll('nav button'))b.classList.toggle('active',b.dataset.g===tab);
 list=library.filter(a=>(matches(a,tab))&&(!sel.selectedIndex||a.desc.includes(sel.value))&&[a.title,a.key,a.desc,a.src,a.kind,...(a.functions||[])].join(' ').toLowerCase().includes(s));
 grid.className=tab;grid.replaceChildren();$('#empty').hidden=!!list.length;$('#count').textContent=list.length+' results';
 list.forEach((a,i)=>{
 let b=create('button');b.className='tile';b.onclick=()=>openCard(i);
 const m=create('div');m.className='meta';if(a.group==='Screens')m.append(create('em',a.kind));
 m.append(create('strong',a.title),create('small',[a.desc,a.key!==a.desc?a.key:''].filter(Boolean).join('  ·  ')));
 if(a.group!=='Modules')b.append(preview(a));b.append(m);grid.append(b)
 })
}
function openCard(i){
 at=(i+list.length)%list.length;const a=list[at],d=$('#detail');d.replaceChildren();
 if(a.group!=='Modules')d.append(preview(a));
 d.append(create('h2',a.title),create('p',[a.kind,a.desc,a.key!==a.desc?a.key:''].filter(Boolean).join('  ·  ')));
 if(a.functions?.length)d.append(create('pre',a.functions.join('\n')));
 if(a.key && ['Heroes','Portraits'].includes(a.group)){
 const alt=library.find(x=>x.key===a.key&&x!==a&&['Heroes','Portraits'].includes(x.group));
 if(alt){const btn=create('button',alt.kind==='Illustration'?'View illustration':'View standard portrait');btn.onclick=()=>{tab=alt.group;q.value='';sel.selectedIndex=0;render();openCard(list.indexOf(alt))};d.append(btn,create('br'))}
 }
 if(a.src){let l=create('a','View source · '+a.src+'.luau');l.href='../live/src/StarterPlayer/StarterPlayerScripts/'+a.src+'.luau';l.target='_blank';d.append(l)}
 if(a.file){let l=create('a','Open full image');l.href=a.file;l.target='_blank';d.append(create('br'),l)}
 if(!dlg.open)dlg.showModal();dlg.scrollTop=0
}
$('#prev').onclick=()=>openCard(at-1);$('#next').onclick=()=>openCard(at+1);$('#close').onclick=()=>dlg.close();
dlg.addEventListener('keydown',e=>{if(e.key==='ArrowRight')openCard(at+1);if(e.key==='ArrowLeft')openCard(at-1)});
$('#reset').onclick=()=>{q.value='';sel.selectedIndex=0;render()};q.oninput=()=>{if(q.value){tab='All';sel.selectedIndex=0}render()};sel.onchange=render;render()
