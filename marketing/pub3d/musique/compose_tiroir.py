"""python3 musique/compose_tiroir.py : musique originale de « Le tiroir aux vieux contrats » → musique/tiroir_originale.flac
La nuit (0 → 9,6 s) : « Au clair de la lune » (domaine public) en boîte à musique, sur la pointe des pieds. Clic (9,7) : ta-dam. Panique (10,45 → 11,4). Puis la même mélodie, en fête (11,46 → fin)."""
from instruments import *
# la mélodie : (temps, note, durée) en noires
AIR=[(0,72),(1,72),(2,72),(3,74),(4,76),(6,74),(8,72),(9,76),(10,74),(11,74),(12,72)]; MIN=[(b,75 if m==76 else m) for b,m in AIR]
B=.292
for t0,air,bas in ((.36,AIR,[45,45,50,43,45,41,43,45]),(5.03,MIN,[36,36,41,43,44,41,43,36])):
    for b,m in air:
        t=t0+b*B
        if t<9.5: pose(boite(m+12,1.7,.36),t,.15); pose(boite(m+24,.9,.07),t+.012,.35)
    for k in range(16): # la pointe des pieds
        t=t0+k*B
        if t<9.5: pose(corde(bas[k//2]+(0 if k%2==0 else 12),.24,.42 if k%2==0 else .24,.75),t,-.25)
    for k in range(8):
        t=t0+(2*k+1)*B
        if t<9.5: [pose(corde(bas[k]+x,.2,.13,.6),t+.01*i,-.05+.2*i) for i,x in enumerate((15 if t0>5 else 16,19))]
# les pièces s'envolent : de plus en plus haut, tout doucement
for i in range(16): pose(xylo([84,87,91,96][i%4]+(i//4)*2,.2,.05+.003*i),6.94+i*.14,.45)
# clic… ta-dam !
for i,m in enumerate([36,43,48,51,54,60,63]): pose(corde(m,1.1,.55,.1),9.80+i*.004,-.3+.1*i)
pose(basse(29,.8,.9),9.8); pose(pied(1.),9.8); pose(clap(.4),9.8)
for i,m in enumerate([72,75,78,84]): pose(xylo(m,.5,.2),9.8+i*.006,.2)
# panique : trémolo qui grelotte
for i in range(16): pose(corde([63,66][i%2]+i//4,.16,.2+.008*i,.3),10.46+i*.058,-.2 if i%2 else .2); 
for i in range(8): pose(xylo([75,78][i%2]+i//2,.12,.12),10.46+i*.116,.4)
# la fête
def fete(t0,t1,vol=1.):
    F=60/132; AC=[[60,64,67],[60,64,67],[59,62,67],[60,64,67]]; BA=[36,36,43,36]; k=0
    while t0+k*F<t1-.05:
        t=t0+k*F; m=(k//2)%4; pose(basse(BA[m] if k%2==0 else BA[m]+7 if m!=2 else 38,.36,.6*vol),t)
        pose(pied(.7*vol),t) if k%2==0 else pose(clap(.34*vol),t,.12)
        if t+.5*F<t1: [pose(corde(x,.36,.26*vol,.25),t+.5*F+i*.012,-.3) for i,x in enumerate(AC[m])]
        for q in (0,.25,.5,.75):
            if t+q*F<t1: pose(shaker((.1 if q else .15)*vol),t+q*F,.4)
        k+=1
    for r in range(4):
        for b,m in AIR:
            t=t0+(b/2+r*8)*F
            if t<t1-.06: pose(corde(m,.7,.42*vol,.15),t,.1); pose(xylo(m+12,.4,.17*vol),t,.32); pose(corde(m+4 if m!=74 else m+5,.5,.16*vol,.2),t,-.15)
        for b,m in ((14,79),(14.5,81),(15,83),(15.5,84)):
            t=t0+(b/2+r*8)*F
            if t<t1-.06: pose(corde(m,.3,.26*vol,.2),t,.2)
fete(11.46,16.78)
for i,m in enumerate([60,64,67,72,76,79,84]): pose(corde(m,2.4,.4,.2),16.9+i*.028,-.3+.1*i); pose(xylo(m+12,.9,.12),16.9+i*.028,.3)
pose(basse(36,1.4,.8),16.9); pose(pied(.9),16.9)
fete(17.81,19.3,.55)
for i,m in enumerate([72,76,79,84]): pose(corde(m,1.6,.36,.2),19.63+i*.04); pose(boite(m+12,1.,.2),19.63+i*.04,.2)
pose(basse(36,.8,.7),19.63); pose(clap(.3),19.63)
x,p=fini('tiroir_originale.flac'); r=lambda a,b:round(20*np.log10(np.sqrt((x[int(a*SR):int(b*SR)]**2).mean())+1e-9),1); print(p,'nuit',r(.4,9.5),'clic',r(9.75,10.2),'panique',r(10.5,11.4),'fête',r(11.5,16.7),'fin',r(17,20))
