import numpy as np, soundfile as sf, soxr
SR=48000; D=18.0
def load(p):
    x,sr=sf.read(p,always_2d=True)
    if sr!=SR: x=soxr.resample(x,sr,SR)
    if x.shape[1]==1: x=np.repeat(x,2,1)
    return x[:, :2]
out=np.zeros((int(D*SR),2))
m=load('sound/music/free_edm_song_seg.flac')[:len(out)]
n=len(m); fade=int(1.5*SR); env=np.ones(n); env[-fade:]=np.linspace(1,0,fade)
out[:n]+=m*env[:,None]*0.5
def add(name,t,g=1.0,peak=0):
    x=load(f'sound/sfx/{name}.wav'); i=int(max(0,t-peak)*SR); j=min(len(out),i+len(x)); out[i:j]+=x[:j-i]*g
for k in range(3): add('impact',0.05+k*0.28,0.5,peak=0.13)
for k in range(3): add('whoosh',0.1+k*0.12,0.35,peak=0.05)
add('pop',1.2,0.6); add('whoosh_deep',2.95,0.5,peak=0.53)
add('flip',3.05,0.6); add('tick',3.6,0.4); add('tick',3.65,0.4); add('tick',3.7,0.4); add('tick',3.75,0.4)
add('riser',5.0,0.35,peak=1.6); add('flash',5.05,0.7,peak=0.07); add('slam',5.15,0.6,peak=0.18)
add('whoosh',6.6,0.5,peak=0.05)
add('pop',7.0,0.5)
for k in range(4): add('pop',7.5+k*0.18,0.45)
for k in range(3): add('stamp',8.3+k*0.15,0.45,peak=0.2)
for k in range(10): add('tick',7.3+k*0.26,0.3)
add('whoosh_deep',10.95,0.55,peak=0.53)
add('impact',11.4,0.5,peak=0.13); add('pop',11.95,0.5); add('pop',12.4,0.5)
add('whoosh',13.7,0.6,peak=0.05)
add('slam',14.15,0.6,peak=0.18); add('impact',14.35,0.5,peak=0.13); add('pop',14.6,0.6); add('pop',14.8,0.5)
pk=np.max(np.abs(out)); out=np.tanh(out/max(pk,1e-9)*1.2)*0.9
sf.write('hf_sortie/assets/mix.wav',out,SR); print('ok')
