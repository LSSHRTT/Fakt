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

// Interpolate the sphere coordinates, not the finished highlights. Evaluate
// the moving aurora and the rim at each pixel so the mesh stays invisible.
const hero = group(scene);
const sphere = new T.SphereGeometry(1,56,36);
const shell = new T.SphereGeometry(1,128,88);
const glass = new T.ShaderMaterial({
  transparent:true, depthWrite:false, toneMapped:false,
  uniforms:{phase:{value:0}},
  vertexShader:`
    varying vec3 localPos;
    varying vec3 viewNormal;
    void main(){
      localPos=position;
      viewNormal=normalMatrix*normal;
      gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);
    }`,
  fragmentShader:`
    varying vec3 localPos;
    varying vec3 viewNormal;
    uniform float phase;
    void main(){
      vec3 p=normalize(localPos);
      vec3 n=normalize(viewNormal);
      float rim=1.0-clamp(n.z,0.0,1.0);
      rim*=rim;
      float wave=p.y+.25*sin(3.0*p.x+phase)+.10*cos(7.0*p.x-phase)+.24;
      // Rounded crest, with a broad glow under the narrow band.
      float glow=.78*exp(-3.0*(sqrt(wave*wave+.0049)-.07))
                +.22*exp(-1.85*wave*wave);
      float top=smoothstep(.15,.95,p.y);
      float shine=max(0.0,dot(n,normalize(vec3(-.5,.7,.5))));
      float edge=max(0.0,dot(n,normalize(vec3(.9,.2,.3))));
      vec3 c=mix(vec3(.016,.185,.092),vec3(.06,1.,.55),glow);
      c+=vec3(.06,.48,.32)*top+vec3(.79,1.65,1.4)*rim;
      c+=vec3(.72,.79,.77)*pow(shine,32.0)+vec3(.23)*pow(shine,125.0);
      c+=vec3(.55,1.,.85)*pow(edge,22.0);
      // Palette is defined in sRGB. Feed linear values into Three's output stage.
      c=clamp(c,0.,1.);
      c.b=min(c.b,c.g);
      vec3 linearRGB=mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c));
      float seamMask=smoothstep(.57,.84,max(abs(p.x),abs(p.y)));
      gl_FragColor=vec4(linearRGB,.9+.1*max(rim,seamMask));
      #include <colorspace_fragment>
    }`
});
const body=mesh(hero,shell,glass);
body.scale.set(1,1.08,.82);
function oval(parent,mat,x,y,z,a,b,c,angle=0) {
  const o = mesh(parent,sphere,mat,x,y,z);
  o.scale.set(a,b,c);
  o.rotation.z=angle;
  return o;
}
const jade = new T.MeshPhongMaterial({color:0x11df86,shininess:60,specular:0xbaffea});
const dark = new T.MeshBasicMaterial({color:0x021b1b});
const white = new T.MeshBasicMaterial({color:0xffffff});

const arms=[], leaves=[], eyes=[];
for(const s of [-1,1]) {
  oval(hero,jade,s*.45,-1,0,.32,.2,.34);
  const arm = group(hero);
  arm.position.set(s*.87,-.19,0);
  oval(arm,jade,s*.25,0,0,.41,.19,.21);
  arms.push(arm);
  leaves.push(oval(hero,jade,s*.3,1.24,0,.42,.18,.16,s*.57));
  const eye=group(hero);
  eye.position.set(s*.35,.27,.79);
  oval(eye,dark,0,0,0,.116,.156,.085);
  oval(eye,white,-.032,.057,.08,.036,.046,.026);
  eyes.push(eye);
}
const smile = new T.QuadraticBezierCurve3(
  new T.Vector3(-.14,.11,.84),new T.Vector3(0,-.07,.87),new T.Vector3(.14,.11,.84));
const mouth=group(hero);
mesh(mouth,new T.TubeGeometry(smile,40,.026,16,false),dark);
for(const end of [smile.v0,smile.v2]){
  oval(mouth,dark,end.x,end.y,end.z,.026,.026,.026);
}
const coin = group(hero);
coin.position.set(0,-.47,.87);
const gold = new T.MeshPhongMaterial({color:0xffbd36,specular:0xffedb5,shininess:22});
mesh(coin,new T.CylinderGeometry(.31,.31,.08,96),gold).rotation.x=Math.PI/2;
const bevel=new T.MeshPhongMaterial({color:0xffda73,specular:0xfffada,shininess:35,emissive:0x643300});
mesh(coin,new T.TorusGeometry(.287,.022,16,96),bevel,0,0,.05);
function texture(width,height,paint) {
  const c=document.createElement('canvas');
  c.width=width; c.height=height;
  paint(c.getContext('2d'));
  const map=new T.CanvasTexture(c);
  map.colorSpace=T.SRGBColorSpace;
  return map;
}
const euro=texture(256,256,ctx=>{
  ctx.font='bold 208px Arial'; ctx.fillStyle='#78420b'; ctx.textAlign='center';
  ctx.fillText('€',128,202);
});
mesh(coin,new T.PlaneGeometry(.48,.48),new T.MeshBasicMaterial({map:euro,transparent:true}),0,0,.055);

// Use the same sample values as the readable HTML scan.
const receipt=texture(384,540,ctx=>{
  ctx.fillStyle='#f6fff9'; ctx.fillRect(0,0,384,540);
  ctx.fillStyle='#004536'; ctx.font='bold 36px sans-serif'; ctx.fillText('Électricité',28,64);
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
tap.addEventListener('click',()=>{
  if(jump?.isActive())return;
  bounce.spin=0;
  leap();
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
function orbitCoins(p,t,span){
  const turn=smooth(p,76,97);
  coins.forEach((c,i)=>{
    const start=75+(i%6)*.8;
    const grow=smooth(p,start,start+6);
    const fade=i<3?1:1-smooth(p,87,98);
    c.visible=grow*fade>.005;
    if(!c.visible)return;
    const angle=i*2.4+turn*5.7+t*.18;
    const radius=span*(.37+.06*Math.sin(i+2*t));
    const dx=[-.36,.36,.33][i]??0;
    const dy=[.23,.12,-.20][i]??0;
    const settle=i<3?smooth(p,88,98):0;
    const u=mix(Math.sin(angle)*radius,span*dx,settle);
    const v=mix(Math.cos(angle)*radius*.75,height*dy,settle);
    c.position.set(mix((i%6-2.5)*span*.09,u,turn),
      mix((i<6 ? .065 : -.065)*height,v,turn)+span*.016*Math.sin(t*2+i),
      Math.cos(angle)*span*.23*(1-settle));
    c.rotation.set(.22*Math.sin(t+i),turn*Math.PI*4+.55*Math.cos(angle),.35*Math.sin(angle));
    c.scale.setScalar(span*grow*fade*(.095+settle*.085));
  });
}
function render(now){
  const t=now*.001;
  const p=slot.filmPosition||0;
  const joy=smooth(p,81,98), scan=smooth(p,5,21);
  const state={joy,scan,show:1-smooth(p,6,16)+smooth(p,80,95),paper:1-smooth(p,10,20)};
  const span=Math.min(width,height*.83);
  orbitCoins(p,t,span);
  device.visible=p<44;
  const chassisAlpha=1-smooth(p,36,44);
  metal.opacity=chassisAlpha;
  mount.matrix.copy(flip).multiply(cssMatrix(rig)).multiply(cssMatrix(phone)).multiply(flip);
  mount.matrixWorldNeedsUpdate=true;

  key.position.x=-4+2*x+1.6*state.joy;
  key.intensity=2+.35*state.scan+.6*state.joy;
  const edge=height*.245;
  const space=width*.5-edge;
  const size=mix(Math.min(height*.119,space*.5),span*.254,joy);
  const hop=Math.sin(Math.PI*smooth(p,89,99));
  hero.visible=state.show>.01 && size>12;
  tap.hidden=!hero.visible || state.show<.85;
  if(hero.visible){
    const stretch=1+.019*Math.sin(t*2.7)+bounce.stretch;
    const k=size*state.show;
    hero.scale.set(k/Math.sqrt(stretch),k*stretch,k/Math.sqrt(stretch));
    lookX+=(x-lookX)*.12;
    lookY+=(y-lookY)*.12;
    const blink=1-.96*Math.max(0,1-Math.abs(t%4.3-2.6)/.105);
    eyes.forEach((eye,i)=>{
      eye.position.x=(i?1:-1)*.35+lookX*.09;
      eye.position.y=.27+lookY*.08;
      eye.scale.y=blink*(1-.18*state.joy);
    });
    mouth.scale.set(1+.26*state.joy,1+.3*state.joy,1);
    hero.position.set(mix(edge+size*.87,0,smooth(p,79,94)),
      height*mix(-.235,.015,joy)+size*(.07+.04*joy)*Math.sin(t*3),0);
    hero.position.y+=size*(bounce.lift*(1.15-.54*joy)+.33*hop);
    hero.rotation.set(-lookY*.38,-.22+lookX*.52,.08*Math.sin(t*2)-.16*bounce.lift);
    const diameter=Math.max(44,size*2.4);
    tap.style.width=tap.style.height=diameter+'px';
    tap.style.transform='translate(-50%,-50%) translate('+hero.position.x+'px,'+(-hero.position.y)+'px)';
    glass.uniforms.phase.value=t%(2*Math.PI);
    coin.rotation.y=.35*Math.sin(t*2)+bounce.spin+joy*2*Math.PI;
    arms[0].rotation.z=.8-state.joy*1.8-bounce.lift*.65;
    arms[1].rotation.z=.9+.3*Math.sin(t*5);
    leaves.forEach((leaf,i)=>leaf.rotation.z=(i?1:-1)*(.57+.11*Math.sin(t*3)+bounce.stretch*1.6));
  }
  for(const sheet of sheets){
    const s=sheet.userData.side;
    sheet.visible=state.paper>.01 && !(innerWidth<=900 && s===1);
    if(!sheet.visible)continue;
    const a=state.paper;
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
