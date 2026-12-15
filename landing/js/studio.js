import * as T from './three.module.min.js';

// The HTML display and the camera share a projection, in CSS pixels.
const slot = document.querySelector('#slot');
const rig = document.querySelector('#rig');
const phone = document.querySelector('#phone');
const canvas = document.createElement('canvas');
canvas.className = 'studio';
canvas.setAttribute('aria-hidden', 'true');
const renderer = new T.WebGLRenderer({canvas, alpha:true, antialias:true, powerPreference:'default'});
renderer.outputColorSpace = T.SRGBColorSpace;
const scene = new T.Scene();
const camera = new T.PerspectiveCamera(35,1,1,5000);
camera.position.z = 1800;
const group = parent => {
  const g = new T.Group();
  parent.add(g);
  return g;
};
function mesh(parent, geometry, material, x=0, y=0, z=0) {
  const m = new T.Mesh(geometry,material);
  m.position.set(x,y,z);
  parent.add(m);
  return m;
}
const metal = new T.MeshPhongMaterial({color:0x788881, specular:0xffffff, shininess:32});
metal.transparent=true;
const mount = group(scene);
mount.matrixAutoUpdate = false;
const device = group(mount);
const outline = new T.Shape();
const w = 13.72, h = 28, r = 3.6;
outline.moveTo(-w+r,-h);
outline.lineTo(w-r,-h);
outline.absarc(w-r,-h+r,r,-Math.PI/2,0);
outline.lineTo(w,h-r);
outline.absarc(w-r,h-r,r,0,Math.PI/2);
outline.lineTo(-w+r,h);
outline.absarc(-w+r,h-r,r,Math.PI/2,Math.PI);
outline.lineTo(-w,-h+r);
outline.absarc(-w+r,-h+r,r,Math.PI,Math.PI*1.5);
mesh(device,new T.ExtrudeGeometry(outline,{
  depth:2.55,bevelSegments:5,bevelSize:.12,bevelThickness:.14,curveSegments:12
}),metal,0,0,-2.7);
for (const [side,y,len] of [[1,6,7],[-1,18,2.6],[-1,12,4.6],[-1,6,4.6]]) {
  mesh(device,new T.BoxGeometry(.4,len,1.15),metal,side*w,y,-1.45);
}
scene.add(new T.HemisphereLight(0xeefffa,0x36665a,1.5));
function light(color,intensity,x,y,z) {
  const l = new T.DirectionalLight(color,intensity);
  l.position.set(x,y,z);
  scene.add(l);
  return l;
}
const key = light(0xffffff,2,-4,6,5);
light(0x33ffa1,3,4,-2,-2);

// Reproduce the original aurora and Fresnel highlights in display sRGB.
// Per-vertex RGBA lets Three.js handle output conversion on every device.
const hero = group(scene);
const sphere = new T.SphereGeometry(1,56,36);
// Keep the original facet spacing for the light, sculpt the silhouette separately.
// Merge seam and polar vertices before computing normals on the curved surface.
function sculpt(cols,rows,shape){
  const g=new T.SphereGeometry(1,cols,rows);
  const pos=g.attributes.position;
  for(let i=0;i<pos.count;i++){
    pos.setXYZ(i,...shape(pos.getX(i),pos.getY(i),pos.getZ(i)));
  }
  const stride=cols+1, last=rows*stride;
  const idx=g.index;
  for(let i=0;i<idx.count;i++){
    const k=idx.getX(i);
    idx.setX(i,k<stride?0:k>=last?last:k%stride===cols?k-cols:k);
  }
  g.computeVertexNormals();
  return g;
}
const shell=sculpt(64,40,(x,y,z)=>{
  // Round shoulders, a plump lower belly and a slightly off-centre crown.
  const waist=1-.108*y+.18*y*y;
  const lean=.067*y+.029*Math.sin(3*y);
  return [x*waist+lean,y+.024*x*(1-y*y),z*(1-.055*y+.09*y*y)];
});
const points = shell.attributes.position;
const colors = new T.BufferAttribute(new Float32Array(points.count*4),4);
colors.setUsage(T.DynamicDrawUsage);
shell.setAttribute('color',colors);
const glass = new T.MeshBasicMaterial({
  transparent:true, depthWrite:false, vertexColors:true, toneMapped:false
});
const body = mesh(hero,shell,glass);
body.scale.set(1,1.08,.82);
const normal = new T.Vector3();
const highlight = new T.Vector3(-.5,.7,.5).normalize();
const reflection = new T.Vector3(.9,.2,.3).normalize();
const tint = new T.Color();
function illuminate(t){
  // A second, slower light ribbon seen through the curved glass.
  const drift=.15*Math.sin(.82*t);
  for(let i=0;i<points.count;i++){
    const u=points.getX(i), v=points.getY(i);
    normal.fromBufferAttribute(shell.attributes.normal,i).divide(body.scale).normalize().applyQuaternion(hero.quaternion);
    const rim=(1-Math.max(0,normal.z))**2;
    const wave=v+.25*Math.sin(3*u+t)+.1*Math.cos(7*u-t);
    const glow=Math.exp(-3*Math.abs(wave+.24));
    const top=T.MathUtils.smoothstep(v,.15,.95);
    const shine=.95*Math.max(0,normal.dot(highlight))**28;
    const edge=Math.max(0,normal.dot(reflection))**18;
    const refracted=u-.31*normal.x+drift;
    const ribbon=v-.36*Math.cos(3.2*refracted-.7*t)+.18*normal.y;
    const caustic=.16*Math.exp(-32*ribbon*ribbon);
    const red=.016+.044*glow+.06*top+.79*rim+shine+.55*edge;
    const green=.21+caustic+.79*glow+.48*top+1.65*rim+shine+edge;
    const blue=.105+.58*caustic+.445*glow+.32*top+1.4*rim+shine+.85*edge;
    // Keep dark areas emerald even over a cool background.
    tint.setRGB(Math.min(1,red),Math.min(1,green),Math.min(1,blue),T.SRGBColorSpace);
    colors.setXYZW(i,tint.r,tint.g,tint.b,.87+.13*rim);
  }
  colors.needsUpdate=true;
}
function oval(parent,mat,x,y,z,a,b,c,angle=0) {
  const o = mesh(parent,sphere,mat,x,y,z);
  o.scale.set(a,b,c);
  o.rotation.z=angle;
  return o;
}
const jade = new T.MeshPhongMaterial({color:0x11df86,shininess:60,specular:0xbaffea});
const dark = new T.MeshBasicMaterial({color:0x021b1b});
const white = new T.MeshBasicMaterial({color:0xffffff});

const arms=[], leaves=[], eyes=[], feet=[];
for(const s of [-1,1]){
  const foot=mesh(hero,sculpt(44,28,(x,y,z)=>[
    .296*x*(1+.19*z)+s*.06*z,
    .22*y*(1-.27*z)+.045*z*z,
    .38*z-.025*y
  ]),jade,s*.465,-.947,.066);
  foot.rotation.y=s*.25;
  feet.push(foot);

  const arm=group(hero);
  arm.position.set(s*.86,-.18,.05);
  // Bend around the shoulder and flare at the wrist into a rounded mitten.
  mesh(arm,sculpt(48,32,(x,y,z)=>{
    const u=s*x, bend=(1-u*u);
    const radius=1+.22*u+.32*u*u;
    return [.414*x+s*.255,.187*y*radius-.102*bend,.193*z*radius+.09*u];
  }),jade);
  arms.push(arm);

  // The two blades have different lengths and a softly folded midrib.
  const leaf=group(hero);
  leaf.position.set(.085,1.015,0);
  mesh(leaf,sculpt(52,32,(x,y,z)=>{
    const u=s*x, arc=Math.max(0,1-u*u);
    const length=s===1 ? .44 : .376;
    return [length*x+s*(length-.037),.164*y*arc**.29+.115*arc+.036*u*u*u,
      .106*z+.07*arc-.065*y*y+.047*u];
  }),jade);
  leaves.push(leaf);

  const eye=group(hero);
  mesh(eye,sculpt(36,24,(x,y,z)=>[
    .115*x*(1-.12*y)+s*.006*y,.151*y+.009*s*x,.086*z
  ]),dark);
  oval(eye,white,-.033,.061,.079,.034,.041,.023);
  oval(eye,white,.036,-.02,.083,.013,.014,.009);
  eyes.push(eye);
}
const smile = new T.QuadraticBezierCurve3(
  new T.Vector3(-.14,.11,.84),new T.Vector3(0,-.07,.87),new T.Vector3(.14,.11,.84));
const mouth=group(hero);
mesh(mouth,new T.TubeGeometry(smile,40,.026,16,false),dark);
for(const end of [smile.v0,smile.v2]){
  oval(mouth,dark,end.x,end.y,end.z,.026,.026,.026);
}
// Expressions share the same 3D face and follow the playhead on rewind.
const closedEyes=[-1,1].map(side=>{
  const curve=new T.QuadraticBezierCurve3(
    new T.Vector3(-.12,0,0),new T.Vector3(0,.19,.04),new T.Vector3(.12,0,0));
  const lid=mesh(hero,new T.TubeGeometry(curve,24,.031,10,false),dark);
  lid.position.set(side*.36+.035,.21,.83);
  return lid;
});
const openMouth=group(hero);
oval(openMouth,dark,0,0,0,.175,.137,.044);
oval(openMouth,new T.MeshBasicMaterial({color:0xff7c91}),0,-.074,.039,.098,.043,.012);
openMouth.position.set(.03,-.024,.854);
const lens=group(hero);
const silver=new T.MeshPhongMaterial({color:0xc9fcec,shininess:84,specular:0xffffff});
mesh(lens,new T.TorusGeometry(.35,.046,10,48),silver);
const handle=mesh(lens,new T.CylinderGeometry(.053,.081,.52,16),jade,-.41,-.41,0);
handle.rotation.z=-Math.PI/4;
mesh(lens,new T.CircleGeometry(.33,48),new T.MeshBasicMaterial({
  transparent:true,opacity:.18,color:0xadfff2,depthWrite:false
}));
mesh(lens,new T.TorusGeometry(.27,.018,6,18,1.08),white,0,0,.01).rotation.z=1.6;
lens.position.set(-.33,.27,1.02);

// One draw call for small moving inclusions just under the surface.
const bubbles=new T.InstancedMesh(new T.SphereGeometry(1,10,8),
  new T.MeshBasicMaterial({color:0xdcfff5,transparent:true,opacity:.54,depthWrite:false}),12);
bubbles.frustumCulled=false;
bubbles.renderOrder=2;
hero.add(bubbles);
const bead=new T.Object3D();
function shimmer(t){
  for(let i=0;i<bubbles.count;i++){
    const u=(i*.618+t*.12)%1;
    const x=(i%2?1:-1)*(.56+.11*Math.cos(13*i+t));
    const y=u*1.16-.62;
    bead.position.set(x,y,.82*Math.sqrt(Math.max(.02,1-x*x-y*y))-.035);
    bead.scale.setScalar((.009+.005*(i%3))*Math.sin(u*Math.PI));
    bead.updateMatrix();
    bubbles.setMatrixAt(i,bead.matrix);
  }
  bubbles.instanceMatrix.needsUpdate=true;
}
const coin = group(hero);
coin.position.set(0,-.47,.87);
function texture(width,height,paint) {
  const c=document.createElement('canvas');
  c.width=width; c.height=height;
  paint(c.getContext('2d'));
  const map=new T.CanvasTexture(c);
  map.colorSpace=T.SRGBColorSpace;
  return map;
}
// One shared die for the medallion and the orbiting coins. The cylinder
// provides the edge; both faces sample the die from their own viewpoint.
const die=texture(768,768,ctx=>{
  ctx.translate(384,384);
  ctx.fillStyle='black';
  ctx.fillRect(-384,-384,768,768);
  ctx.strokeStyle='white';
  for(const [radius,thickness] of [[363,24],[297,6]]){
    ctx.lineWidth=thickness;
    ctx.beginPath();ctx.arc(0,0,radius,0,Math.PI*2);ctx.stroke();
  }
  ctx.fillStyle='white';
  for(let i=0;i<80;i++){
    ctx.rotate(Math.PI/40);
    ctx.beginPath();ctx.arc(0,326,i%10?5:9,0,Math.PI*2);ctx.fill();
  }
  // Draw the mark as curves to avoid platform-specific font substitution.
  ctx.lineWidth=62;
  ctx.lineCap='round';
  ctx.beginPath();
  ctx.moveTo(143,-145);
  ctx.bezierCurveTo(32,-241,-119,-168,-119,0);
  ctx.bezierCurveTo(-119,168,32,241,143,145);
  ctx.stroke();
  ctx.lineWidth=39;
  for(const y of [-44,44]){
    ctx.beginPath();ctx.moveTo(-182,y);ctx.lineTo(y<0?79:54,y);ctx.stroke();
  }
});
die.colorSpace=T.NoColorSpace;
const minted=new T.ShaderMaterial({
  uniforms:{stamp:{value:die}},
  vertexShader:`
    varying vec3 localPos, eyeNormal, eyeDir;
    void main(){
      localPos=position/.31;
      vec4 mv=modelViewMatrix*vec4(position,1.);
      eyeNormal=normalMatrix*normal;
      eyeDir=-mv.xyz;
      gl_Position=projectionMatrix*mv;
    }`,
  fragmentShader:`
    uniform sampler2D stamp;
    varying vec3 localPos,eyeNormal,eyeDir;
    float relief(vec2 q){return texture2D(stamp,q).r;}
    void main(){
      vec2 p=localPos.xy;
      float r=length(p);
      vec3 n=normalize(eyeNormal);
      vec3 v=normalize(eyeDir);
      float depth=0.;
      float raised=0.;
      if(abs(localPos.z)>.127){
        p.x*=sign(localPos.z);
        vec2 q=.5+.5*p;
        vec2 d=vec2(.008,0.);
        vec2 slope=vec2(relief(q+d)-relief(q-d),relief(q+d.yx)-relief(q-d.yx));
        raised=relief(q);
        depth=relief(q+vec2(-.009,.013))*(1.-raised);
        n=normalize(n+vec3(-slope*.76+p*smoothstep(.964,1.,r),0.));
      }else{
        n=normalize(n+vec3(0.,sin(atan(p.y,p.x)*112.)*.36,0.));
        raised=.5;
      }
      vec3 ray=reflect(-v,n);
      float k=.51+.26*sin(5.*ray.x+3.*ray.y+2.*p.x-p.y)+.11*ray.y;
      k+=.18*raised-.36*depth;
      k+=.29*pow(max(0.,1.-abs(ray.x*.6+ray.y-.36+.5*p.y)),7.);
      k+=.025*sin(atan(p.y,p.x)*54.+r*21.);
      vec3 color=mix(vec3(.30,.105,.018),vec3(.95,.60,.115),smoothstep(.0,.63,k));
      color=mix(color,vec3(1.,.945,.69),smoothstep(.55,1.08,k));
      gl_FragColor=vec4(color,1.);
    }`
});
const blank=new T.CylinderGeometry(.31,.31,.08,96);
blank.rotateX(Math.PI/2);
mesh(coin,blank,minted);
// Use the same sample values as the readable HTML scan.
const makeReceipt=()=>texture(384,540,ctx=>{
  ctx.fillStyle='#f6fff9'; ctx.fillRect(0,0,384,540);
  ctx.fillStyle='#004536'; ctx.font='bold 36px sans-serif'; ctx.fillText(slot.bill?.name||'Électricité',28,64);
  ctx.fillStyle='#7e9d92';
  for(let i=0;i<5;i++)ctx.fillRect(28,92+i*14,i===4?180:324,5);
  ctx.font='23px sans-serif'; ctx.fillStyle='#153f31';
  document.querySelectorAll('#paper .l, #paper .tt').forEach((row,i)=>{
    if(i===3)ctx.font='bold 26px sans-serif';
    ctx.textAlign='left'; ctx.fillText(row.firstElementChild.textContent,28,220+i*58);
    ctx.textAlign='right'; ctx.fillText(row.lastElementChild.textContent,356,220+i*58);
  });
  for(let x=28;x<352;x+=7)ctx.fillRect(x,440,2+2*Math.sin(x),56);
});
let receipt=makeReceipt();
slot.addEventListener('billchange',()=>{
  const old=receipt;
  receipt=makeReceipt();
  for(const sheet of sheets)sheet.material.map=receipt;
  old.dispose();
});
const sheets=[-1,1].map(side=>{
  const geo=new T.PlaneGeometry(1,1.4,12,28);
  const m=mesh(scene,geo,new T.MeshLambertMaterial({map:receipt,side:T.DoubleSide,transparent:true}));
  m.userData.side=side;
  return m;
});
let height, width;
let quality=1, ceiling=1, frames=0, elapsed=0;
function resolution(){
  renderer.setPixelRatio(Math.min(ceiling,Math.max(1.5,ceiling*quality)));
}
function adapt(dt){
  if(dt<=0 || dt>200){ frames=elapsed=0; return; }
  frames++;
  elapsed+=dt;
  if(elapsed<2000)return;
  const fps=1000*frames/elapsed;
  frames=elapsed=0;
  const next=fps<42 ? Math.max(.5,quality-.15) :
             fps>56 ? Math.min(1,quality+.05) : quality;
  if(next!==quality){
    quality=next;
    resolution();
  }
}
function fit(){
  height=phone.offsetHeight;
  width=slot.clientWidth;

  const ch=slot.clientHeight;
  if(!width || !ch)return;
  camera.aspect=width/ch;
  camera.fov=2*Math.atan(ch/3600)*180/Math.PI;
  camera.updateProjectionMatrix();
  ceiling=Math.min(devicePixelRatio,3,Math.sqrt(2400000/(width*ch)));
  resolution();
  renderer.setSize(width,ch,false);
  device.scale.setScalar(height/56);
}
const flip=new T.Matrix4().makeScale(1,-1,1);
const cssMatrix=el=>{
  const value=getComputedStyle(el).transform;
  return value==='none'?new T.Matrix4():new T.Matrix4().fromArray(new DOMMatrix(value).toFloat32Array());
};
let x=0,y=0,last=0,lookX=0,lookY=0;
const tap=document.createElement('button');
tap.type='button';
tap.className='fakto-tap';
tap.setAttribute('aria-label','Faire sauter Fakto');
tap.hidden=true;
const bounce={lift:0,stretch:0,spin:0};
let jump;
function leap(delay=0){
  jump?.kill();
  jump=gsap.timeline({delay})
    .to(bounce,{lift:0,stretch:-.14,duration:.14,ease:'sine.in'})
    .to(bounce,{lift:1,stretch:.11,duration:.32,ease:'power2.out'})
    .to(bounce,{lift:0,stretch:-.13,duration:.32,ease:'power2.in'})
    .to(bounce,{stretch:0,duration:.5,ease:'elastic.out(1,.45)'})
    .to(bounce,{spin:Math.PI*2,duration:.76,ease:'power2.inOut'},.06);
}
const offset={x:0,y:0,turn:0};
let grab, moved=false, taps=0, lastTap=-Infinity;
function flourish(){
  gsap.fromTo(offset,{turn:0},{turn:2*Math.PI,duration:.85,ease:'power2.inOut'});
  slot.dispatchEvent(new Event('impact'));
  leap();
}
tap.onpointerdown=e=>{
  if(!e.isPrimary || e.button!==0)return;
  gsap.killTweensOf(offset,'x,y');
  grab={id:e.pointerId,x:e.clientX-offset.x,y:e.clientY-offset.y};
  moved=false;
  tap.setPointerCapture(e.pointerId);
  slot.dispatchEvent(new CustomEvent('fakt-grab',{detail:true}));
};
tap.onpointermove=e=>{
  if(e.pointerId!==grab?.id)return;
  offset.x=T.MathUtils.clamp(e.clientX-grab.x,-width,width);
  offset.y=T.MathUtils.clamp(e.clientY-grab.y,-slot.clientHeight,slot.clientHeight);
  moved ||= Math.hypot(offset.x,offset.y)>6;
};
tap.onlostpointercapture=()=>{
  grab=null;
  gsap.to(offset,{x:0,y:0,duration:1.04,ease:'elastic.out(1,.46)'});
  if(moved)slot.dispatchEvent(new Event('impact'));
  slot.dispatchEvent(new CustomEvent('fakt-grab',{detail:false}));
};
tap.addEventListener('click',e=>{
  if(moved && e.detail)return;
  const now=performance.now();
  taps=now-lastTap<550?taps+1:1;
  lastTap=now;
  if(taps===3){taps=0;flourish();return;}
  if(jump?.isActive())return;
  bounce.spin=0;
  leap();
});
// Listen only to orientation already enabled by the visitor.
let tiltTime=0, prevTilt=0;
slot.addEventListener('fakt-tilt',e=>{
  const now=performance.now();
  if(Math.abs(e.detail.x-prevTilt)>.48 && now-tiltTime>2000 && !tap.hidden){
    tiltTime=now;flourish();
  }
  prevTilt=e.detail.x;
});
slot.addEventListener('fakt-tilt',e=>{x=e.detail.x;y=e.detail.y;});
slot.addEventListener('pointermove',e=>{
  const box=slot.getBoundingClientRect();
  x=(e.clientX-box.left)/width-.5;
  y=.5-(e.clientY-box.top)/box.height;
});
slot.addEventListener('pointerleave',()=>{x=y=0;});
// The HTML timeline and the 3D meshes sample a common position, including on rewind.
const smooth=(p,a,b)=>T.MathUtils.smoothstep(p,a,b);
const mix=T.MathUtils.lerp;
const coins=Array.from({length:12},()=>{
  const c=coin.clone();
  scene.add(c);
  return c;
});
// Follow the real badge at both ends. The central pose is independent of
// which scene is underneath, including when seeking in reverse.
const flying=coin.clone();
scene.add(flying);
const anchor=new T.Vector3(), badgeScale=new T.Vector3(), badgeRotation=new T.Quaternion();
const spin=new T.Quaternion(), angles=new T.Euler();
function passCoin(u,span){
  flying.visible=u>0;
  coin.visible=!u;
  if(!u)return;
  coin.updateWorldMatrix(true,false);
  coin.matrixWorld.decompose(anchor,badgeRotation,badgeScale);
  const approach=smooth(u,0,.39), land=smooth(u,.56,.88);
  const air=approach-land;
  const lift=Math.sin(Math.PI*approach)-.45*Math.sin(Math.PI*land);
  flying.position.set(mix(anchor.x,0,air)+span*.19*lift,
    mix(anchor.y,0,air)+span*.21*Math.abs(lift),mix(anchor.z,360,air));
  flying.scale.setScalar(mix(badgeScale.x,span*.66,air));
  const turn=smooth(u,.06,.47)+smooth(u,.54,.85);
  angles.set(.21*Math.cos(u*6.28),Math.PI*2*turn+(u-.5)*2.65,-.13+.16*lift);
  spin.setFromEuler(angles);
  flying.quaternion.copy(spin).slerp(badgeRotation,1-smooth(u,0,.09)+smooth(u,.81,.89));
}
function orbitCoins(p,t,span){
  const turn=smooth(p,76,97);
  coins.forEach((c,i)=>{
    const start=83+(i%6)*.54;
    const grow=smooth(p,start,start+6);
    const fade=i<3?1:1-smooth(p,87,98);
    c.visible=grow*fade>.005;
    if(!c.visible)return;
    const angle=i*2.4+turn*5.7+t*.18;
    const radius=span*(.37+.06*Math.sin(i+2*t));
    const dx=[-.36,.375,.33][i]??0;
    const dy=[.23,.177,-.20][i]??0;
    const settle=i<3?smooth(p,88,98):0;
    const u=mix(Math.sin(angle)*radius,span*dx,settle);
    const v=mix(Math.cos(angle)*radius*.75,height*dy,settle);
    c.position.set(mix((i%6-2.5)*span*.09,u,turn),
      mix((i<6 ? .065 : -.065)*height,v,turn)+span*.016*Math.sin(t*2+i),
      Math.cos(angle)*span*.23*(1-settle));
    c.rotation.set(.22*Math.sin(t+i),turn*Math.PI*4+.55*Math.cos(angle),.35*Math.sin(angle));
    c.scale.setScalar(span*grow*fade*(.095+settle*.085)*(1-smooth(slot.bridge||0,0,.26)));
  });
}
// Secondary motion lags behind the body. Bound the time step after a hidden tab.
let previous=0;
const springs={};
function follow(name,goal,dt){
  const spring=springs[name]??={value:goal,speed:0};
  for(let i=0;i<4;i++){
    spring.speed+=((goal-spring.value)*205-17*spring.speed)*dt/4;
    spring.value+=spring.speed*dt/4;
  }
  return spring.value;
}
// The drop is the actual shell. Save the sculpted coordinates for an exact
// handoff (including skips between two mesh deformations).
const sculpted=points.array.slice();
const mirrorMaterial=glass.clone();
mirrorMaterial.opacity=.24;
// Fade the inverted glass into the floor with increasing depth.
mirrorMaterial.onBeforeCompile=shader=>{
  shader.vertexShader='varying float floorFade;\n'+shader.vertexShader.replace(
    '#include <begin_vertex>', '#include <begin_vertex>\n floorFade=1.0-smoothstep(-1.0,0.65,position.y);');
  shader.fragmentShader='varying float floorFade;\n'+shader.fragmentShader.replace(
    '#include <opaque_fragment>', 'diffuseColor.a*=floorFade;\n #include <opaque_fragment>');
};
const mirror=mesh(scene,shell,mirrorMaterial);
mirror.visible=false;
let wasOpening=false;
function shapeDrop(blend){
  for(let i=0;i<points.count;i++){
    const j=i*3, y=sculpted[j+1];
    const taper=(1-.42*y)*(1-.14*y*y);
    points.setXYZ(i,
      mix((sculpted[j]-.067*y-.029*Math.sin(3*y))*taper,sculpted[j],blend),
      mix(y+.085*(y*y-1),y,blend),
      mix(sculpted[j+2]*taper,sculpted[j+2],blend));
  }
  points.needsUpdate=true;
  shell.computeVertexNormals();
}
function resetOpening(){
  shapeDrop(1);
  body.scale.set(1,1.08,.82);
  [...arms,...leaves,...feet,coin].forEach(part=>part.scale.setScalar(1));
  mirror.visible=false;
  wasOpening=false;
}
function openingShot(sec){
  if(sec>=.78 && !slot.opening.landed){
    slot.opening.landed=true;
    slot.dispatchEvent(new Event('impact'));
  }
  const handoff=smooth(sec,1.96,2.50);
  const form=smooth(sec,.84,1.53);
  const hit=smooth(sec,.74,.84)*(1-smooth(sec,.84,1.02));
  const rebound=Math.sin(Math.PI*smooth(sec,.84,1.29));
  const settle=Math.sin(Math.PI*smooth(sec,1.29,1.5));
  const rise=Math.max(0,Math.min(1,(sec-.37)/.43));
  const ch=slot.clientHeight;
  const radius=Math.min(width*.255,ch*.188);
  const size=radius*mix(.48,1,form)*smooth(sec,0,.32);
  const ground=-.22*ch;
  const tall=1+.43*(1-form)-.67*hit+.12*rebound-.08*settle;
  const wide=1/Math.sqrt(tall);
  const landing=ground+size*tall*(1.08+.07*form);
  const altitude=mix(ch*.24,landing,rise**2)+radius*(.54*rebound+.095*settle);
  canvas.style.zIndex=5;
  hero.position.x*=handoff;
  hero.position.y=mix(altitude,hero.position.y,handoff);
  hero.rotation.y=mix(-.11,hero.rotation.y,handoff);
  hero.rotation.z=mix(.07*rebound-.04*settle,hero.rotation.z,handoff);
  hero.scale.set(mix(size*wide,hero.scale.x,handoff),mix(size*tall,hero.scale.y,handoff),
    mix(size*wide,hero.scale.z,handoff));
  shapeDrop(form);
  [...arms,...feet].forEach(part=>part.scale.setScalar(smooth(sec,1.03,1.5)));
  leaves.forEach((leaf,i)=>{
    const grow=smooth(sec,1.39+i*.06,1.79+i*.06);
    leaf.scale.setScalar(grow+.14*Math.sin(Math.PI*grow));
    leaf.rotation.z*=grow;
  });
  const wake=smooth(sec,1.53,1.77);
  eyes.forEach(eye=>{eye.scale.x*=wake;eye.scale.y*=wake*wake;});
  mouth.scale.multiplyScalar(smooth(sec,1.66,1.93));
  coin.scale.setScalar(smooth(sec,1.24,1.62));
  coin.rotation.y+=(1-smooth(sec,1.22,1.84))*Math.PI*2;
  tap.hidden=true;
  bubbles.visible=false;
  illuminate(sec);
  const impact=smooth(sec,.46,.8)*(1-handoff);
  mirror.visible=impact>.01;
  mirror.position.set(hero.position.x,ground-(hero.position.y-ground)*.52,0);
  mirror.rotation.copy(hero.rotation);
  mirror.scale.set(hero.scale.x,-.52*hero.scale.y*1.08,.82*hero.scale.z);
  mirrorMaterial.opacity=.34*impact;
  const style=slot.style;
  style.setProperty('--cx',(innerWidth/2-slot.offsetLeft-width/2)*(1-handoff)+'px');
  style.setProperty('--cy',(innerHeight/2-slot.offsetTop-ch/2)*(1-handoff)+'px');
  style.setProperty('--impact',impact);
  style.setProperty('--ring',smooth(sec,.77,1.68));
  style.setProperty('--ripple',smooth(sec,.77,.88)*(1-smooth(sec,.94,1.66)));
  document.documentElement.style.setProperty('--reveal',handoff);
  rig.style.translate='0 '+(1-handoff)*28+'%';
  device.visible=false;
  sheets.forEach(sheet=>{sheet.visible=false;});
}

// The four category motifs stay in the margins and retire before scanning.
const count=256;
const trace=new T.BufferGeometry();
const coords=new T.BufferAttribute(new Float32Array(count*3),3);
trace.setAttribute('position',coords);
const sparks=new T.Points(trace,new T.PointsMaterial({
  transparent:true,depthWrite:false,blending:T.AdditiveBlending,sizeAttenuation:false
}));
sparks.frustumCulled=false;
scene.add(sparks);
const bolt=[[.3,1],[-.65,-.08],[0,-.08],[-.32,-1],[.62,.12],[0,.12],[.3,1]];
const shield=[[0,1],[.86,.63],[.8,-.25],[.5,-.7],[0,-1],[-.5,-.7],[-.8,-.25],[-.86,.63],[0,1]];
function glints(p,t,span){
  const bill=slot.bill;
  sparks.visible=!slot.opening && !!bill && p<20 && (!slot.bridge || slot.bridge>.9);
  if(!sparks.visible)return;
  sparks.material.color.set(bill.color);
  sparks.material.opacity=.54*(1-smooth(p,11,20))*(slot.bridge?smooth(slot.bridge,.9,1):1);
  sparks.material.size=renderer.getPixelRatio()*1.6;
  for(let i=0;i<count;i++){
    const u=i/count, side=i%2?1:-1;
    let a,b;
    if(bill.name==='Mobile'){
      const theta=(u-.5)*2.1, r=.45+.28*(i%3)+.06*Math.sin(t*4);
      a=r*Math.cos(theta)-.7;b=r*Math.sin(theta);
    }else if(bill.name==='Internet'){
      a=u*2-1;b=.47*Math.sin(u*6+t*3+i%3)+.28*(i%3-1);
    }else{
      const path=bill.name==='Assurance'?shield:bolt;
      const v=u*(path.length-1), k=Math.floor(v);
      a=mix(path[k][0],path[k+1][0],v-k);
      b=mix(path[k][1],path[k+1][1],v-k);
    }
    const px=side*(.408+a*.068), py=.24+b*.096+.022*Math.sin(t*2);
    coords.setXYZ(i,width*px,span*py,-80);
  }
  coords.needsUpdate=true;
}
function render(now){
  const dt=Math.max(0,Math.min(.06,(now-previous)/1000));
  previous=now;
  const t=now*.001;
  const intro=slot.opening;
  if(intro){
    intro.start??=performance.now();
    if(performance.now()-intro.start>=2500)intro.finish();
  }
  if(wasOpening && !slot.opening){
    resetOpening();
    rig.style.removeProperty('translate');
    document.documentElement.style.removeProperty('--reveal');
  }
  const p=slot.filmPosition||0;
  const u=slot.bridge||0;
  const reveal=1-smooth(u,.12,.42)+smooth(u,.58,.86);
  const joy=smooth(p,81,98), scan=smooth(p,5,21);
  const focus=smooth(p,19,24)*(1-smooth(p,34,40));
  const study=smooth(p,42,47)*(1-smooth(p,54,60));
  const surprise=smooth(p,59,67)*(1-smooth(p,75,81));
  const small=focus+smooth(p,41,47)*(1-smooth(p,77,83));
  const state={joy,scan,show:1-smooth(p,7,16)+small+smooth(p,82,94),paper:1-smooth(p,10,19)};
  const span=Math.min(width,height*.83);
  glints(p,t,span);
  orbitCoins(p,t,span);
  mirror.visible=false;
  // Once the scan fills the viewport, put the lens above the HTML display.
  canvas.style.zIndex=(p>=19 || grab || (u>0 && u<.88))?'4':'0';
  device.visible=p<19 && !grab && !u;
  const chassisAlpha=1-smooth(p,16,19);
  metal.opacity=chassisAlpha;
  mount.matrix.copy(flip).multiply(cssMatrix(rig)).multiply(cssMatrix(phone)).multiply(flip);
  mount.matrixWorldNeedsUpdate=true;

  key.position.x=-4+2*x+1.6*state.joy;
  key.intensity=2+.35*state.scan+.6*state.joy;
  const edge=height*.245;
  const space=width*.5-edge;
  const size=mix(Math.min(height*.119,space*.415),span*.254,joy)
    +small*(Math.min(span*.094,height*.079)-Math.min(height*.119,space*.415));
  const hop=Math.sin(Math.PI*smooth(p,89,98));
  hero.visible=state.show>.01 && size>12;
  tap.hidden=!!u || !hero.visible || state.show<.85;
  flying.visible=false;
  if(hero.visible || u){
    const impact=smooth(p,96,98)*(1-smooth(p,98,100));
    const stretch=1+.022*Math.sin(t*2.7)+bounce.stretch+.085*hop-.125*impact;
    const lag=follow('leaf',stretch-1,dt);
    const swing=follow('coin',bounce.lift+.42*hop,dt);
    const happy=Math.max(smooth(p,89,94),smooth(bounce.lift,.18,.72));
    const laugh=smooth(happy,.28,.96);
    const peek=1-smooth(happy,.05,.55);
    lens.visible=focus>.02;
    lens.scale.setScalar(focus);
    closedEyes.forEach(lid=>{
      lid.visible=laugh>.02;
      lid.scale.setScalar(laugh);
    });
    const open=Math.max(laugh,surprise);
    openMouth.visible=open>.01;
    openMouth.scale.set(open*(1-.5*surprise),open*(1-.25*surprise),1);
    mouth.visible=open<.98;
    const k=size*state.show;
    hero.scale.set(k/Math.sqrt(stretch),k*stretch,k/Math.sqrt(stretch));
    lookX+=(x-lookX)*.12;
    lookY+=(y-lookY)*.12;
    const blink=1-.96*Math.max(0,1-Math.abs(t%4.3-2.6)/.105);
    eyes.forEach((eye,i)=>{
      eye.position.x=(i?1:-1)*.365+.035+lookX*.09;
      eye.position.z=.785+(i ? .011 : -.008);
      eye.position.y=.27+lookY*.08;
      eye.scale.y=blink*peek*(1+.2*surprise+(i===0 ? .37 : -.26)*focus);
      eye.scale.x=peek*(1+.13*surprise+(i===0 ? .45 : 0)*focus);
    });
    mouth.scale.set((1-open)*(1-.3*focus),1-open,1);
    mouth.position.set(.03,-.05,0);
    feet.forEach((foot,i)=>{
      const side=i?1:-1;
      foot.rotation.z=side*(.10+.16*joy+.22*bounce.lift)+.055*Math.sin(t*3);
      foot.position.y=-.947+.048*side*(hop+bounce.lift);
    });
    hero.position.set(mix(edge+size*.81,0,smooth(p,79,94)),
      height*mix(-.235,.015,joy)+size*(.07+.04*joy)*Math.sin(t*3),0);
    if(small>0){
      hero.position.x=width*.5-size*1.83;
      hero.position.y=(focus>0?-1:1)*(slot.clientHeight*.5-size*1.83);
    }
    hero.position.y+=size*(bounce.lift*(1.15-.54*joy)+.33*hop);
    hero.rotation.set(-lookY*.38,-.22+lookX*.52,.08*Math.sin(t*2)-.16*bounce.lift+.26*study-.14*focus);
    hero.rotation.y+=offset.turn;
    hero.rotation.z-=offset.x*.002;
    const limitX=Math.max(0,width*.5-size),limitY=Math.max(0,slot.clientHeight*.5-size);
    if(offset.x || offset.y){
      hero.position.x=T.MathUtils.clamp(hero.position.x+offset.x,-limitX,limitX);
      hero.position.y=T.MathUtils.clamp(hero.position.y-offset.y,-limitY,limitY);
    }
    if(joy>.05){
      mirror.visible=true;
      mirror.rotation.copy(hero.rotation);
      mirror.position.set(hero.position.x,-1.47*size-hero.position.y*.32,-40);
      mirror.scale.set(hero.scale.x,-.4*hero.scale.y,.82*hero.scale.z);
      mirrorMaterial.opacity=.17*joy;
    }
    const diameter=Math.max(44,size*2.4);
    tap.style.width=tap.style.height=diameter+'px';
    tap.style.transform='translate(-50%,-50%) translate('+hero.position.x+'px,'+(-hero.position.y)+'px)';
    illuminate(t);
    bubbles.visible=size>55;
    if(bubbles.visible)shimmer(t);
    coin.position.y=-.47-.052*laugh+.028*Math.sin(2.5*t)-.096*(bounce.lift+.42*hop-swing);
    coin.position.x=.025*Math.sin(t*1.63)-.045*lookX;
    coin.rotation.z=.09*Math.sin(t*1.8)+.22*(swing-bounce.lift);
    coin.rotation.y=.35*Math.sin(t*2)+bounce.spin+joy*2*Math.PI;
    arms[0].rotation.z=.8-state.joy*1.8-bounce.lift*.65-.72*focus-.8*surprise+.8*lag;
    arms[1].rotation.z=.91+(.41-.27*small)*Math.sin(t*5.7)+.22*joy-.9*lag;
    const toss=smooth(slot.bridge||0,0,.18);
    arms[1].rotation.z+=joy*toss*1.35;
    passCoin(u,span);
    if(u){
      hero.scale.multiplyScalar(reveal);
      mirrorMaterial.opacity*=reveal;
    }
    leaves.forEach((leaf,i)=>leaf.rotation.z=(i?1:-1)*(.49+i*.28+.095*Math.sin(t*3+i*.65)+lag*1.72-.11*study));
  }
  for(const sheet of sheets){
    const s=sheet.userData.side;
    sheet.visible=state.paper>.01 && !(innerWidth<=900 && s===1);
    if(!sheet.visible)continue;
    const a=state.paper*(u?smooth(u,.84,1):1);
    const scale=Math.min(height*.26,space*1.12);
    sheet.scale.setScalar(scale*(.6+.4*a+1.24*Math.sin(Math.PI*smooth(p,3,18))));
    const transit=smooth(p,3,18);
    sheet.position.set(s*(edge+.24*scale)*a,height*(.14+.09*s+.014*Math.sin(t+s)+.1*Math.sin(transit*Math.PI)),
      -90+440*transit);
    sheet.rotation.set(.16*Math.sin(t+s),s*.32,-s*(.33+.07*Math.sin(t)+state.scan*.35));
    sheet.material.opacity=a*.94;
    const pos=sheet.geometry.attributes.position;
    for(let i=0;i<pos.count;i++){
      const v=pos.getY(i);
      pos.setZ(i,.065*Math.sin(v*6+t+s)+.25*(1-a)*Math.abs(v)+.08*pos.getX(i)**2);
    }
    pos.needsUpdate=true;
    sheet.geometry.computeVertexNormals();
  }
  if(slot.opening){
    wasOpening=true;
    openingShot((performance.now()-intro.start)*.001);
  }
  renderer.render(scene,camera);
}
fit();
render(performance.now());
slot.prepend(canvas);
slot.append(tap);
slot.classList.add('modeled');
new ResizeObserver(fit).observe(slot);
new ResizeObserver(fit).observe(phone);

gsap.ticker.add(now=>{
  if(document.hidden || now-last<.015)return;
  adapt((now-last)*1000);
  last=now;
  render(now*1000);
});
