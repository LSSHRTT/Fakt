"""python da/voix_janvier.py <prise.wav> <voix_de_fin.wav> <dossier> : épisode « La hausse de janvier », voix resserrée et calée.
Écrit <dossier>/voix_montee.wav et <dossier>/textes.json. Mêmes réglages de voix que le pilote (jeu_forfait.py)."""
import sys,json,subprocess,os
import numpy as np
P,F,D=sys.argv[1:4]; os.makedirs(D,exist_ok=True); SR=48000; TOT=13.9; k=1.17
def lit(f,filtre='anull'): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-af',filtre,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).copy()
# (début, fin dans la prise, début dans le film, texte, vitesse)
PRISES=[(18.59,19.12,.38,'Oui, bon…',1.),(20.46,21.08,1.02,'*j’ai augmenté*.',1.),(22.34,24.06,1.86,'À *minuit*, le 1er janvier !',1.05),(24.99,26.13,3.58,'Toi, tu faisais *la fête*…',1.06),(27.12,28.22,4.74,'et moi, j’ai pris *2 euros*.',1.04),
        (28.94,29.74,5.86,'*En douce* !',1.10),(30.78,31.56,6.70,'Personne n’a *rien vu* !',1.06),(33.13,33.44,8.02,'Quoi ?',.90),(34.56,35.70,8.56,'T’as gardé *celle de décembre* ?!',1.02)]
y=np.zeros(int(TOT*SR),np.float32); T=[]
for a,b,t,txt,v in PRISES:
    s=lit(P,f'atrim={a}:{b},asetpts=PTS-STARTPTS,aresample=48000,asetrate={int(48000*k)},aresample=48000,atempo={v/k:.5f}'); n=int(.012*SR); s[:n]*=np.linspace(0,1,n); s[-n:]*=np.linspace(1,0,n); r=np.sqrt(np.mean(s**2)+1e-9); s*=min(6,.105/r)**.85; i=int(t*SR); y[i:i+len(s)]+=s; T.append((t,round(t+len(s)/SR,3),txt))
z=lit(F)
for a,b,t in((0,.76,9.98),(1.04,3.41,10.78)): q=z[int(a*SR):int(b*SR)].copy(); n=int(.015*SR); q[:n]*=np.linspace(0,1,n); q[-n:]*=np.linspace(1,0,n); q*=.115/np.sqrt(np.mean(z[z**2>1e-5]**2)); i=int(t*SR); y[i:i+len(q)]+=q
T+=[(9.98,10.74,'Avec *MyFakt*,'),(10.84,11.82,'*20 secondes*…'),(11.86,13.05,'et ta facture *avoue tout* !')]
y=np.tanh(y*1.5)/1.3; subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','pcm_s16le',f'{D}/voix_montee.wav'],input=y.astype(np.float32).tobytes(),check=True); json.dump(T,open(f'{D}/textes.json','w'),ensure_ascii=False)
for x in T: print(x)
