#version 460 core
#include <flutter/runtime_effect.glsl>

// Orthographic rays intersect each ellipsoid analytically. The spherical
// unwrap puts the seam on the back. The badge uses a separate planar UV.
uniform vec2 sizePx;
uniform float phase;
uniform float mood;
out vec4 fragColor;

const float pi=3.14159265;
vec2 rotate2(vec2 p,float a){
  float c=cos(a), s=sin(a);
  return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
vec2 unwrap(vec3 v){
  return vec2(.5+atan(v.x,v.z)/(2.*pi),.5+asin(clamp(v.y,-1.,1.))/pi);
}
float disc(vec2 p,float radius,float aa){
  return 1.-smoothstep(radius-aa,radius+aa,length(p));
}
vec3 glass(vec3 n,vec2 uv){
  float rim=pow(1.-max(n.z,0.),2.);
  vec2 q=uv*vec2(24.,12.);
  q+=.14*sin(q.yx*1.7);
  vec2 facet=fract(vec2(q.x+q.y,q.y-q.x))-.5;
  float sparkle=.16*(facet.x-facet.y)*smoothstep(.0,.68,1.-n.z+.24);
  vec3 c=mix(vec3(.008,.20,.16),vec3(.035,.92,.44),.5+.45*n.y+sparkle);
  float inner=smoothstep(.48,.91,length(n.xy));
  c=mix(c,vec3(.0,.11,.095),.61*inner);
  c+=vec3(.03,.34,.17)*smoothstep(.5,.91,-n.y);
  c+=vec3(.04,.44,.28)*pow(max(0.,1.-n.z),1.42);
  vec2 spot=(n.xy-vec2(-.37+.065*sin(phase),.62))*vec2(4.,8.);
  spot.y+=spot.x*.68;
  c+=vec3(.82,.93,.87)*exp(-dot(spot,spot)*1.8);
  c+=vec3(.19,.82,.59)*pow(max(0.,dot(n,normalize(vec3(.74,-.6,.24)))),48.);
  c+=vec3(.1,.42,.26)*exp(-35.*abs(n.y+.67+.16*n.x))*smoothstep(.48,1.,n.z);
  vec3 light=normalize(vec3(-.44+.09*sin(phase),.77,.57));
  c+=vec3(.83,1.,.96)*pow(max(dot(n,light),0.),27.);
  c+=vec3(.14,.66,.54)*pow(max(dot(n,normalize(vec3(.86,.43,.28))),0.),14.);
  return mix(c,vec3(.73,1.,.9),rim);
}
vec4 limb(vec2 p,vec2 axes,float angle,float aa){
  vec2 v=rotate2(p,-angle)/axes;
  float a=disc(v,1.,aa/axes.y);
  if(a<.001)return vec4(0.);
  vec3 hit=vec3(v,sqrt(max(0.,1.-dot(v,v))));
  vec3 n=normalize(hit/vec3(axes,axes.y));
  n.xy=rotate2(n.xy,angle);
  return vec4(glass(n,unwrap(hit))*a,a);
}
vec4 over(vec4 front,vec4 back){return front+back*(1.-front.a);}
void main(){
  vec2 p=(FlutterFragCoord().xy/sizePx-.5)*3.24;
  p.y=.19-p.y;
  float aa=2.6/sizePx.x;
  float wave=sin(phase);
  float yaw=.17*wave;
  bool sad=mood==1.;
  bool looking=mood==2.;
  bool joy=mood==3.;
  bool asleep=mood==4.;
  vec4 c=vec4(0.);
  for(int i=0;i<2;i++){
    float s=i==0?-1.:1.;
    float up=joy?.52:(i==1 && !asleep && !sad?.35+.14*sin(phase*2.):-.30);
    c=over(limb(p-vec2(s*1.02,up*.55),vec2(.42,.145),s*up*1.6,aa),c);
    c=over(limb(p-vec2(.48*s,-.94),vec2(.31,.17),s*.13,aa),c);
    c=over(limb(p-vec2(.30*s,1.15),vec2(.39,.14),s*(.55+.08*wave),aa),c);
  }
  vec2 v=p/vec2(1.-.048*p.y,1.045);
  float a=disc(v,1.,aa);
  if(a>0.){
    vec3 hit=vec3(v,sqrt(max(0.,1.-dot(v,v))));
    vec3 local=hit;
    local.xz=rotate2(hit.xz,yaw);
    vec2 uv=unwrap(local);
    vec3 body=glass(normalize(hit/vec3(1.,1.045,.84)),uv);
    vec2 face=(uv-.5)*vec2(2.*pi,pi);
    vec3 ink=vec3(.009,.065,.052);
    vec2 eye=vec2(abs(face.x)-.383,face.y-.254);
    float blink=smoothstep(.988,1.,cos(phase));
    float lid=(asleep||joy)?1.:blink;
    eye.y-=lid*(joy?.042:-.028)*(1.-pow(clamp(eye.x/.105,-1.,1.),2.));
    eye.y/=mix(1.37,.27,lid);
    body=mix(body,ink,disc(eye,.096,aa));
    body=mix(body,vec3(1.),disc(eye-vec2(-.021,.028),.03,aa)*(1.-lid));
    vec2 mouth=face-vec2(0.,-.015);
    float curve=mouth.y+(sad?-1.:1.)*.058;
    float smile=length(vec2(max(0.,abs(mouth.x)-.125),curve-(sad?-1.:1.)*3.*pow(min(abs(mouth.x),.125),2.)));
    body=mix(body,ink,looking?disc(mouth,.065,aa):1.-smoothstep(.022-aa,.022+aa,smile));
    // Coin coordinates project the front surface into a circular UV island.
    vec2 coinUV=(local.xy-vec2(0.,-.5))/.307;
    float r=length(coinUV);
    vec3 gold=mix(vec3(.78,.385,.055),vec3(1.,.91,.54),.5+.5*sin(2.6*coinUV.y-coinUV.x+wave));
    gold+=.23*smoothstep(.8,.87,r);
    vec2 e=coinUV-vec2(.08,0.);
    float letter=max(abs(length(e)-.48)-.079,e.x-.262);
    letter=min(letter,max(abs(e.x+.265)-.403,abs(abs(e.y)-.121)-.048));
    gold=mix(gold,vec3(.46,.22,.025),1.-smoothstep(-2.*aa,2.*aa,letter));
    body=mix(body,gold,disc(coinUV,1.,aa*3.));
    c=over(vec4(body*a,a),c);
  }
  if(looking){
    // Round lens with local planar UVs, held just above the cheek.
    vec2 l=p-vec2(.45+.07*wave,.23+.06*cos(phase));
    vec2 grip=rotate2(l,.79);
    float h=disc(vec2(grip.x-clamp(grip.x,.32,.72),grip.y),.072,aa);
    c=over(vec4(vec3(.91,.64,.2)*h,h),c);
    float rim=disc(l,.388,aa)-disc(l,.32,aa);
    vec3 metal=mix(vec3(.64,.33,.06),vec3(1.,.94,.57),.48+.45*sin(l.y*15.+l.x*7.));
    c=over(vec4(metal*rim,rim),c);
    float reflection=.16*disc(l,.32,aa)+.56*disc((l-vec2(-.14,.18))*vec2(.58,1.),.048,aa);
    c=over(vec4(vec3(.72,1.,1.)*reflection,reflection),c);
  }
  fragColor=c;
}
