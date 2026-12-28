"""python3 sons/compose_bruits.py : bruitages faits maison (sifflet, flûte à coulisse, ressort, moteur du tapis, croquer) → sons/*.wav"""
import numpy as np,subprocess,os
SR=48000; rg=np.random.default_rng(11); D=os.path.dirname(os.path.abspath(__file__)); ph=lambda f:2*np.pi*np.cumsum(f)/SR
def ecrit(n,x):
    x=x/np.abs(x).max()*.9; subprocess.run(['ffmpeg','-v','error','-y','-f','f64le','-ac','1','-ar',str(SR),'-i','-','-c:a','pcm_s16le',f'{D}/{n}.wav'],input=x.astype(np.float64).tobytes(),check=True)
def env(t,a,r): return np.minimum(1,t/a)*np.minimum(1,np.maximum(0,(t[-1]-t))/r)
t=np.arange(int(.46*SR))/SR; bille=.5+.5*np.sin(2*np.pi*31*t); f=2280+150*bille; souffle=np.convolve(rg.normal(size=len(t)),[1,-1.6,.8],'same')
ecrit('sifflet',(np.sin(ph(f))+.45*np.sin(ph(f*1.19))+.15*np.sin(ph(f*2.02))+.1*souffle)*(.35+.65*bille)*env(t,.012,.06))
def coulisse(a,b,d,courbe=1.): t=np.arange(int(d*SR))/SR; u=(t/d)**courbe; f=a*(b/a)**u*(1+.012*np.sin(2*np.pi*6.5*t)); return (np.sin(ph(f))+.18*np.sin(ph(2*f))+.05*np.convolve(rg.normal(size=len(t)),np.ones(6)/6,'same'))*env(t,.02,.07)
ecrit('coulisse_haut',coulisse(420,1650,.42)); ecrit('coulisse_bas',coulisse(1500,260,.5,1.3))
t=np.arange(int(.55*SR))/SR; f=150+95*np.exp(-t*5)*np.sin(2*np.pi*15*t)+60*np.exp(-t*9); ecrit('ressort',(np.sin(ph(f))+.5*np.sin(ph(2.01*f))+.25*np.sin(ph(3.02*f)))*np.exp(-t*6)*np.minimum(1,t/.003))
t=np.arange(int(2.5*SR))/SR; f=58+230*(t/2.5)**2.2; b=np.convolve(rg.normal(size=len(t)),np.ones(24)/24,'same'); ecrit('moteur',(np.tanh(2*np.sin(ph(f)))*.5+.3*np.sin(ph(f*3.01))+1.3*b*(.5+.5*np.sin(ph(f/2))))*(.45+.55*t/2.5)*env(t,.1,.12))
x=np.zeros(int(.2*SR)); 
for k in range(26):
    i=int(rg.uniform(0,.13)*SR); n=int(rg.uniform(.004,.018)*SR); q=rg.normal(size=n)*np.exp(-np.arange(n)/n*4)*rg.uniform(.3,1); x[i:i+n]+=q
ecrit('croque',np.convolve(x,[.6,.5,-.3,-.2],'same'))
# réveillon : la langue de belle-mère (« pouêt ») et le feu d'artifice (départ, éclatement, crépitement)
from scipy.signal import butter,sosfilt
def bande(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
t=np.arange(int(.42*SR))/SR; f=(262+120*np.minimum(1,t/.05)-46*np.clip((t-.26)/.16,0,1))*(1+.012*np.sin(2*np.pi*27*t)); a=2*((np.cumsum(f)/SR)%1)-1; a=np.tanh(2.4*a+.7*np.sin(ph(f/2))); ecrit('pouet',(bande(a,500,1500)+1.0*bande(a,2100,3300)+.35*a+.10*rg.normal(size=len(t)))*env(t,.010,.07)*(.8+.2*np.sin(2*np.pi*27*t)))
t=np.arange(int(2.6*SR))/SR; x=np.zeros(len(t)); s=t<.45; x[s]+=.55*np.sin(ph(900+1500*(t[s]/.45)))*np.sin(np.pi*t[s]/.45); b=rg.normal(size=len(t))
for q,g in((.46,1.),(1.05,.6),(1.42,.42)): u=np.clip(t-q,0,None); x+=g*(t>=q)*(.55*sosfilt(butter(2,170,'low',fs=SR,output='sos'),b)*np.exp(-u*7)*5+4.2*bande(b,350,2600)*np.exp(-u*11)+.30*np.sin(2*np.pi*(46+70*np.exp(-u*26))*u)*np.exp(-u*8))
for _ in range(150): q=.75+rg.uniform(0,1)**1.4*1.7; i=int(q*SR); n=int(rg.uniform(.003,.012)*SR); j=min(len(x),i+n); x[i:j]+=rg.normal(size=j-i)*np.exp(-np.arange(j-i)/n*5)*rg.uniform(.5,1.7)*(1-(q-.75)/1.9)
ecrit('feu_artifice',x*np.minimum(1,(t[-1]-t)/.3))
