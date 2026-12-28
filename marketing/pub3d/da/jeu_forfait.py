"""python jeu_forfait.py <voix.wav> <dossier> <voix_de_fin.wav> : épisode pilote « Le forfait passe aux aveux ».
Resserre la voix, la rend plus « petit personnage », puis écrit le jeu image par image (12 images/s) : jeu.json, voix_montee.wav, textes.json"""
import sys,json,subprocess,math,os
import numpy as np
V_,D=sys.argv[1:3]; os.makedirs(D,exist_ok=True); SR=48000; IPS=12; FIN=9.85; TOT=13.9
def lit(f,filtre='anull'): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-af',filtre,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).copy()
k=1.17 # la voix monte un peu : petit personnage
# (début, fin dans la prise, début dans le film, texte, vitesse)
PRISES=[(14.12,14.34,.10,'Bon…',1.),(15.14,15.55,.44,'d’accord.',1.),(16.91,17.51,1.02,'J’avoue !',1.),(18.29,19.22,1.74,'Tu paies *20 euros*.',1.),(20.29,21.32,2.86,'Et le même existe à *10*.',1.),(22.21,22.66,4.16,'Le reste ?',1.),(23.41,23.80,4.94,'Bah…',.92),(24.45,24.97,5.62,'c’est *pour moi*.',1.),(25.82,26.74,6.50,'Personne ne *vérifie*',1.02),(26.83,27.21,7.40,'jamais !',1.04),(28.88,29.44,8.02,'Oh non…',.80),(29.45,30.13,8.94,'pas *MyFakt*…',1.)]
y=np.zeros(int(TOT*SR),np.float32); T=[]
for a,b,t,txt,v in PRISES:
    s=lit(V_,f'atrim={a}:{b},asetpts=PTS-STARTPTS,aresample=48000,asetrate={int(48000*k)},aresample=48000,atempo={v/k:.5f}'); n=int(.012*SR); s[:n]*=np.linspace(0,1,n); s[-n:]*=np.linspace(1,0,n); r=np.sqrt(np.mean(s**2)+1e-9); s*=min(6,.105/r)**.85; i=int(t*SR); y[i:i+len(s)]+=s; T.append((t,round(t+len(s)/SR,3),txt))
T=[x for x in T if x[2]!='jamais !']; m=next(i for i,x in enumerate(T) if x[2]=='Personne ne *vérifie*'); T[m]=(T[m][0],7.72,'Personne ne *vérifie* jamais !')
if len(sys.argv)>3: # la phrase de fin, par le narrateur
    z=lit(sys.argv[3])
    for a,b,t in((0,.76,9.98),(1.04,3.41,10.78)): q=z[int(a*SR):int(b*SR)].copy(); n=int(.015*SR); q[:n]*=np.linspace(0,1,n); q[-n:]*=np.linspace(1,0,n); q*=.115/np.sqrt(np.mean(z[z**2>1e-5]**2)); i=int(t*SR); y[i:i+len(q)]+=q
    T+=[(9.98,10.74,'Avec *MyFakt*,'),(10.84,11.82,'*20 secondes*…'),(11.86,13.05,'et ta facture *avoue tout* !')]
y=np.tanh(y*1.5)/1.3; subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','pcm_s16le',f'{D}/voix_montee.wav'],input=y.astype(np.float32).tobytes(),check=True)
json.dump(T,open(f'{D}/textes.json','w'),ensure_ascii=False)
L=lambda t,a,b:max(0.,min(1.,(t-a)/(b-a))); S=lambda t,a,b:(lambda u:u*u*(3-2*u))(L(t,a,b)); E=lambda t,a,b:1-(1-L(t,a,b))**3
def cles(t,*K):
    """valeurs tenues, passage rapide de l'une à l'autre (0,12 s), comme un remplacement"""
    v=K[0][1]
    for q,w in K[1:]:
        u=L(t,q,q+.12); v=[a+(b-a)*u for a,b in zip(v,w)] if isinstance(w,(list,tuple)) else v+(w-v)*u
    return v
N=int(FIN*IPS); J=[]; prec='dents'; rng=np.random.default_rng(3)
for i in range(N):
    t=i/IPS; j=int((t+.03)*SR); w=y[max(0,j-1900):j+1900]; rms=float(np.sqrt(np.mean(w**2))) if len(w) else 0; F=np.abs(np.fft.rfft(w*np.hanning(len(w)))); fr=np.fft.rfftfreq(len(w),1/SR); cen=float((F*fr)[fr<6000].sum()/(F[fr<6000].sum()+1e-6))
    repos='dents' if t<1.0 or 3.85<t<4.1 else 'triste' if t<4.1 else 'm' if t<5.45 else 'rire' if t<7.85 else 'dents'
    b=repos if rms<.028 else ('e' if cen>1750 else 'a' if rms>.15 else 'o' if rms>.085 else 'u')
    if b==prec and b in('a','e','o') and i%2: b={'a':'o','e':'u','o':'a'}[b]
    prec=b
    if 8.02<=t<8.80 and rms>.05: b='cri'
    p=dict(bouche=b); tr=lambda A:float(A*math.sin(i*2.6)); peur=t<1.0 or t>7.85
    p['yeux']=[round(v,3) for v in cles(t,(0,(-.62,.05)),(.20,(.60,.10)),(.40,(-.30,.0)),(.62,(0,.16)),(2.95,(.62,-.15)),(3.75,(0,.16)),(4.10,(-.72,-.45)),(4.52,(.66,.05)),(4.80,(0,.16)),(7.95,(0,.10)),(8.9,(-.1,-.35)),(9.15,(0,.16)))]
    cl=any(a<=t<a+.13 for a in(.62,1.62,2.70,3.98,4.86)); p['paup']=.92 if cl else round(cles(t,(0,0.),(1.0,.06),(4.10,.16),(4.92,.40),(7.80,0.)),3)
    p['sourcils']=[round(v,3) for v in cles(t,(0,(22,-20,.012)),(1.05,(26,-24,.022)),(1.70,(10,-8,.018)),(2.95,(24,-22,.004)),(4.10,(-8,-22,.010)),(4.92,(4,-4,.006)),(5.55,(-6,6,.014)),(7.85,(26,-24,.030)))]
    p['pupille']=round(cles(t,(0,.34),(.62,.44),(7.90,.27)),3); p['grand']=round(cles(t,(0,1.05),(1.0,1.),(7.90,1.10)),3)
    m=['levees','mi',E(t,.50,.85)] if t<1.66 else ['mi','epaules',E(t,1.70,1.95)] if t<2.85 else ['epaules','table',E(t,2.90,3.20)] if t<4.88 else ['table','mi',E(t,4.90,5.15)] if t<5.55 else ['mi','nuque',E(t,5.58,5.92)] if t<7.88 else ['nuque','joues',E(t,7.92,8.17)]; p['mains']=[m,m]
    if 1.70<=t<2.85: p['mains']=[['mi','table',E(t,1.70,1.95)],['mi','index',E(t,1.70,1.95)]]
    if 2.85<=t<4.88: p['mains']=[['table','table',1.],['index','table',E(t,2.90,3.20)]]
    av=cles(t,(0,.0),(1.05,.30),(1.70,.42),(2.95,.12),(4.92,.22),(5.58,-.16),(7.92,.05)); to=cles(t,(0,-2.),(1.05,0.),(2.95,6.),(3.75,1.),(4.10,-9.),(4.52,7.),(4.80,0.),(5.58,-7.),(6.52,4.),(7.0,-5.),(7.92,0.)); p['corps']=[round(cles(t,(0,.04),(2.95,.07),(4.10,-.05),(4.80,.02),(5.58,.10),(7.92,0.))+tr(.012 if peur else .0),4),round(to+tr(1.3 if peur else 0),3),round(av,4)]
    p['haut']=round((.05*math.sin(math.pi*L(t,1.08,1.30))+.06*math.sin(math.pi*L(t,5.58,5.83))+.11*math.sin(math.pi*L(t,7.92,8.17)))+abs(tr(.008 if peur else 0)),4); p['ecrase']=round(.05*math.sin(math.pi*L(t,1.30,1.50))-.05*math.sin(math.pi*L(t,1.05,1.25))+.06*math.sin(math.pi*L(t,8.17,8.34))-.06*math.sin(math.pi*L(t,7.90,8.12)),4)
    p['lampe']=round(12*math.cos(TAU_*t/1.55)*math.exp(-t/1.7),2) if (TAU_:=2*math.pi) else 0
    if t>5: p['lampe']=0 if t<7.9 else round(7*math.sin(TAU_*(t-7.9)/1.3)*math.exp(-(t-7.9)/1.6),2)
    elif t>4.2: p['lampe']=0
    if 3.3<=t<4.7: p['goutte']=round(L(t,3.3,4.7)**1.4,3)
    if t>=5.42: p['lunettes']=round((1-E(t,5.42,5.62))*1.0-(.34*E(t,7.86,8.02))-(.55*L(t,8.35,8.6)),3); p['chaine']=1
    if t>=8.62: p.pop('lunettes')
    p['zoom']=round(.27*(1-S(t,.45,1.12))+.10*S(t,3.2,4.6)*(1-S(t,4.8,5.3))+.17*S(t,7.95,9.5),4)
    if t>=7.75: p['noirceur']=round(.72*E(t,7.72,7.90)-.30*S(t,8.7,9.2),3); p['scan']=round(L(t,7.75,8.70)*1.02-.02,3) if t<8.75 else 1.; p['halo_scan']=round(.4+.6*S(t,7.75,8.2),3)
    J.append(p)
json.dump(dict(ips=IPS,images=J),open(f'{D}/jeu.json','w'),ensure_ascii=False); print(len(J),'images ·',' '.join(p['bouche'] for p in J))
