"""python3 musique/compose_resolution.py : musique originale de « La bonne résolution » → musique/resolution_originale.flac
Air : « Galop infernal » (le French Cancan) d'Offenbach, 1858, domaine public. Échauffement, haltère, course qui accélère, salade, puis la fête."""
import os; os.environ['DUREE']='24.9'
from instruments import *
# l'air, en temps : 8 mesures à 2 temps
AIR=[(0,72,2)]+[(2+i*.5,m,.5) for i,m in enumerate((74,77,76,74))]+[(4,79,1),(5,79,1)]+[(6+i*.5,m,.5) for i,m in enumerate((79,81,76,77))]+[(8,74,1),(9,74,1)]+[(10+i*.5,m,.5) for i,m in enumerate((74,77,76,74))]+[(12+i*.5,m,.5) for i,m in enumerate((72,84,83,81))]+[(14+i*.5,m,.5) for i,m in enumerate((79,77,76,74))]
AC=[(36,(60,64,67)),(43,(59,62,67)),(43,(59,62,65)),(36,(60,64,67)),(43,(59,62,67)),(43,(59,62,65)),(41,(60,65,69)),(43,(59,62,65))]
def cuivre(m,d,force=1.,mm=None): # trombone bouché : « ouin »
    t=np.arange(int(d*SR))/SR; f=hz(m)*(1+.018*np.sin(2*np.pi*5.6*t)*np.minimum(1,t/.15)); 
    if mm is not None: f=f*(hz(mm)/hz(m))**np.clip((t/d-.25)/.75,0,1)
    p=2*np.pi*np.cumsum(f)/SR; o=.25+.75*np.sin(np.pi*np.minimum(1,t/d*1.05))**.8; y=sum(np.sin(k*p)/k**(.55+1.5*(1-o)) for k in range(1,12)); return force*y/np.abs(y).max()*np.minimum(1,t/.02)*np.minimum(1,(d-t)/.05)
def galop(temps,vol=1.,b0=0,b1=16,leger=False): # temps(b) : instant du temps b
    for b,m,l in AIR:
        if b0<=b<b1:
            t,d=temps(b),temps(b+l)-temps(b); pose(corde(m,max(.16,min(.7,d*1.5)),.42*vol,.12),t,.1); pose(xylo(m+12,.35,.16*vol),t,.3)
            if not leger: pose(corde(m-12,max(.14,d),.2*vol,.25),t,-.15)
    for b in range(int(b0),int(b1)):
        t,h=temps(b),temps(b+.5); q,ac=AC[(b//2)%8]; pose(basse(q if b%2==0 else q+7 if q<43 else q-5,.32,.6*vol),t); pose(pied(.7*vol),t)
        [pose(corde(x,.26,.2*vol,.25),h+i*.008,-.3) for i,x in enumerate(ac)]; 
        if not leger: pose(clap(.32*vol),h,.12)
        [pose(shaker((.09 if k%2 else .14)*vol),temps(b+k*.25),.4) for k in range(4)]
def ouin(t,notes,d=.26,v=.34): 
    for i,m in enumerate(notes): der=i==len(notes)-1; pose(cuivre(m,d*(2.1 if der else .92),v,m-2 if der else None),t+i*d,-.1)
# 1. échauffement (les sauts retombent sur les temps)
galop(lambda b:.3+.4*b,.85,0,8)
# 2. l'haltère : roulement qui monte, puis tout lâche
for i in range(38):
    t=4.45+i*.04; k=i/38; pose(corde([48,51,54,57][i%4]+int(k*9),.12,.1+.22*k,.4),t,-.3 if i%2 else .3); pose(shaker(.04+.2*k),t,.2)
for i in range(4): pose(basse(31+i,.4,.5+.1*i),4.45+i*.38)
ouin(6.2,(63,62,61),.17)
# 3. la course : de plus en plus vite
a,bb=.36,.012; galop(lambda b:7.02+a*b-bb*b*b,.95,2-2,9.2)
ouin(9.78,(60,59),.2,.3)
# 4. la salade : sur la pointe des pieds, puis ça tourne
for i,(m,b) in enumerate([(76,48),(79,55),(77,50),(74,43),(76,48)]):
    t=10.56+i*.24; pose(corde(m,.3,.3,.4),t,.12); pose(corde(b,.25,.42,.7),t+.12,-.2); pose(xylo(m+12,.2,.06),t,.35)
for i in range(9): t=11.82+i*.06; pose(corde(70-i+(i%2)*3,.3,.24,.3),t,.2); pose(boite(82-i+(i%2)*3,.4,.08),t,-.2)
for i in range(11): pose(xylo([84,79,88,76,91,81,86,74,83,79,72][i],.3,.13*(1-.05*i)),12.95+i*.095+.02*(i%3),-.5+.1*i)
ouin(13.36,(63,62,61,60),.17,.3)
# 5. il en reste une
for i,m in enumerate((72,79,84)): pose(boite(m,1.2,.3),14.38+i*.05,.2)
for i,m in enumerate((60,64,67,72,76,79,84,88)): pose(corde(m,.9,.28,.2),14.98+i*.105,-.3+.08*i); pose(xylo(m+12,.4,.07),14.98+i*.105,.3)
for i,m in enumerate((79,77,76,74,72,71,72)): pose(boite(m+12,.8,.13),16.0+i*.17,.2); pose(corde(m,.5,.2,.3),16.0+i*.17)
galop(lambda b:17.38+.4*b,.62,0,5,True)
for i,m in enumerate((60,64,67,72,76,79,84)): pose(corde(m,1.6,.4,.2),19.6+i*.026,-.3+.1*i); pose(xylo(m+12,.9,.13),19.6+i*.026,.3)
pose(basse(36,1.,.8),19.6); pose(pied(.9),19.6)
for i,m in enumerate((74,77,76,74)): pose(boite(m+12,.8,.16),20.2+i*.2,.2); pose(corde(m,.4,.22,.3),20.2+i*.2)
# 6. la fête
galop(lambda b:21.0+.4*(b-8),1.,8,16)
for i,m in enumerate((60,64,67,72,76,79,84,88)): pose(corde(m,1.2,.4,.15),24.2+i*.012,-.3+.08*i); pose(xylo(m+12,.6,.1),24.2+i*.012,.3)
pose(basse(36,.7,.8),24.2); pose(pied(.9),24.2); pose(clap(.4),24.2)
x,p=fini('resolution_originale.flac',.13); r=lambda a,b:round(20*np.log10(np.sqrt((x[int(a*SR):int(b*SR)]**2).mean())+1e-9),1); print(p,'échauf.',r(.3,3.4),'haltère',r(4.5,5.9),'course',r(7.1,9.2),'salade',r(10.5,11.8),'reste',r(14.4,17),'scan',r(17.4,19.3),'fête',r(21,24.3))
