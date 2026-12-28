"""Rythme commun aux épisodes : poses tenues, accélérations, et bouche calée sur la voix."""
import math,subprocess
import numpy as np
SR=48000
def son(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).copy()
def L(t,a,b): return max(0.,min(1.,(t-a)/(b-a)))
def S(t,a,b): u=L(t,a,b); return u*u*(3-2*u)
def E(t,a,b): return 1-(1-L(t,a,b))**3
def cloche(t,a,b): return math.sin(math.pi*L(t,a,b))
def rebond(t,a,f=4.2,frein=7.): return 0. if t<a else math.exp(-(t-a)*frein)*math.cos((t-a)*math.tau*f)
def cles(t,*K,d=.12):
    """valeurs tenues, passage rapide de l'une à l'autre, comme un remplacement en stop motion"""
    v=K[0][1]
    for q,w in K[1:]: u=L(t,q,q+d); v=[a+(b-a)*u for a,b in zip(v,w)] if isinstance(w,(list,tuple)) else v+(w-v)*u
    return v
def bouche(y,t,repos,avant,i):
    """forme de la bouche à l'instant t, d'après le volume et la clarté de la voix"""
    j=int((t+.03)*SR); w=y[max(0,j-1900):j+1900]; r=float(np.sqrt(np.mean(w**2))) if len(w) else 0.; F=np.abs(np.fft.rfft(w*np.hanning(len(w)))); q=np.fft.rfftfreq(len(w),1/SR); c=float((F*q)[q<6000].sum()/(F[q<6000].sum()+1e-6)); b=repos if r<.028 else ('e' if c>1750 else 'a' if r>.15 else 'o' if r>.085 else 'u')
    return {'a':'o','e':'u','o':'a'}[b] if b==avant and b in('a','e','o') and i%2 else b
def rond(o,n=4):
    if isinstance(o,(float,np.floating)): return round(float(o),n)
    if isinstance(o,(list,tuple)): return [rond(x,n) for x in o]
    return {k:rond(v,n) for k,v in o.items()} if isinstance(o,dict) else o
