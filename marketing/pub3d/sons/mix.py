"""python3 sons/mix.py <film>  →  mixe voix, musique et bruitages d'après films/<film>.son.json (depuis marketing/pub3d)."""
import json,sys,subprocess,numpy as np
SR=48000
def load(p):
    r=subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout
    return np.frombuffer(r,np.float32).reshape(-1,2).astype(np.float64)
def ton(x,k): # change la hauteur (et la durée) d'un bruitage, pour varier les répétitions
    n=int(len(x)/k); i=np.linspace(0,len(x)-1,n); return np.stack([np.interp(i,np.arange(len(x)),x[:,c]) for c in (0,1)],1)
def lisse(x,k): # moyenne glissante sur k valeurs : comme np.convolve(x,np.ones(k)/k,'same'), mais immédiate
    n=len(x); c=np.concatenate([[0],np.cumsum(x)]); i=np.arange(n)+(k-1)//2+1; return (c[np.minimum(n,i)]-c[np.clip(i-k,0,n)])/k
def rms(x,s=.03): return np.sqrt(np.maximum(lisse((x**2).mean(1),int(s*SR)),0))
film=sys.argv[1]; J=json.load(open(f'films/{film}.son.json')); N=int(J['duree']*SR); voix=np.zeros((N,2)); mus=np.zeros((N,2)); fx=np.zeros((N,2))
def pose(b,x,t):
    i=int(t*SR)
    if i<0: x=x[-i:]; i=0
    j=min(N,i+len(x)); b[i:j]+=x[:j-i]
v=load(J['voix']['fichier'])
for a,b,t,*db in J['voix']['morceaux']:   # 4e valeur facultative : gain en dB
    m=v[int(a*SR):int(b*SR)].copy(); f=int(.012*SR); m[:f]*=np.linspace(0,1,f)[:,None]; m[-f:]*=np.linspace(1,0,f)[:,None]; pose(voix,m*10**((db[0] if db else 0)/20),t)
act=rms(voix,.05); g=.1/np.sqrt((voix[act>.02]**2).mean()); voix*=g            # voix à -20 dBFS efficaces
if 'musique' in J:
    M=load(J['musique']['fichier']); M=M*(.1/np.sqrt((M**2).mean()))
    for a,b,t,fi,fo in J['musique']['morceaux']:
        m=M[int(a*SR):int(b*SR)].copy(); k,l=max(1,int(fi*SR)),max(1,int(fo*SR)); m[:k]*=np.linspace(0,1,k)[:,None]; m[-l:]*=np.linspace(1,0,l)[:,None]; pose(mus,m,t)
    e=np.clip(rms(voix,.25)/.05,0,1); e=lisse(e,int(.12*SR))
    mus*=(10**((J['musique'].get('seule',-3)*(1-e)+J['musique'].get('sous_voix',-13)*e)/20))[:,None]
C={}
for c in J['bruits']:
    n,t,db=c[:3]; k=c[3] if len(c)>3 else 1
    if n not in C:
        x=load(f'sons/{n}.wav'); C[n]=x/np.abs(x).max()
    x=ton(C[n],k) if k!=1 else C[n]; a=np.abs(x).max(1); pose(fx,x*10**(db/20),t+.02-np.argmax(a>.35*a.max())/SR)
out=voix+mus+fx; out=np.tanh(out*1.15)/1.15; out/=max(1,np.abs(out).max()/.95)
p=sys.argv[2] if len(sys.argv)>2 else f'/tmp/{film}.wav'
subprocess.run(['ffmpeg','-v','error','-y','-f','f64le','-ac','2','-ar',str(SR),'-i','-','-c:a','pcm_s24le',p],input=out.tobytes(),check=True)
db=lambda x:round(20*np.log10(np.sqrt((x**2).mean())+1e-9),1); print(p,'voix',db(voix),'musique',db(mus),'bruits',db(fx),'crête',round(np.abs(out).max(),2))
