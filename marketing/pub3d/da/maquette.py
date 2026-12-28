"""python da/maquette.py films/<épisode>.maquette.json <dossier> <sortie.mp4> : maquette animée d'un épisode, sans le vrai calcul image par image.
<dossier>/poses/<pose>.png : les images clés (ep_<épisode>.py), fin.png et fin_oeil.png (fin_matin.py) ; <dossier>/voix/textes.json : da/voix.py.
Le plan : plans [de, à, pose, zoom début, zoom fin, centre x, centre y, tremblement en pixels], rubans, y_textes. APERCU=0,24,60 : seulement ces images, côte à côte."""
import sys,ast,json,subprocess,math,os
import numpy as np
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); sys.path.insert(0,R+'/da'); import imprimes as I
from PIL import Image,ImageDraw,ImageFont,ImageFilter
W,H,IPS=1080,1920,12; J=json.load(open(sys.argv[1])); E,S=map(os.path.abspath,sys.argv[2:4]); T=json.load(open(E+'/voix/textes.json')); FIN=J['fin']
for n in ast.parse(open(R+'/da/monte_aveux.py').read()).body: # mêmes étiquettes et mêmes sous-titres que le vrai montage
    if isinstance(n,ast.FunctionDef) or (isinstance(n,ast.Assign) and getattr(n.targets[0],'id','') in('PO0','PP')): exec(ast.unparse(n))
RU=[(r,ruban(r['txt'],r['h'],r['fond'],r['rot'])) for r in J['rubans']]; IM={}
def pose(n):
    if n not in IM: IM[n]=Image.open(f'{E}/poses/{n}.png').convert('RGB').resize((W,H),Image.LANCZOS).filter(ImageFilter.UnsharpMask(2.4,80,2))
    return IM[n]
def plan(t): return next(p for p in J['plans'] if p[0]<=t+1e-6<p[1])
def image(i):
    t=i/IPS; p=plan(t); u=(t-p[0])/(p[1]-p[0]); z=max(1.,p[3]+(p[4]-p[3])*u)*1.006; j=(i//2)%2 if t<FIN else 0; w,h=W/z,H/z
    x=p[5]*W-w/2 if z>1.05 else (W-w)/2; y=p[6]*H-h/2 if z>1.05 else (H-h)/2; x+=(1.6 if j else -1.6); y+=(-1.2 if j else 1.2)
    if len(p)>7 and p[7]: x+=p[7]*(1 if i%2 else -1); y+=p[7]*.5*(1 if (i//2)%2 else -1)
    x,y=min(max(x,0),W-w),min(max(y,0),H-h); im=pose(p[2]).resize((W,H),Image.BICUBIC,box=(x,y,x+w,y+h)).convert('RGBA'); V=[r for r,_ in RU if r['de']<=t+1e-6<r['a']]
    for r,c in RU:
        a,b=r['de'],r['a']
        if a<=t+1e-6<b: k=1. if a==0 else {0:1.32,1:.96}.get(int(round((t-a)*IPS)),1.); q=c.resize((int(c.width*k),int(c.height*k)),Image.BICUBIC) if k!=1 else c; im.alpha_composite(q,(int(W/2-q.width/2),int(r['y']-q.height/2)))
    n=next((r['note'] for r in V if r.get('note')),None)
    if n: ImageDraw.Draw(im).text((W/2,min(r['y']-r['h']/2 for r in V)-40),n,font=PP,fill=(255,255,255,240),anchor='mm',stroke_width=4,stroke_fill=(14,12,16,255))
    q=[x for x in T if x[0]-.02<=t<x[1]+.22 and (t<x[1] or plan(x[1]-.02)[2]==p[2])] # un sous-titre ne déborde jamais sur la scène suivante
    if q: sous_titre(im,q[-1][2],J['y_textes'].get(p[2],1345))
    return im.convert('RGB')
if __name__=='__main__':
    AP=[int(x) for x in os.environ.get('APERCU','').split(',') if x]
    if AP:
        c=min(7,len(AP)); P=Image.new('RGB',(286*c,504*-(-len(AP)//c))); [P.paste(image(i).resize((282,501),Image.LANCZOS),(286*(k%c),504*(k//c))) for k,i in enumerate(AP)]; P.save(S,quality=90); sys.exit()
    os.chdir(R); subprocess.run(['python3','sons/mix.py',J['film'],E+'/a.wav'],check=True); m=subprocess.run(['ffmpeg','-hide_banner','-i',E+'/a.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json','-f','null','-'],capture_output=True,text=True).stderr; m=json.loads(m[m.rindex('{'):m.rindex('}')+1])
    af=f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true,alimiter=limit=0.72:level=false:attack=1:release=60"
    N=int(round(J['duree']*IPS)); f=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(IPS),'-i','-','-i',E+'/a.wav','-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-af',af,'-r','24','-ar','48000','-c:v','libx264','-preset','veryfast','-crf','20','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','256k','-aac_tns','0','-aac_pns','0','-aac_is','0','-movflags','+faststart','-shortest',S],stdin=subprocess.PIPE)
    for i in range(N): f.stdin.write(image(i).tobytes())
    f.stdin.close(); f.wait(); print('monté',S)
