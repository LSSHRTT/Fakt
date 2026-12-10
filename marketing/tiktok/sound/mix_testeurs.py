import numpy as np, soundfile as sf, soxr, sys
NOMUSIC = '--sans-musique' in sys.argv
SR=48000; D=20.5
def load(p):
    x,sr=sf.read(p,always_2d=True)
    if sr!=SR: x=soxr.resample(x,sr,SR)
    if x.shape[1]==1: x=np.repeat(x,2,1)
    return x[:, :2]
out=np.zeros((int(D*SR),2))
m=load('sound/music/free_edm_song_seg.flac')[:len(out)]
n=len(m); fade=int(1.2*SR)
env=np.ones(n); env[-fade:]=np.linspace(1,0,fade); env[:int(0.02*SR)]=np.linspace(0,1,int(0.02*SR))
if not NOMUSIC: out[:n]+=m*env[:,None]*0.55
def add(name,t,g=1.0,peak=None,cut=None):
    x=load(f'sound/sfx/{name}.wav')
    if cut: x=x[int(cut[0]*SR):int(cut[1]*SR)]
    if peak is not None: t=t-peak
    i=int(max(0,t)*SR); j=min(len(out),i+len(x)); out[i:j]+=x[:j-i]*g
B=60/128
# plan 1
add('pop',0.47,0.5); add('pop',0.94,0.6)
add('whoosh_deep',1.875,0.45,peak=0.53)
add('riser',2.78,0.5,peak=1.6)
add('slam',2.82,0.8,peak=0.18)
# plan 2
add('impact',3.29,0.45,peak=0.13); add('impact',3.76,0.45,peak=0.13)
for i in range(7): add('tick',4.22+0.3+i*0.035,0.5)
add('stamp',4.70+0.22,0.8,peak=0.2)
add('whoosh',5.16,0.6,peak=0.05)
ts=np.cumsum(np.linspace(0.03,0.11,10)); 
for k,t in enumerate(ts): add('tick',5.36+t-ts[0],0.55)
add('slam',5.98,0.6,peak=0.18)
add('whoosh',6.5,0.55,peak=0.05)
# plan 3
for i in range(12): add('flip',6.56+0.3+i*0.11+0.3,0.7)
add('glitch',8.91,0.5); add('impact',8.95,0.5,peak=0.13)
add('whoosh_deep',11.15,0.5,peak=0.53)
# plan 4
for t in (11.25,12.66,14.06): add('whoosh',t,0.55,peak=0.05); add('pop',t+0.1,0.5)
add('whoosh_deep',15.42,0.5,peak=0.53); add('slam',15.47,0.6,peak=0.18)
# plan 5
add('msg_in',15.72,0.7); add('typing',16.1,0.35,cut=(0.2,0.55)); add('msg_out',16.47,0.7)
add('typing',16.95,0.3,cut=(0.2,0.45)); add('msg_in',17.22,0.7)
add('whoosh',18.0,0.5,peak=0.05)
add('flash',18.34,0.6,peak=0.07); add('impact',18.36,0.6,peak=0.13)
pk=np.max(np.abs(out)); out=np.tanh(out/ max(pk,1e-9)*1.2)*0.9
sf.write('sound/mix_testeurs_sfx.wav' if NOMUSIC else 'sound/mix_testeurs.wav',out,SR)
print('ok',pk)
