"""python3 musique/compose_box.py : musique originale de « La promo de la box » (cordes pincées, xylophone, claquements de doigts) → musique/box_originale.flac
Fête (0 → 3,9 s), les mois qui passent (3,9 → 8,8), silence avant le « pouf » (9,32), pointe des pieds (10,8 → 12,8), retour de la fête (12,85 → fin)."""
import numpy as np,subprocess,os
SR=48000; D=20.4; N=int(D*SR); out=np.zeros((N+SR*3,2)); rg=np.random.default_rng(7)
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
B=60/126  # une noire
AC=[[60,64,67],[57,60,64],[65,69,72],[67,71,74]]; BA=[36,33,41,43]
AIR=[(0,76),(.5,79),(1,84),(1.5,79),(2,81),(3,79),(4,76),(4.5,72),(5,76),(6,74),(6.5,76),(7,72),(8,77),(8.5,81),(9,84),(10,81),(10.5,77),(11,79),(12,83),(12.5,79),(13,86),(14,83),(14.5,79),(15,74)]
def fete(t0,t1,vol=1.,intro=0):
    n=int(np.ceil((t1-t0)/B))
    for k in range(n):
        t=t0+k*B; m=(k//2+intro)%4
        if t>=t1-.05: break
        pose(basse(BA[m] if k%2==0 else BA[m]+7,.4,.62*vol),t); 
        if k%2==0: pose(pied(.7*vol),t)
        else: pose(clap(.34*vol),t,.12)
        for q in (.5,): [pose(corde(x,.42,.26*vol,.25),t+q*B+i*.012,-.3) for i,x in enumerate(AC[m])]
        for q in (0,.25,.5,.75): pose(shaker((.1 if q else .15)*vol),t+q*B,.4)
    k=0
    while True:
        fini=True
        for b,m in AIR:
            t=t0+(b+k*16)*B
            if t<t1-.08: pose(corde(m,.8,.4*vol,.15),t,.1); pose(xylo(m+12,.45,.16*vol),t,.32); fini=False
        k+=1
        if fini: break
fete(.0,3.86)
# les mois passent : tic-tac et pizzicati qui montent, de plus en plus serrés
gam=[57,60,64,69,72,76,81,84,88]; t=3.95; k=0
while t<8.72:
    u=(t-3.95)/4.8; p=.36-.2*u; m=gam[min(8,int(u*6))+(0 if k%2 else 1) if int(u*6)<8 else 8]; pose(corde(m-12 if k%4==0 else m,.35,.32+.18*u,.3),t,-.25 if k%2 else .25)
    if k%2==0: pose(xylo(96,.12,.1),t,.5)
    else: pose(xylo(91,.12,.08),t,-.5)
    if k%4==0: pose(basse(33+int(u*4),.3,.4),t)
    t+=p; k+=1
# pointe des pieds : le prix grimpe sans faire de bruit
for i,m in enumerate([45,47,48,50,51,52,54,55,56,57,59,60,61,63]):
    t=10.93+i*1.72/13; pose(corde(m,.22,.36,.7),t,-.2+.03*i); pose(corde(m+12,.18,.14,.4),t,.2)
fete(12.86,17.1,.9,2); 
# final
for i,m in enumerate([60,64,67,72,76,79,84]): pose(corde(m,2.4,.4,.2),17.22+i*.028,-.3+.1*i); pose(xylo(m+12,.9,.12),17.22+i*.028,.3)
pose(basse(36,1.4,.8),17.22); pose(pied(.9),17.22); fete(17.22+2*B,19.2,.62,0)
for i,m in enumerate([72,76,79,84]): pose(corde(m,1.6,.36,.2),19.42+i*.04); pose(xylo(m+12,.8,.14),19.42+i*.04,.2)
pose(basse(36,1.,.7),19.42); pose(clap(.3),19.42)
# petite pièce : réverbération courte
ir=rg.normal(size=(int(.55*SR),2))*np.exp(-np.arange(int(.55*SR))/SR*9)[:,None]; ir/=np.sqrt((ir**2).sum(0)); L=len(out)+len(ir); w=np.stack([np.fft.irfft(np.fft.rfft(out[:,c],L)*np.fft.rfft(ir[:,c],L),L)[:len(out)] for c in (0,1)],1); x=(out+.16*w)[:N]; x=np.tanh(x*.9); x/=np.abs(x).max()/.9; x[-int(.25*SR):]*=np.linspace(1,0,int(.25*SR))[:,None]
p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'box_originale.flac'); subprocess.run(['ffmpeg','-v','error','-y','-f','f64le','-ac','2','-ar',str(SR),'-i','-','-sample_fmt','s16',p],input=x.tobytes(),check=True)
r=lambda a,b:round(20*np.log10(np.sqrt((x[int(a*SR):int(b*SR)]**2).mean())+1e-9),1); print(p,'fête',r(0,3.8),'mois',r(4,8.7),'silence',r(9,10.8),'prix',r(10.9,12.7),'retour',r(13,17),'fin',r(17.3,20))
