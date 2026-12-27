"""DUREE=13.9 python3 musique/compose_aveux.py : musique originale des « Aveux » → musique/aveux_originale.flac
Film noir pour rire (0 → 3,95 s) : contrebasse qui marche et claquements de doigts. Silence gêné. Frime (5,5 → 7,65). Coupure, scan, coeur qui bat (7,75 → 9,8). Carte de fin claire, et un petit « plink » qui rouvre l'oeil."""
from instruments import *
B=.5
def doigts(t,f=.34): pose(clap(f),t,.35); pose(xylo(98,.05,.05*f/.34),t,.35)
# la contrebasse marche, un peu louche
M=[45,48,52,51, 50,48,47,44]
for i,m in enumerate(M):
    t=.02+i*B; pose(corde(m,.55,.95,.80),t,-.10); pose(basse(m-12,.36,.42),t,-.05); pose(corde(m+12,.18,.10,.8),t+.34,-.12)
    if i%2: doigts(t)
for t,a in((.02,(57,60,64,66)),(2.02,(56,59,62,65))): [pose(boite(x+12,1.5,.10),t+.012*i,.25) for i,x in enumerate(a)]
for i,m in enumerate((69,68,69,72,71)): pose(xylo(m,.35,.13),2.77+i*.125,.2)
pose(corde(45,.8,.7,.8),3.97); doigts(3.97,.2)
# « le reste ? » : on n'entend plus que la pendule
for i in range(3): pose(xylo(91 if i%2 else 88,.06,.09),4.25+i*.5,-.4)
# la frime
def frime(t0,n):
    BA=[33,None,33,36,None,38,39,40]
    for k in range(n*2):
        t=t0+k*B/2; m=BA[k%8]
        if m: pose(basse(m,.22,.9),t); pose(corde(m+12,.24,.7,.35),t,-.1)
        pose(shaker(.20 if k%2 else .12),t,.35); pose(shaker(.08),t+B/4,.4)
        if k%4==0: pose(pied(.8),t)
        if k%4==2: pose(clap(.5),t,.1)
        if k%4==3: [pose(corde(x,.14,.34,.12),t+.01*i,.3) for i,x in enumerate((57,61,64,67))]
    for i,m in enumerate((69,72,74,75,76)): pose(corde(m,.22,.30,.1),t0+1.02+i*.125,.18)
frime(5.62,4)
[pose(xylo(x,.8,.16),5.60+.03*i,.3) for i,x in enumerate((81,85,88,93))]
# coupure, puis le scan : une note tenue, des bips, un coeur
n=int(2.15*SR); u=np.arange(n)/SR; e=np.minimum(1,u/.25)*np.minimum(1,(2.15-u)/.12); d=sum(a*np.sin(2*np.pi*f*u+3*np.sin(2*np.pi*.7*u)*(f>200)) for f,a in((55,.5),(82.4,.28),(110,.2),(659.3,.03),(987.8,.02)))*e*.24; out[int(7.74*SR):int(7.74*SR)+n]+=np.stack([d,d],1)
for i in range(8): pose(xylo(88+i,.10,.12),7.78+i*.118,.1)
for t in(8.02,8.26,8.72,8.96,9.38,9.60): pose(pied(.95),t); pose(basse(28,.2,.55),t)
for i in range(10): pose(corde([63,64][i%2]+i//3,.12,.10+.015*i,.3),8.98+i*.083,-.25 if i%2 else .25)
# le matin : accord clair
for i,m in enumerate((55,62,67,71,74,78,83)): pose(corde(m,2.6,.40,.2),9.90+i*.032,-.3+.1*i); pose(xylo(m+12,1.,.13),9.90+i*.032,.3)
pose(basse(43,1.2,.75),9.90); pose(pied(.8),9.90)
for i,(b,m) in enumerate(((1,43),(2,50),(3,47),(4,50),(5,43))): pose(corde(m,.5,.42,.6),9.90+b*B,-.1); doigts(9.90+b*B,.22) if b%2 else None
for i,m in enumerate((74,78,81)): pose(xylo(m,.6,.13),11.90+i*.125,.2)
# l'oeil se rouvre
pose(xylo(90,.25,.40),13.22,.2); pose(corde(90,.3,.36,.1),13.22,.2)
fini('aveux_originale.flac',.14)
