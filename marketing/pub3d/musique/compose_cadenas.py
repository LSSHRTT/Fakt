"""python3 musique/compose_cadenas.py : musique originale de « Le cadenas déjà ouvert » → musique/cadenas_originale.flac
Le matin (0,3 → 3,3 s) : « Frère Jacques » (air traditionnel, domaine public) sur la pointe des pieds. Le boulet (3,3), l'effort (5,2 → 7,3), l'oiseau (7,4 → 8,4), clac ! (8,5), puis le même air, en fête (9,55 → fin)."""
import os; os.environ['DUREE']='23.2'
from instruments import *
# l'air entier : (temps en noires, note)
AIR=[(0,72),(1,74),(2,76),(3,72),(4,72),(5,74),(6,76),(7,72),(8,76),(9,77),(10,79),(12,76),(13,77),(14,79)]
for d in (16,20): AIR+=[(d,79),(d+.5,81),(d+1,79),(d+1.5,77),(d+2,76),(d+3,72)]
AIR+=[(24,72),(25,67),(26,72),(28,72),(29,67),(30,72)]
# le matin
B=.372
for b,m in AIR[:8]:
    t=.3+b*B; pose(corde(m,.5,.4,.25),t,.1); pose(boite(m+12,1.2,.16),t,.3); pose(corde(48 if b%2==0 else 55,.3,.42,.7),t,-.2)
    if b%2: [pose(corde(x,.25,.16,.5),t,-.05) for x in (64,67)]
# le boulet : ça descend, en mineur
for i,(m,b) in enumerate([(75,51),(74,50),(72,48),(67,43)]): t=3.42+i*.44; pose(corde(m,.6,.36,.5),t,.1); pose(corde(m-12,.6,.24,.6),t); pose(basse(b-12,.42,.75),t); pose(pied(.7),t)
# l'effort : ho… hisse ! ho… hisse !
for i in range(5):
    t=5.22+i*.43; pose(basse(31+i,.4,.95),t); pose(pied(.95),t); pose(basse(38+i,.2,.6),t+.215)
    for k in range(4): pose(corde([55,58,61,58][k]+i,.14,.2+.03*i,.35),t+k*.1075,-.25+.16*k)
# l'oiseau
for i,m in enumerate([84,88,91,96,91,96]): pose(xylo(m,.25,.13),7.4+i*.075,.35)
for i,m in enumerate([91,96]): pose(boite(m,.6,.12),7.96+i*.2,.3)
# clac !
for i,m in enumerate([72,79,84,88,91,96]): pose(boite(m,1.6,.3),8.52+i*.022,-.3+.12*i)
pose(corde(67,.5,.3,.3),8.93); pose(corde(72,.5,.3,.3),9.18)
# la fête
def fete(t0,t1,vol=1.,debut=0):
    F=60/132; AC=[[60,64,67],[60,64,67],[60,65,69],[60,64,67]]; k=0
    while t0+k*F<t1-.05:
        t=t0+k*F; pose(basse(36 if k%2==0 else 43,.36,.62*vol),t); pose(pied(.72*vol),t) if k%2==0 else pose(clap(.36*vol),t,.12)
        if t+.5*F<t1: [pose(corde(x,.36,.25*vol,.25),t+.5*F+i*.012,-.3) for i,x in enumerate(AC[0])]
        for q in (0,.25,.5,.75):
            if t+q*F<t1: pose(shaker((.1 if q else .16)*vol),t+q*F,.4)
        k+=1
    for b,m in AIR:
        t=t0+(b/2-debut)*F
        if t0-.01<=t<t1-.06: pose(corde(m,.7,.44*vol,.15),t,.1); pose(xylo(m+12,.4,.18*vol),t,.32); pose(corde(m-8 if m in(72,79) else m-9,.5,.16*vol,.2),t,-.15)
fete(9.6,17.1)
for i,m in enumerate([60,64,67,72,76,79,84]): pose(corde(m,2.2,.4,.2),18.0+i*.028,-.3+.1*i); pose(xylo(m+12,.9,.12),18.0+i*.028,.3)
pose(basse(36,1.2,.8),18.0); pose(pied(.9),18.0)
fete(18.91,19.75,.35,8)
fete(19.8,22.5,.5,8)
for i,m in enumerate([72,76,79,84]): pose(corde(m,.7,.34,.2),22.52+i*.03); pose(boite(m+12,.7,.18),22.52+i*.03,.2)
pose(basse(36,.6,.7),22.52)
x,p=fini('cadenas_originale.flac'); r=lambda a,b:round(20*np.log10(np.sqrt((x[int(a*SR):int(b*SR)]**2).mean())+1e-9),1); print(p,'matin',r(.3,3.3),'boulet',r(3.4,5.1),'effort',r(5.2,7.3),'oiseau',r(7.4,8.4),'clac',r(8.5,9.5),'fête',r(9.6,17),'fin',r(19.8,22.8))
