"""python da/monte_aveux.py <film> <dossier du pilote> <fin.png> <fin_oeil.png> <sortie.mp4>   (depuis marketing/pub3d)
APERCU=0,14,40 python da/monte_aveux.py … planche.jpg : seulement ces images, côte à côte, pour contrôler sans tout monter (PLEIN=1 : la première, en pleine taille).
Pose les rubans gravés, les sous-titres et la carte de fin sur les images calculées (12 images/s), avec le son à -14 LUFS."""
import sys,os,json,subprocess,tempfile,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, imprimes as I
from PIL import Image,ImageDraw,ImageFont,ImageFilter
FILM,D,F1,F2,SORTIE=sys.argv[1:6]; W,H=1080,1920; IPS=12; J=json.load(open(f'films/{FILM}.son.json')); TOT=J['duree']; T=json.load(open(f'{D}/textes.json' if os.path.exists(f'{D}/textes.json') else f'films/{FILM}.textes.json')); R=json.load(open(f'films/{FILM}.rubans.json')); FIN=R['fin']
def ruban(txt,h,fond,rot):
    """ruban gravé posé sur l'image : brillant, ombre portée, bords coupés"""
    a=I.dymo(txt,fond=tuple(fond)).convert('RGBA'); w=int(a.width*h/a.height); a=a.resize((w,h),Image.LANCZOS); x=np.asarray(a,np.float32).copy(); y=np.linspace(0,1,h)[:,None,None]; x[...,:3]=np.clip(x[...,:3]+42*np.exp(-((y-.13)/.07)**2)-20*np.clip((y-.72)/.28,0,1),0,255); a=Image.fromarray(x.astype('uint8'),'RGBA'); p=40; c=Image.new('RGBA',(w+2*p,h+2*p),(0,0,0,0)); o=Image.new('L',c.size,0); ImageDraw.Draw(o).rectangle([p+4,p+12,p+w+4,p+h+12],fill=170); c.putalpha(o.filter(ImageFilter.GaussianBlur(10))); c.alpha_composite(a,(p,p)); return c.rotate(rot,expand=True,resample=Image.BICUBIC)
RU=[(r,ruban(r['txt'],r['h'],r['fond'],r.get('rot',0))) for r in R['rubans']]
PO0=I.pol('affiche',98); PP=I.pol('gras',32)
def sous_titre(im,txt,y):
    """une ligne, deux au plus ; le mot *important* en jaune lampe"""
    M=[]; j=False
    for k in txt.replace('*',' * ').split():
        if k=='*': j=not j
        elif k in '.…!?,' and M: M[-1]=(M[-1][0]+(' ' if k in '!?' else '')+k,M[-1][1])
        else: M.append((k,j))
    t=sum(PO0.getlength(m) for m,_ in M)+PO0.getlength(' ')*(len(M)-1); PO=PO0 if t<=880 or t>880*1.2 else I.pol('affiche',int(98*880/t)); e=PO.getlength(' '); L=[[]]; l=0
    for m,c in M:
        w=PO.getlength(m)
        if l+w>880 and L[-1]: L.append([]); l=0
        L[-1].append((m,c,w)); l+=w+e
    c=Image.new('RGBA',(W,130*len(L)+60),(0,0,0,0)); d=ImageDraw.Draw(c)
    for n,q in enumerate(L):
        x=W/2-(sum(w for _,_,w in q)+e*(len(q)-1))/2
        for m,k,w in q: d.text((x,30+130*n),m,font=PO,fill=(255,216,96,255) if k else (255,255,255,255),stroke_width=9,stroke_fill=(14,12,16,255)); x+=w+e
    o=Image.new('RGBA',c.size,(0,0,0,0)); o.putalpha(c.getchannel('A').filter(ImageFilter.GaussianBlur(12)).point(lambda v:int(v*.55))); im.alpha_composite(o,(0,int(y-65*len(L)-24))); im.alpha_composite(c,(0,int(y-65*len(L)-30)))
def hop(r,t): return float(np.interp(t,*zip(*r['bouge']))) if r.get('bouge') else 0. # l'étiquette est poussée par le personnage : [[instant, décalage en pixels], …]
N=int(round(TOT*IPS)); fin=[Image.open(f).convert('RGBA').resize((W,H),Image.LANCZOS) for f in(F1,F2)]; tmp=tempfile.mkdtemp(); av=None; AP=[int(x) for x in os.environ.get('APERCU','').split(',') if x]
for i in range(N):
    t=i/IPS
    if t<FIN:
        f=f'{D}/f/{i:04d}.png'
        if os.path.exists(f): av=Image.open(f).convert('RGB').resize((W,H),Image.LANCZOS).filter(ImageFilter.UnsharpMask(2.2,70,2)).convert('RGBA')
        im=av.copy(); g=next((c for c in R.get('coupes',[]) if c[0]<=t+1e-6<c[1]),None) # coupe rapprochée : [de, à, grossissement, centre x, centre y]
        if g: w,h=W/g[2],H/g[2]; x,y0=g[3]*(W-w),g[4]*(H-h); im=im.resize((W,H),Image.LANCZOS,box=(x,y0,x+w,y0+h))
        for r,c in RU:
            a,b=r['de'],r['a']
            if a<=t+1e-6<b:
                k=1. if a==0 else {0:1.32,1:.96}.get(int(round((t-a)*IPS)),1.); q=c.resize((int(c.width*k),int(c.height*k)),Image.BICUBIC) if k!=1 else c; im.alpha_composite(q,(int(r.get('x',W/2)-q.width/2),int(r['y']+hop(r,t)-q.height/2)))
        V=[r for r,_ in RU if r['de']<=t+1e-6<r['a']]; n=next((r['note'] for r in V if r.get('note')),None) # la mention « exemple » : au-dessus des étiquettes, sur le mur, jamais sur la facture
        if n: ImageDraw.Draw(im).text((W/2,min(r['y']+hop(r,t)-r['h']/2 for r in V)-40),n,font=PP,fill=(255,255,255,240),anchor='mm',stroke_width=4,stroke_fill=(14,12,16,255))
        y=next((c[2] for c in R.get('y_textes',[]) if c[0]<=t+1e-6<c[1]),R.get('y_texte',1262))
    else:
        z=1+.028*(t-FIN)/(TOT-FIN); s=fin[1 if t>=R['oeil'] else 0]; w,h=W/z,H/z; im=s.resize((W,H),Image.BICUBIC,box=((W-w)/2,(H-h)*.45,(W+w)/2,(H-h)*.45+h)); y=R.get('y_fin',1420)
    q=[x for x in T if x[0]-.02<=t<x[1]+.22]
    if q: sous_titre(im,q[-1][2],y)
    if AP and i not in AP: continue
    if AP and os.environ.get('PLEIN'): im.convert('RGB').save(SORTIE,quality=93); subprocess.run(['rm','-r',tmp]); sys.exit() # une seule image, en pleine taille
    im.convert('RGB').save(f'{tmp}/{i:04d}.jpg',quality=96)
if AP:
    P=Image.new('RGB',(460*len(AP),818))
    for k,i in enumerate(AP): P.paste(Image.open(f'{tmp}/{i:04d}.jpg').resize((460,818),Image.LANCZOS),(460*k,0))
    P.save(SORTIE,quality=90); subprocess.run(['rm','-r',tmp]); sys.exit()
subprocess.run(['python3','sons/mix.py',FILM,f'{tmp}/a.wav'],check=True)
m=subprocess.run(['ffmpeg','-hide_banner','-i',f'{tmp}/a.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json','-f','null','-'],capture_output=True,text=True).stderr; m=json.loads(m[m.rindex('{'):m.rindex('}')+1])
af=f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true,alimiter=limit=0.72:level=false:attack=1:release=60"
subprocess.run(['ffmpeg','-v','error','-y','-framerate',str(IPS),'-i',f'{tmp}/%04d.jpg','-i',f'{tmp}/a.wav','-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-af',af,'-r','24','-ar','48000','-c:v','libx264','-preset','medium','-crf',os.environ.get('CRF','18'),'-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','256k','-aac_tns','0','-aac_pns','0','-aac_is','0','-movflags','+faststart','-shortest',SORTIE],check=True)
subprocess.run(['rm','-r',tmp]); print(subprocess.run(['ffprobe','-v','error','-show_entries','format=duration,size:stream=codec_name,width,height,r_frame_rate','-of','compact',SORTIE],capture_output=True,text=True).stdout)
