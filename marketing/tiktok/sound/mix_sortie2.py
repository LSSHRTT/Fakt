import numpy as np, soundfile as sf, soxr
SR=48000; D=20.0
def load(p):
    x,sr=sf.read(p,always_2d=True)
    if sr!=SR: x=soxr.resample(x,sr,SR)
    if x.shape[1]==1: x=np.repeat(x,2,1)
    return x[:, :2]
out=np.zeros((int(D*SR),2))
m=load('sound/music/free_edm_song_seg.flac')[:len(out)]
n=len(m); fade=int(1.2*SR); env=np.ones(n); env[-fade:]=np.linspace(1,0,fade)
out[:n]+=m*env[:,None]*0.5
def add(name,t,g=1.0,peak=0):
    x=load(f'sound/sfx/{name}.wav'); i=int(max(0,t-peak)*SR); j=min(len(out),i+len(x)); out[i:j]+=x[:j-i]*g
# 1 accroche
add('impact',0.0,0.6); add('slam',0.47,0.55,peak=0.18); add('slam',0.94,0.6,peak=0.18)
add('pop',1.45,0.6); add('whoosh',2.2,0.45,peak=0.05); add('flip',2.45,0.7); add('whoosh_deep',2.7,0.5,peak=0.53)
# 2 orbite
add('flash',2.81,0.5,peak=0.07)
for t in [0.12,0.7,1.29,1.88]: add('stamp',2.81+t,0.5,peak=0.2)
for t in [0.66,1.25,1.84]: add('whoosh',2.81+t,0.35,peak=0.05)
add('riser',4.6,0.3,peak=1.6); add('flash',5.43,0.6,peak=0.07)
# 3 scan
for t in [0.25,0.72,1.19]: add('impact',5.63+t,0.4,peak=0.13)
add('tick',5.63+0.94,0.6); add('tick',5.63+1.06,0.6)
add('pop',7.13,0.55); add('flash',7.60,0.8,peak=0.07)
# 4 tunnel
add('whoosh',8.44,0.55,peak=0.05)
for i in range(4): add('whoosh',8.64+i*0.75+0.6,0.3,peak=0.05)
for t in [0.3,0.72,1.14,1.56,1.95]: add('pop',8.44+t,0.5)
add('riser',10.6,0.4,peak=1.6); add('whoosh_deep',11.64,0.6,peak=0.53)
# 5 resultat (drop)
add('slam',12.21,0.8,peak=0.18); add('impact',12.21,0.7,peak=0.13)
for t in [0.47,0.7,0.94,1.17]: add('stamp',12.19+t,0.45,peak=0.2)
add('pop',13.30,0.5); add('pop',13.75,0.55); add('whoosh_deep',14.58,0.55,peak=0.53)
# 6 vitesse
t=15.0; dt=0.2
while t<16.95: add('tick',t,0.35); t+=dt; dt=max(0.07,dt*0.9)
add('pop',15.3,0.5); add('slam',15.75,0.75,peak=0.18); add('impact',15.75,0.5,peak=0.13); add('pop',16.22,0.5)
add('whoosh_deep',17.05,0.6,peak=0.53)
# 7 appel a l'action
add('flash',17.5,0.6,peak=0.07); add('pop',17.62,0.5); add('stamp',17.75,0.55,peak=0.2); add('pop',17.85,0.45); add('pop',18.0,0.5); add('pop',18.7,0.45)
pk=np.max(np.abs(out)); out=np.tanh(out/max(pk,1e-9)*1.2)*0.9
sf.write('hf_sortie2/assets/mix.wav',out,SR); print('ok')
