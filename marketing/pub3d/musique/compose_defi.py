"""python3 musique/compose_defi.py : musique originale du « Défi des 10 minutes » → musique/defi_originale.flac
Générique de jeu télé en swing (composé pour la vidéo), berceuse de la Flemme, roulement du compte à rebours, course contre la montre, fanfare."""
import os; os.environ['DUREE']='25.6'
from instruments import *
F=.4; SW=.27 # la croche qui balance tombe à .27 après le temps
def cuivre(m,d,force=1.,ouvert=1.,mm=None,vib=.012): # trompette ou trombone
    n=int(d*SR); t=np.arange(n)/SR; f=hz(m)*(1-.035*np.exp(-t*45))*(1+vib*np.sin(2*np.pi*5.4*t)*np.clip((t-.12)/.2,0,1))
    if mm is not None: f=f*(hz(mm)/hz(m))**np.clip((t/d-.2)/.8,0,1)
    p=2*np.pi*np.cumsum(f)/SR; e=np.minimum(1,t/.025)*(.72+.28*np.exp(-t*9)); br=.5+1.1*(1-ouvert)+.9*(1-e); y=sum(np.sin(k*p+k*.3)/k**br for k in range(1,14)); return force*y/np.abs(y).max()*e*np.minimum(1,(d-t)/.045)
def section(notes,t,d,v=.2,ouvert=1.): # pupitre : plusieurs cuivres un peu désaccordés
    for i,m in enumerate(notes): pose(cuivre(m+.05*(i%2),d,v,ouvert),t+.004*i,-.45+.9*i/max(1,len(notes)-1))
def cymbale(d=.09,force=1.,grave=0): t=np.arange(int(d*SR))/SR; b=np.diff(np.diff(rg.normal(size=len(t)+2))); return force*b/np.abs(b).max()*np.exp(-t*(5.2/d))*np.minimum(1,t/.001)
def caisse(force=1.): t=np.arange(int(.2*SR))/SR; b=np.diff(rg.normal(size=len(t)+1)); return force*(.6*b/np.abs(b).max()*np.exp(-t*24)+.5*np.sin(2*np.pi*190*t)*np.exp(-t*34))
def bloc(m=84,force=1.): t=np.arange(int(.09*SR))/SR; return force*np.sin(2*np.pi*hz(m)*t)*np.exp(-t*60)
def cloche(m,d=1.6,force=1.): t=np.arange(int(d*SR))/SR; f=hz(m); return force*sum(a*np.sin(2*np.pi*f*k*t)*np.exp(-t*c) for a,k,c in ((1,1,2.6),(.6,2.76,4.5),(.35,5.4,8),(.2,8.9,14)))
def timbale(m=41,force=1.): t=np.arange(int(.8*SR))/SR; f=hz(m); return force*(np.sin(2*np.pi*f*t*(1+.03*np.exp(-t*30)))*np.exp(-t*5)+.35*np.sin(2*np.pi*f*1.5*t)*np.exp(-t*8))
def rythme(t0,n,v=1.,b0=0): # batterie swing
    for b in range(n):
        t=t0+b*F; pose(cymbale(.16,.16*v),t,.35); pose(pied(.6*v),t) if (b+b0)%2==0 else pose(caisse(.3*v),t,.1); pose(cymbale(.07,.1*v),t+SW,.35)
def marche(t0,notes,v=.62): [pose(basse(m,.36,v),t0+i*F) for i,m in enumerate(notes)]
# la ritournelle du jeu : (temps, notes du pupitre, durée en temps)
RIF=[(0,(67,72,76),.6),(.675,(67,72,76),.3),(1.675,(69,74,77),.5),(2.675,(71,74,79),.9)]
RIF2=[(0,(72,76,79),.6),(.675,(71,74,79),.3),(1.675,(69,72,77),.5),(2.3,(67,72,76),.3),(2.675,(72,76,84),1.1)]
def ritournelle(t0,r=RIF,tr=0,v=.2): [section([m+tr for m in n],t0+b*F,d*F,v) for b,n,d in r]
# 1. générique
for i,m in enumerate((60,64,67,72,76,79)): pose(xylo(m+12,.4,.12),.04+i*.03,-.4+.15*i)
rythme(.3,7,1.); marche(.3,(36,40,43,45,41,43,47)); ritournelle(.3); ritournelle(1.9,RIF2)
# 2. le fauteuil arrive en glissant
for i in range(11): m=60+i; pose(corde(m,.16,.2+.015*i,.3),3.34+i*.09,-.6+.12*i); pose(caisse(.08+.02*i),3.34+i*.09)
pose(timbale(36,.8),4.36); pose(cymbale(.7,.3),4.36,.2); section((60,64,67,72),4.36,.32,.22)
for i,(m,b) in enumerate(((58,.46),(57,.4),(56,.4),(55,.9))): pose(cuivre(m-5,b,.3,.35,m-6 if i==3 else None,.03),4.92+.27*i,-.2); pose(basse(31+(i%2)*5,.3,.4),4.92+.27*i)
# 3. berceuse : la Flemme bâille
for b,m in ((0,76),(.5,76),(1,79),(2.1,76),(2.6,76),(3.1,79)): pose(boite(m+5,1.5,.24),6.06+b*.44,.15)
for b,m in ((0,53),(1,57),(2.1,53),(3.1,57)): pose(corde(m,.9,.24,.8),6.06+b*.44,-.25)
pose(cuivre(57,.8,.16,.2,50,.03),7.15,-.1)
# 4. compte à rebours : roulement et timbales
for i in range(44): k=i/44; pose(caisse(.05+.2*k),8.12+i*.041,-.15 if i%2 else .15)
for t,m in ((8.25,41),(8.85,43),(9.45,45)): pose(timbale(m,.95),t); pose(cymbale(.5,.22),t,.2); section((m+12,m+19,m+24,m+31),t,.3,.2)
for i in range(9): pose(corde(65+i,.12,.2,.3),9.5+i*.05,.3)
pose(timbale(36,1.),9.98); pose(cymbale(1.2,.36),9.98,-.1); pose(pied(1.),9.98); section((60,67,72,76,79),9.98,.42,.22)
# 5. course contre la montre : l'horloge, la basse qui trotte, un ton de plus à chaque facture
BO=[0,7,12,7,10,7,12,7]; t=10.5; i=0
while t<15.3:
    tr=0 if t<11.72 else 2 if t<13.04 else 4 if t<14.68 else 5; pose(bloc(86 if i%2==0 else 79,.2),t,.3 if i%2 else -.3); pose(basse(36+tr+BO[i%8],.17,.5),t); pose(corde(60+tr+(0,3,7,10)[i%4],.16,.16,.35),t,.25)
    if i%2==0: pose(cymbale(.06,.1),t,.35)
    if i%4==0: pose(pied(.6),t)
    if i%4==2: pose(caisse(.2),t,.1)
    t+=.2; i+=1
for t,tr in ((11.68,0),(13.0,2),(14.64,4)): pose(cloche(84+tr,1.3,.2),t,.1); pose(cloche(91+tr,1.1,.13),t+.07,.25); section((67+tr,72+tr,76+tr),t+.02,.22,.17)
# 6. « quoi ? » : tout s'arrête, puis l'émerveillement
section((54,60,63,69),15.5,.3,.24); pose(timbale(42,.9),15.5); pose(cymbale(.5,.25),15.5)
for i in range(18): pose(corde(69+(i%2),.09,.12+.004*i,.4),16.0+i*.05,.2)
for i,m in enumerate((60,64,67,71,74,76,79,83,86,88,91)): pose(xylo(m,.7,.13),17.02+i*.075,-.5+.1*i); pose(corde(m,1.,.18,.3),17.02+i*.075,-.5+.1*i)
for i in range(22): k=i/22; pose(caisse(.03+.16*k),17.86+i*.04,.1)
# 7. la fanfare du vainqueur
pose(timbale(36,1.),18.72); pose(cymbale(1.3,.36),18.72); rythme(18.72,4,1.05); marche(18.72,(36,43,45,47)); section((60,67,72,76,79,84),18.72,.5,.2); ritournelle(18.72,RIF2[1:],0,.22); [pose(xylo(m+12,.4,.12),18.8+i*.05,.3) for i,m in enumerate((72,76,79,84,88))]
# 8. sous la voix, plus léger
rythme(20.32,6,.55); marche(20.32,(41,45,43,47,36,40),.5); ritournelle(20.32,[(b,n[:2],d) for b,n,d in RIF],5,.1); [pose(xylo(m,.35,.1),21.94+i*.2,.3) for i,m in enumerate((84,83,81,79))]
# 9. final
rythme(22.72,5,.9); marche(22.72,(41,43,45,47,48)); ritournelle(22.72,RIF2,0,.2); section((60,64,67,72,76),24.62,.75,.22); pose(basse(36,.7,.85),24.62); pose(pied(1.),24.62); pose(timbale(36,.8),24.62); pose(cymbale(1.,.3),24.62)
x,p=fini('defi_originale.flac',.15); r=lambda a,b:round(20*np.log10(np.sqrt((x[int(a*SR):int(b*SR)]**2).mean())+1e-9),1); print(p,'générique',r(.3,3.2),'berceuse',r(6.1,8),'compte',r(8.2,9.9),'course',r(10.5,15.2),'fanfare',r(18.8,20.2),'sous voix',r(20.4,22.6),'final',r(22.8,25))
