"""python da/voix.py films/<épisode>.voix.json <prise.wav> <voix_de_fin.wav> <dossier> : voix d'un épisode, resserrée et calée.
Écrit <dossier>/voix_montee.wav et <dossier>/textes.json. Même réglage que le pilote et l'épisode 2 : voix un peu plus aiguë, volume égalisé.
Le plan : {"duree":13.9,"aigu":1.17,"prises":[[début, fin dans la prise, début dans le film, "texte *mot jaune*", vitesse], …]}"""
import sys,json,subprocess,os
import numpy as np
J,P,F,D=sys.argv[1:5]; J=json.load(open(J)); os.makedirs(D,exist_ok=True); SR=48000; k=J.get('aigu',1.17)
def lit(f,filtre='anull'): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-af',filtre,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).copy()
y=np.zeros(int(J['duree']*SR),np.float32); T=[]
for a,b,t,txt,v in J['prises']:
    s=lit(P,f'atrim={a}:{b},asetpts=PTS-STARTPTS,aresample=48000,asetrate={int(48000*k)},aresample=48000,atempo={v/k:.5f}'); n=int(.012*SR); s[:n]*=np.linspace(0,1,n); s[-n:]*=np.linspace(1,0,n)
    r=np.sqrt(np.mean(s[np.abs(s)>.01]**2)+1e-9); s*=min(6,.120/r)**.85; i=int(t*SR); s=s[:len(y)-i]; y[i:i+len(s)]+=s; T.append((t,round(t+len(s)/SR,3),txt))
z=lit(F); f=J.get('fin',9.98)
for a,b,t in((0,.76,f),(1.04,3.41,f+.80)): q=z[int(a*SR):int(b*SR)].copy(); n=int(.015*SR); q[:n]*=np.linspace(0,1,n); q[-n:]*=np.linspace(1,0,n); q*=.115/np.sqrt(np.mean(z[z**2>1e-5]**2)); i=int(t*SR); y[i:i+len(q)]+=q
T+=[(f,f+.76,'Avec *MyFakt*,'),(f+.86,f+1.84,'*20 secondes*…'),(f+1.88,f+3.07,'et ta facture *avoue tout* !')]
y=np.tanh(y*1.5)/1.3; subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','pcm_s16le',f'{D}/voix_montee.wav'],input=y.astype(np.float32).tobytes(),check=True); json.dump(T,open(f'{D}/textes.json','w'),ensure_ascii=False)
for x in T: print(x)
