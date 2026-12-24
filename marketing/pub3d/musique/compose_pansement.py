"""python3 musique/compose_pansement.py : musique originale de « Même pas mal ! » → musique/pansement_originale.flac
« Sur le pont d'Avignon » (air traditionnel, domaine public) : tout doux (0,3 → 3,6 s), puis inquiet, puis le compte à rebours (7,5 → 10,2), le silence après l'arrachage, et la fête (11,46 → fin)."""
import os; os.environ['DUREE']='23.2'
from instruments import *
# l'air : (temps en noires, note)
PH=[(0,72),(.5,72),(1,72),(2,74),(2.5,74),(3,74),(4,76),(4.5,77),(5,79),(5.5,72),(6,71),(6.5,72),(7,74),(7.5,67)]
FI=[(8+b,m) for b,m in PH[:10]]+[(14,74),(14.5,71),(15,72)]
AIR=PH+FI
B=.41
for b,m in PH:
    t=.3+b*B; pose(corde(m,.6,.4,.3),t,.1); pose(boite(m+12,1.2,.17),t,.3)
for k in range(8):
    t=.3+k*B; pose(corde([48,55][k%2],.32,.44,.7),t,-.2); [pose(corde(x,.24,.13,.5),t+B/2,-.05) for x in (64,67)]
# inquiet : en mineur, sur la pointe des pieds
for i,(m,b) in enumerate([(75,48),(74,47),(72,45),(71,44),(68,43),(67,43),(66,42),(67,43)]):
    t=3.72+i*.355; pose(corde(m,.4,.3,.55),t,.12); pose(corde(b,.3,.5,.75),t,-.2); pose(xylo(m+12,.2,.05),t+.177,.35)
pose(corde(63,.7,.3,.4),6.68); pose(corde(66,.7,.3,.4),6.68,.2); pose(corde(69,.7,.3,.4),6.68,-.2)
# compte à rebours : tic-tac, roulement qui monte
for i,t in enumerate((7.6,8.45,9.45)):
    for m in (36+i,48+i,60+i,63+i): pose(corde(m,.6,.5,.2),t)
    pose(basse(24+i,.6,.95),t); pose(pied(1.),t)
for i in range(52):
    t=7.6+i*.05; k=i/52; pose(corde([60,63,66,69][i%4]+int(k*6),.1,.07+.2*k,.3),t,-.3 if i%2 else .3); pose(shaker(.05+.3*k),t,.2)
# « Oh ? »
pose(corde(72,.5,.36,.3),10.95); pose(corde(79,.5,.36,.3),11.13,.2)
def fete(t0,t1,vol=1.,debut=0):
    F=60/132; AC=[[60,64,67],[59,62,67],[60,64,67],[59,62,67]]; BA=[36,43,36,43]; k=0
    while t0+k*F<t1-.05:
        t=t0+k*F; m=(k//2)%4; pose(basse(BA[m] if k%2==0 else BA[m]-5 if m%2 else 43,.36,.62*vol),t); pose(pied(.72*vol),t) if k%2==0 else pose(clap(.36*vol),t,.12)
        if t+.5*F<t1: [pose(corde(x,.36,.25*vol,.25),t+.5*F+i*.012,-.3) for i,x in enumerate(AC[m])]
        for q in (0,.25,.5,.75):
            if t+q*F<t1: pose(shaker((.1 if q else .16)*vol),t+q*F,.4)
        k+=1
    for b,m in AIR:
        t=t0+(b-debut)*F
        if t0-.01<=t<t1-.06: pose(corde(m,.6,.44*vol,.15),t,.1); pose(xylo(m+12,.4,.18*vol),t,.32); pose(corde(m-8 if m in(72,79) else m-7 if m in(74,71,67) else m-9,.5,.15*vol,.2),t,-.15)
fete(11.46,18.5)
for i,m in enumerate([60,64,67,72,76,79,84]): pose(corde(m,2.,.4,.2),18.65+i*.028,-.3+.1*i); pose(xylo(m+12,.9,.12),18.65+i*.028,.3)
pose(basse(36,1.2,.8),18.65); pose(pied(.9),18.65)
fete(19.55,20.25,.35,8); fete(20.3,22.45,.5,8)
for i,m in enumerate([72,76,79,84]): pose(corde(m,.8,.34,.2),22.5+i*.03); pose(boite(m+12,.7,.18),22.5+i*.03,.2)
pose(basse(36,.6,.7),22.5)
x,p=fini('pansement_originale.flac'); r=lambda a,b:round(20*np.log10(np.sqrt((x[int(a*SR):int(b*SR)]**2).mean())+1e-9),1); print(p,'doux',r(.3,3.5),'inquiet',r(3.7,6.6),'rebours',r(7.6,10.2),'oh',r(10.9,11.4),'fête',r(11.5,18.4),'fin',r(20.3,22.8))
