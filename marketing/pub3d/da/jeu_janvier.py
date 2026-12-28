"""python jeu_janvier.py <voix_montee.wav> <jeu.json> : épisode « La hausse de janvier », le jeu d'acteur (12 images/s).
0 aveu · 1,76 la cuisine à minuit · 6,62 retour en salle · 7,76 le scan · 8,42 décembre la dénonce · 9,85 carte de fin"""
import sys,json,math
import numpy as np
from rythme import *
y=son(sys.argv[1]); IPS=12; FIN=9.85; J=[]; prec='dents'; hz=lambda i,a:float(a*math.sin(i*2.6))
def salle(i,t):
    p=dict(lieu='salle'); global prec
    repos='u' if t<.42 or 7.38<t<7.95 else 'dents' if t<1.0 else 'e' if t<1.8 else 'rire' if t<7.4 else 'cri' if t<8.35 else 'dents'
    b='u' if t<.36 or 7.38<=t<7.80 else bouche(y,t,repos,prec,i); prec=b
    if 8.0<=t<8.30: b='cri'
    p['bouche']=b
    p['yeux']=cles(t,(0,(.10,.12)),(.16,(.62,.02)),(.33,(-.60,.05)),(.50,(0,.15)),(1.30,(.45,.20)),(1.55,(0,.15)),(6.62,(0,.15)),(6.98,(-.72,.0)),(7.16,(.72,.0)),(7.34,(0,.15)),(7.78,(0,.62)),(8.00,(0,.12)),(8.44,(.72,-.02)),(8.90,(-.05,.14)),(9.12,(.72,-.04)),(9.42,(-.05,.20)))
    cl=any(a<=t<a+.10 for a in(.42,.98,6.62,8.34)); p['paup']=.92 if cl else cles(t,(0,.04),(1.02,.10),(6.62,.36),(7.38,.10),(7.76,0.))
    p['sourcils']=cles(t,(0,(10,-10,.010)),(.33,(24,-22,.0)),(1.02,(26,-24,.024)),(1.45,(16,-14,.006)),(6.62,(-8,8,.004)),(6.98,(-12,2,.010)),(7.16,(-2,12,.010)),(7.38,(8,-8,.022)),(7.78,(24,-22,.012)),(8.02,(24,-24,.034)),(8.46,(22,-20,.010)),(9.30,(28,-26,.020)))
    p['pupille']=cles(t,(0,.42),(6.62,.44),(7.78,.32),(8.02,.26)); p['grand']=cles(t,(0,1.04),(.5,1.),(7.78,1.06),(8.02,1.13),(8.5,1.07))
    if t<1.0: m=['levees','mi',E(t,.36,.62)]; p['mains']=[m,m]
    elif t<1.8: m=['mi','epaules',E(t,1.0,1.2)]; p['mains']=[m,m]
    elif t<7.38: m=['mi','epaules',E(t,6.60,6.78)] if t<6.98 else ['epaules','table',E(t,6.98,7.14)]; p['mains']=[m,m]
    elif t<7.92: m=['table','levees',E(t,7.38,7.52)]; p['mains']=[m,m]
    elif t<8.44: m=['levees','joues',E(t,7.94,8.12)]; p['mains']=[m,m]
    elif t<9.30: p['mains']=[['joues','joues',1.],['joues','table',E(t,8.46,8.66)]]
    else: p['mains']=[['joues','table',E(t,9.30,9.46)],['table','table',1.]]
    peur=t<.34 or t>7.9; av=cles(t,(0,.02),(1.02,.16),(6.62,.10),(6.98,.22),(7.38,-.06),(7.78,.0),(8.02,-.10),(8.46,.06),(9.30,.12)); to=cles(t,(0,-2.),(.33,4.),(.50,0.),(1.30,-4.),(6.62,-6.),(6.98,5.),(7.16,-5.),(7.34,0.),(8.02,0.),(8.46,-7.),(8.90,-1.),(9.12,-7.),(9.42,-2.))
    p['corps']=[cles(t,(0,.05),(.33,-.03),(1.02,.02),(6.62,.07),(7.38,.0),(8.44,-.09),(9.30,-.04))+hz(i,.012 if peur else 0),to+hz(i,1.4 if peur else 0),av]
    # « j'ai augmenté » : elle grandit pour de vrai, comme un ressort
    ecr=.07*cloche(t,.98,1.13)-(0 if t<1.10 else E(t,1.10,1.25)*.185+.10*rebond(t,1.25)) if t<1.8 else 0.
    p['ecrase']=ecr+(-.05*cloche(t,7.38,7.55)+.05*cloche(t,7.55,7.68) if t<7.76 else -.07*cloche(t,8.0,8.18)+.06*cloche(t,8.18,8.32)+.07*cloche(t,8.46,8.62) if t<9.2 else 0.)
    p['haut']=.03*cloche(t,.02,.2)+.10*cloche(t,7.40,7.58)+.13*cloche(t,8.0,8.2)-(.22*E(t,9.34,9.44)+.20*E(t,9.50,9.60)+.22*E(t,9.66,9.76))+(abs(hz(i,.006)) if peur else 0)
    p['dx']=-.42*E(t,8.46,8.64)-.06*E(t,9.34,9.60); p['chap']=cles(t,(0,4.),(.33,-5.),(.50,0.),(1.25,-6.),(1.42,3.),(1.6,0.),(6.62,0.),(7.45,-8.),(7.62,3.),(8.02,-12.),(8.20,6.),(8.36,0.),(8.52,10.),(8.75,-4.),(9.4,8.)); p['flotte']=.06*math.sin(t*9)*(1 if t<2 or t>7.3 else .5)-(.10*cloche(t,8.44,8.8))
    # le sifflet : soufflé, rentré, mâchonné au coin des lèvres, resoufflé… puis lâché de surprise
    if t<.30: p['sif']=1.-.035*(i%2)
    elif t<1.8: p['sif']=1-E(t,.27,.42); p['coin']=E(t,.33,.48)
    elif t<7.40: p['sif']=0.; p['coin']=1.
    elif t<7.95: p['sif']=(E(t,7.40,7.52)-.035*(i%2)*(t>7.52))*(1-.75*L(t,7.78,7.95)); p['coin']=1-E(t,7.36,7.44)
    else: p['sif']=.10; p['tombe']=t-7.93
    p['lampe']=10*math.cos(math.tau*t/1.5)*math.exp(-t/1.2) if t<1.8 else 5*math.sin(math.tau*(t-7.76)/1.25)*math.exp(-(t-7.76)/1.5) if t>=7.76 else 0.
    p['goutte']=L(t,.5,1.9) if t<1.8 else L(t,8.7,9.8)**1.2 if t>8.6 else None
    if p['goutte'] is None: p.pop('goutte')
    p['zoom']=.27-.22*S(t,.34,.92) if t<1.8 else .13+.03*S(t,6.6,7.4) if t<7.76 else .16-.17*E(t,8.40,8.66)
    if t>=7.76:
        p['noirceur']=.74*E(t,7.74,7.88)-.30*S(t,8.40,8.75)
        if t<8.52: p['scan']=S(t,7.80,8.50); p['halo_scan']=.30+.30*S(t,7.8,8.1)+.20*S(t,8.3,8.5); p['force_scan']=.42
        elif t>=8.95: p['scan']=S(t,8.95,9.62); p['halo_scan']=.80; p['force_scan']=.42
        else: p['scan']=1.05; p['force_scan']=0.; p['halo_scan']=.80
    if t>=8.40: # décembre déboule, atterrit, pointe du doigt, puis rit
        u=L(t,8.40,8.60); p['decembre']=dict(x=2.25+(.75-2.25)*E(t,8.38,8.60),z=.85*(1-u)**1.0*(1 if u<1 else 0)+.0,rz=-13,roulis=14*(1-E(t,8.40,8.62))-5*rebond(t,8.60,3.2,6.)+(4*cloche(t,8.90,9.04)+4*cloche(t,9.22,9.36)),ecrase=.20*cloche(t,8.58,8.74)-.08*cloche(t,8.74,8.90)+(.05*cloche(t,9.44,9.56)+.05*cloche(t,9.62,9.74)),doigt=int(8.90<=t<9.06 or 9.22<=t<9.40),rire=int(t>=9.40))
    return p
X0=-1.27; PAS_=.277
def cuisine(i,t):
    p=dict(lieu='cuisine',t=t-1.76,heure=int(t>=2.06),pluie=max(0.,t-1.50)); global prec
    # quatre plans : elle arrive · « toi, tu faisais la fête » · les 2 euros · « en douce ! »
    A,B,C=t<3.52,3.52<=t<4.70,4.70<=t<5.84
    if A: u=S(t,1.76,3.9); p['cam']=[(-.02+.14*u,-6.80+1.0*u,2.02-.10*u),(-.02+.10*u,0,1.30-.03*u),(-.40,-.2,1.1)]
    elif B: u=S(t,3.4,4.9); p['cam']=[(-1.22+.10*u,-5.30+.30*u,1.60),(-.72+.04*u,0,1.40),(-.44,-.1,1.4)]
    elif C: u=S(t,4.6,5.9); p['cam']=[(.28-.06*u,-4.62+.40*u,1.52),(.05,0,1.40),(.05,-.35,1.45)]
    else: u=S(t,5.8,6.7); p['cam']=[(-1.60+.06*u,-4.75+.22*u,1.36),(-.88,0,1.43),(-.44,-.1,1.35)]
    w=min(2.999,max(0.,(t-1.76)/.333)); n=int(w); f=w-n; marche=t<2.76
    if marche: # pas chassés sur la pointe des pieds : un pied, puis l'autre
        d,g_=E(f,0,.5),E(f,.5,1.); x=X0+PAS_*(n+.5*d+.5*g_); p['x']=x; p['pieds']=[(X0+PAS_*(n+g_)-.26-x,-.02,.16*cloche(f,.5,1.)),(X0+PAS_*(n+d)+.26-x,-.02,.16*cloche(f,0,.5))]; p['roulis']=-8*cloche(f,0,.5)+8*cloche(f,.5,1.); p['haut']=.05*cloche(f,0,.5)+.05*cloche(f,.5,1.); p['tourne']=16; p['penche']=.05
    else: p['x']=-.44; p['pieds']=[(-.26,0,0),(.26,0,0)]; p['roulis']=0.; p['haut']=0.; p['tourne']=9; p['penche']=.05+.11*E(t,2.98,3.20)
    # bras
    if t<2.98: p['droit']=['rase','sort',E(t,2.90,3.02)]; p['gauche']=['rase','chut',E(t,2.70,2.86)]
    elif t<4.72: p['droit']=['sort','bocal',E(t,3.12,3.30)] if t>3.02 else ['rase','sort',1.]; p['gauche']=['rase','chut',1.] if t<3.54 else ['chut','toi',E(t,3.54,3.70)] if t<4.08 else ['toi','haut',E(t,4.08,4.24)]; p['brise']=(.03*math.sin(i*1.9),0,.035*math.sin(i*2.7)) if t>3.3 else (0,0,0)
    elif t<5.84: p['droit']=['bocal','sort',E(t,4.72,4.90)] if t<4.96 else ['sort','montre',E(t,4.96,5.18)]; p['gauche']=['haut','joue',E(t,4.72,4.92)]; p['pieces']=2 if t>=4.80 else 0; p['eventail']=E(t,5.16,5.34)*(1+.10*math.sin(i*2.1))
    else: p['droit']=['montre','cache',E(t,5.84,6.02)]; p['gauche']=['joue','chut',E(t,5.84,6.00)]
    rep='m' if t<2.7 else 'dents' if t<3.5 else 'rire' if t<5.84 else 'm'; b=bouche(y,t,rep,prec,i); prec=b
    if marche and b in('dents','rire'): b='e'
    p['bouche']=b
    p['regard']=cles(t,(0,(.70,-.10)),(2.10,(-.70,.0)),(2.42,(.70,-.10)),(2.72,(.10,.05)),(3.06,(.66,-.35)),(3.40,(.10,.08)),(3.54,(-.18,.10)),(4.10,(-.55,.62)),(4.45,(-.18,.10)),(4.74,(.72,.10)),(5.22,(.62,-.12)),(5.50,(.12,.10)),(5.86,(-.55,.05)),(6.06,(.55,.05)),(6.22,(-.16,.08)))
    clin=6.26<=t<6.46; p['paup']=(.10,.95) if clin else .92 if any(a<=t<a+.09 for a in(2.70,3.50,4.40,5.46)) else cles(t,(0,.05),(2.72,.14),(3.54,.10),(4.08,.34),(4.72,.0),(5.50,.22),(5.86,.10))
    p['pupille']=cles(t,(0,.42),(4.96,.46),(5.18,.62),(5.50,.52),(5.86,.42)); p['grand']=cles(t,(0,1.03),(3.54,1.),(5.16,1.10),(5.50,1.03))
    p['sourcils']=cles(t,(0,(16,-14,.008)),(2.72,(-4,-18,.006)),(3.10,(18,-16,.0)),(3.54,(-8,8,.0)),(4.08,(14,-14,.024)),(4.74,(8,-8,.014)),(5.16,(16,-16,.034)),(5.50,(-10,10,.004)),(5.86,(12,-20,.010)),(6.26,(-6,-26,.012)))
    if B: # elle se moque : petite danse
        q=(t-4.10)*math.tau*2.4; k=L(t,4.05,4.2); p['roulis']=6.5*k*math.sin(q); p['haut']=.045*k*abs(math.sin(q)); p['pieds']=[(-.26,0,.05*k*max(0,math.sin(q))),(.26,0,.05*k*max(0,-math.sin(q)))]; p['incline']=6*E(t,3.54,3.70)*(1-L(t,4.0,4.15))
    p['eclat_or']=70. if C else 0.
    p['ecrase']=.06*cloche(t,2.76,2.92)-.05*cloche(t,3.02,3.16)+.07*cloche(t,3.20,3.36)-.07*cloche(t,4.74,4.92)+.05*cloche(t,4.92,5.05)-.05*cloche(t,5.16,5.30)+.05*cloche(t,5.84,6.0)
    if t>=5.84: p['incline']=9*E(t,5.86,6.06); p['roulis']=-4*E(t,5.86,6.06); p['tourne']=9-17*E(t,5.84,6.04); p['haut']=.03*cloche(t,6.26,6.44)
    p['chap']=cles(t,(0,0.),(3.22,8.),(3.40,-3.),(3.6,0.),(4.76,-9.),(4.95,5.),(5.15,0.),(5.86,6.),(6.05,0.))+(5*math.sin((t-1.76)*math.tau*1.5) if marche else 0)+(6*math.sin((t-4.2)*math.tau*2.4) if B and t>4.1 else 0); p['flotte']=(-.10 if marche else .02)*(1+.5*math.sin(t*11))+(.09*math.sin((t-4.2)*math.tau*2.4) if B and t>4.1 else 0)
    # Fakto : il monte à la fenêtre, regarde, puis se redresse quand elle dit « en douce »
    z=-.75+2.62*(E(t,3.92,4.16)+.05*rebond(t,4.16,3.,6.)) if t<5.84 else 1.95+.13*E(t,6.06,6.24)+.05*cloche(t,6.24,6.4); p['espion']=(-.95,z,-8*E(t,4.3,4.5) if t<5.84 else 9*E(t,6.06,6.24)); return p
for i in range(int(FIN*IPS)+1):
    t=i/IPS; J.append(rond((cuisine if 1.76<=t<6.62 else salle)(i,t)))
json.dump(dict(ips=IPS,images=J),open(sys.argv[2],'w'),ensure_ascii=False); print(len(J),'images ·',' '.join(p['bouche'] for p in J)); print('salle',sum(p['lieu']=='salle' for p in J),'cuisine',sum(p['lieu']=='cuisine' for p in J))
