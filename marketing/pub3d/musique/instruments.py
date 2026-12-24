"""Petits instruments faits maison (cordes pincées, xylophone, basse, claquements, pas) : chaque musique les importe et écrit dans `out`."""
import numpy as np,subprocess,os
SR=48000; D=float(os.environ.get('DUREE',20.4)); N=int(D*SR); out=np.zeros((N+SR*3,2)); rg=np.random.default_rng(7)
hz=lambda m:440*2**((m-69)/12)
def corde(m,d=.9,force=1.,mou=.5): # Karplus-Strong : une corde pincée
    f=hz(m); p=int(SR/f)+1; vit=f*(p+.5)/SR; nf=int(d*SR); n=int(nf*vit)+2; b=rg.uniform(-1,1,p); k=max(1,int(2+mou*10)); b=np.convolve(np.r_[b,b,b],np.ones(k)/k,'same')[p:2*p]; b-=b.mean(); y=np.empty(n); amort=.996-.0022*max(0,(m-52)/12)
    y[:p]=b[:min(p,n)] if n>=p else b[:n]
    for i in range(p,n,p): seg=y[i-p:i]; prev=np.r_[y[i-p-1] if i-p-1>=0 else 0,seg[:-1]]; z=amort*.5*(seg+prev); y[i:i+p]=z[:max(0,min(p,n-i))]
    y=np.interp(np.arange(nf)*vit,np.arange(n),y); n=nf  # accordée juste
    y*=np.exp(-np.arange(n)/SR*2.2)*np.minimum(1,(n-np.arange(n))/(.02*SR)); return force*y/np.abs(y).max()
def xylo(m,d=.5,force=1.):
    t=np.arange(int(d*SR))/SR; f=hz(m); return force*(np.sin(2*np.pi*f*t)*np.exp(-t*9)+.35*np.sin(2*np.pi*f*3.93*t)*np.exp(-t*22)+.12*np.sin(2*np.pi*f*9.2*t)*np.exp(-t*60))
def basse(m,d=.42,force=1.):
    t=np.arange(int(d*SR))/SR; f=hz(m); return force*np.tanh(1.4*(np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)))*np.exp(-t*5.2)*np.minimum(1,t/.006)*np.minimum(1,(d-t)/.03)
def clap(force=1.):
    t=np.arange(int(.16*SR))/SR; b=rg.normal(size=len(t)); b=np.convolve(b,[1,-.92],'same'); e=sum(np.where(t>=a,np.exp(-(t-a)*k),0) for a,k in [(0,220),(.011,220),(.022,38)]); y=b*e; return force*y/np.abs(y).max()
def shaker(force=1.):
    t=np.arange(int(.07*SR))/SR; b=np.diff(rg.normal(size=len(t)+1)); return force*b/np.abs(b).max()*np.minimum(1,t/.012)*np.exp(-t*55)
def pied(force=1.):
    t=np.arange(int(.22*SR))/SR; return force*np.sin(2*np.pi*(52*t+38*(1-np.exp(-t*28))/28*1.6))*np.exp(-t*15)
def pose(x,t,pan=0.):
    i=int(t*SR)
    if i<0 or i>=N: return
    j=min(len(out),i+len(x)); a=(pan+1)*np.pi/4; out[i:j,0]+=x[:j-i]*np.cos(a)*1.2; out[i:j,1]+=x[:j-i]*np.sin(a)*1.2
def boite(m,d=1.6,force=1.): # boîte à musique
    t=np.arange(int(d*SR))/SR; f=hz(m); return force*(np.sin(2*np.pi*f*t)*np.exp(-t*3.2)+.3*np.sin(2*np.pi*f*2.01*t)*np.exp(-t*5)+.22*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*16)+.05*np.sin(2*np.pi*f*8.9*t)*np.exp(-t*40))*np.minimum(1,t/.0015)
def fini(nom,reverb=.16): # réverbération courte, niveau, fichier
    ir=rg.normal(size=(int(.55*SR),2))*np.exp(-np.arange(int(.55*SR))/SR*9)[:,None]; ir/=np.sqrt((ir**2).sum(0)); L=len(out)+len(ir); w=np.stack([np.fft.irfft(np.fft.rfft(out[:,c],L)*np.fft.rfft(ir[:,c],L),L)[:len(out)] for c in (0,1)],1); x=(out+reverb*w)[:N]; x=np.tanh(x*.9); x/=np.abs(x).max()/.9; x[-int(.25*SR):]*=np.linspace(1,0,int(.25*SR))[:,None]
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),nom); subprocess.run(['ffmpeg','-v','error','-y','-f','f64le','-ac','2','-ar',str(SR),'-i','-','-sample_fmt','s16',p],input=x.tobytes(),check=True); return x,p
