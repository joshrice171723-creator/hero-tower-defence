(()=>{
const T=window.THREE,loads=new Map();
window.heroMesh=(key,data)=>loads.get(key)?.(data);
function load(key,url,fn){
 const tag=document.createElement('script');tag.src=url;
 loads.set(key,fn);tag.onload=()=>tag.remove();tag.onerror=()=>{tag.remove();fn(null)};
 document.head.append(tag)
}
function unpack(s){return Uint8Array.fromBase64?Uint8Array.fromBase64(s):Uint8Array.from(atob(s),c=>c.charCodeAt(0))}
function geometry(p){
 const bytes=unpack(p.data),v=new DataView(bytes.buffer),count=(bytes.length-p.v*12)/6;
 const pts=new Float32Array(count*3),tex=new Float32Array(count*2);
 for(let i=0;i<count;i++){
  const k=p.v*12+i*6,ix=(v.getUint16(k,true)-1)*12;
  for(let a=0;a<3;a++)pts[i*3+a]=v.getFloat32(ix+4*a,true)+p.origin[a];
  tex[i*2]=v.getUint16(k+2,true)/65535;tex[i*2+1]=v.getUint16(k+4,true)/65535
 }
 const g=new T.BufferGeometry();
 g.setAttribute('position',new T.BufferAttribute(pts,3));g.setAttribute('uv',new T.BufferAttribute(tex,2));g.computeVertexNormals();return g
}
function shape(p){
 let g;
 if(p.shape==='cylinder')g=new T.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2);
 else if(p.shape==='wedge'){
  g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute([-1,-1,-1,1,-1,-1,1,-1,1,-1,-1,1,-1,1,1,1,1,1],3));
  g.setIndex([0,1,2,2,3,0,3,2,5,5,4,3,0,4,5,0,5,1,0,3,4,1,5,2]);g=g.toNonIndexed().scale(.5,.5,.5);g.computeVertexNormals()
 }else g=new T.BoxGeometry();
 g.scale(...p.size);g.applyMatrix4(new T.Matrix4().fromArray(p.matrix));return g
}
window.makeHeroViewer=(canvas,model,key)=>{
 const rig=window.rigs[key],full=model.url.startsWith('models/');
 const renderer=new T.WebGLRenderer({canvas,antialias:true,alpha:true,preserveDrawingBuffer:true});
 renderer.setPixelRatio(Math.min(window.devicePixelRatio,1.6));
 const scene=new T.Scene(),cam=new T.OrthographicCamera(-1,1,1,-1,.1,100),spin=new T.Group(),body=new T.Group();
 cam.position.z=36;scene.add(spin);spin.add(body);
 scene.add(new T.HemisphereLight(0xfffaff,0xb1bce5,1.62));
 for(const [x,y,z,c,i] of [[4,7,5,0xffecd4,1.9],[-4,4,-4,0x95caff,2.1]]){const l=new T.DirectionalLight(c,i);l.position.set(x,y,z);scene.add(l)}
 const piv={},joints={},mats={},tmp=new T.Matrix4(),v=new T.Vector3(),other=new T.Matrix4();
 let disposed=false,state,extent=0,lastW,lastH;
 function setup(data){
  if(disposed)return;
  if(!data){canvas.replaceWith('Model file unavailable');return}
  if(full)for(const [k,t] of Object.entries(data.textures)){
   const tex=new T.DataTexture(unpack(t.rgba),t.width,t.width);
   tex.colorSpace=T.SRGBColorSpace;tex.magFilter=T.LinearFilter;tex.minFilter=T.LinearMipmapLinearFilter;tex.generateMipmaps=true;tex.needsUpdate=true;
   mats[k]=new T.MeshStandardMaterial({map:tex,roughness:.78,side:T.DoubleSide,alphaTest:.1})
  }
  for(const p of data.parts){
   const joint=p.joint.startsWith('String.')?'Arm.L':p.joint;
   if(!joints[joint]){joints[joint]=new T.Group();joints[joint].matrixAutoUpdate=false;body.add(joints[joint])}
   if(joint===p.joint)piv[joint]=full?p.pivot:rig.pivots[joint];
   const material=full?mats[p.texture]:new T.MeshStandardMaterial({color:new T.Color().setRGB(...p.color.map(x=>x/255),T.SRGBColorSpace),roughness:.68,side:T.DoubleSide});
   joints[joint].add(new T.Mesh(full?geometry(p):shape(p),material))
  }
  const bounds=new T.Box3().setFromObject(body),size=bounds.getSize(new T.Vector3());
  body.position.copy(bounds.getCenter(new T.Vector3())).negate();extent=Math.max(size.y,size.x,size.z)*.615;
  canvas.dataset.ready='true';if(state)update(state)
 }
 function update(s){
  state=s;if(!extent||disposed)return;
  const w=canvas.clientWidth,h=canvas.clientHeight;if(!w||!h)return;
  if(w!==lastW||h!==lastH){lastW=w;lastH=h;renderer.setSize(w,h,false)}
  const r=extent/s.zoom;cam.right=r*Math.max(1,w/h);cam.left=-cam.right;cam.top=r*Math.max(1,h/w);cam.bottom=-cam.top;cam.updateProjectionMatrix();
  spin.rotation.set(s.pitch+.065,Math.PI+s.yaw,0,'XYZ');
  const frames=rig.clips[s.animation],t=s.time*24%frames.length,idx=Math.floor(t);
  for(const [joint,g] of Object.entries(joints)){
   const a=frames[idx][joint],b=frames[(idx+1)%frames.length][joint];if(!a)continue;
   tmp.fromArray(a);other.fromArray(b);
   const e=tmp.elements;for(let n=0;n<16;n++)e[n]+=(other.elements[n]-e[n])*(t-idx);
   if(full&&piv[joint]){
    const scale=piv.Head[1]/rig.pivots.Head[1],d=piv[joint].map((x,i)=>x-rig.pivots[joint][i]*scale);
    v.fromArray(d).applyMatrix4(tmp);
    for(let n=0;n<3;n++)e[12+n]+=e[12+n]*scale+d[n]-v.getComponent(n)
   }
   g.matrix.copy(tmp);g.matrixWorldNeedsUpdate=true
  }
  renderer.render(scene,cam)
 }
 if(full)load(key,model.url,setup);else setup(rig);
 return {update,destroy(){disposed=true;loads.delete(key);scene.traverse(o=>{o.geometry?.dispose();o.material?.map?.dispose();o.material?.dispose()});renderer.dispose();renderer.forceContextLoss()}}
}
})();
