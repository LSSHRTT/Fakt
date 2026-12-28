"""python da/maquette_janvier.py <dossier> <sortie.mp4> : maquette animée de l'épisode 2, sans le vrai calcul image par image.
<dossier>/poses/<pose>.png : SCENE=1|2|3 POSE=<pose> python da/ep_janvier.py … ; fin.png et fin_oeil.png : QUI=janvier [OEIL=1] python da/fin_matin.py …
<dossier>/voix/ : python da/voix_janvier.py … . APERCU=0,24,60 : seulement ces images, côte à côte."""
import sys,ast,json,subprocess,math,os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); sys.path.insert(0,R+'/da'); src=open(R+'/da/monte_aveux.py').read(); W,H=1080,1920
import numpy as np, imprimes as I
from PIL import Image,ImageDraw,ImageFont,ImageFilter
for n in ast.parse(src).body:
    if isinstance(n,ast.FunctionDef) or (isinstance(n,ast.Assign) and getattr(n.targets[0],'id','') in('PO0','PP')): exec(ast.unparse(n))
E=os.path.abspath(sys.argv.pop(1)); T=json.load(open(E+'/voix/textes.json')); IPS=12; TOT=13.9; NO,RO,VE,JA=(18,20,24),(176,32,40),(8,112,68),(196,140,26)
# (de, à, pose, zoom début, zoom fin, centre x, centre y)
PLANS=[(0,.34,'souffle',1.,1.02,.5,.5),(.34,.96,'enroule',1.02,1.03,.5,.5),(.96,1.30,'avoue',1.12,1.14,.5,.45),(1.30,1.76,'gene',1.14,1.16,.5,.45),(1.76,3.52,'minuit',1.,1.07,.40,.55),(3.52,4.70,'minuit3',1.06,1.13,.35,.50),(4.70,5.84,'minuit2',1.42,1.55,.52,.60),(5.84,6.62,'minuit',1.50,1.56,.28,.55),
       (6.62,6.95,'avoue',1.10,1.10,.5,.45),(6.95,7.42,'fiere',1.10,1.12,.5,.45),(7.42,7.76,'souffle',1.,1.02,.5,.5),(7.76,8.42,'quoi',1.06,1.12,.5,.45),(8.42,9.85,'panique',1.,1.05,.5,.5),(9.85,13.166,'fin',1.,1.024,.5,.45),(13.166,14,'fin_oeil',1.024,1.03,.5,.45)]
RU=[dict(txt='J’AI AUGMENTÉ',h=140,fond=NO,y=275,rot=1.4,de=0,a=1.76),dict(txt='EN DOUCE',h=140,fond=RO,y=428,rot=-1.2,de=0,a=1.76),dict(txt='+2 € POUR ELLE',h=130,fond=JA,y=330,rot=-1.4,de=5.17,a=6.62,note='exemple, par mois'),dict(txt='SCAN MYFAKT',h=140,fond=VE,y=330,rot=1.,de=7.92,a=8.90),dict(txt='DÉCEMBRE 30 €',h=130,fond=NO,y=285,rot=-1.2,de=8.90,a=9.85,note='exemple, par mois'),dict(txt='JANVIER +2 €',h=130,fond=VE,y=430,rot=1.,de=9.22,a=9.85)]
RU=[(r,ruban(r['txt'],r['h'],r['fond'],r['rot'])) for r in RU]; IM={}
def pose(n):
    if n not in IM: IM[n]=Image.open(f'{E}/poses/{n}.png').convert('RGB').resize((W,H),Image.LANCZOS).filter(ImageFilter.UnsharpMask(2.4,80,2))
    return IM[n]
def image(i):
    t=i/IPS; p=next(p for p in PLANS if p[0]<=t+1e-6<p[1]); u=(t-p[0])/(p[1]-p[0]); z=p[3]+(p[4]-p[3])*u; j=(i//2)%2 if t<9.85 else 0; z*=1.006; w,h=W/z,H/z; x=min(max(p[5]*W-w/2,0),W-w) if z>1.05 else (W-w)/2; y=min(max(p[6]*H-h/2,0),H-h) if z>1.05 else (H-h)/2; x+=(1.6 if j else -1.6); y+=(-1.2 if j else 1.2); x,y=min(max(x,0),W-w),min(max(y,0),H-h)
    im=pose(p[2]).resize((W,H),Image.BICUBIC,box=(x,y,x+w,y+h)).convert('RGBA')
    for r,c in RU:
        a,b=r['de'],r['a']
        if a<=t+1e-6<b: k=1. if a==0 else {0:1.32,1:.96}.get(int(round((t-a)*IPS)),1.); q=c.resize((int(c.width*k),int(c.height*k)),Image.BICUBIC) if k!=1 else c; im.alpha_composite(q,(int(W/2-q.width/2),int(r['y']-q.height/2)))
    V=[r for r,_ in RU if r['de']<=t+1e-6<r['a']]; n=next((r['note'] for r in V if r.get('note')),None)
    if n: ImageDraw.Draw(im).text((W/2,min(r['y']-r['h']/2 for r in V)-40),n,font=PP,fill=(255,255,255,240),anchor='mm',stroke_width=4,stroke_fill=(14,12,16,255))
    q=[x for x in T if x[0]-.02<=t<x[1]+.22]
    if q: sous_titre(im,q[-1][2],1000 if t>=9.85 else 1420 if p[2].startswith('minuit') else 1345)
    return im.convert('RGB')
if __name__=='__main__':
    sys.argv[1]=os.path.abspath(sys.argv[1])
    AP=[int(x) for x in os.environ.get('APERCU','').split(',') if x]
    if AP:
        P=Image.new('RGB',(370*len(AP),650)); [P.paste(image(i).resize((366,650),Image.LANCZOS),(370*k,0)) for k,i in enumerate(AP)]; P.save(sys.argv[1],quality=90); sys.exit()
    os.chdir(R); subprocess.run(['python3','sons/mix.py','janvier',E+'/a.wav'],check=True); m=subprocess.run(['ffmpeg','-hide_banner','-i',E+'/a.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json','-f','null','-'],capture_output=True,text=True).stderr; m=json.loads(m[m.rindex('{'):m.rindex('}')+1])
    af=f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true,alimiter=limit=0.72:level=false:attack=1:release=60"
    N=int(round(TOT*IPS)); f=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(IPS),'-i','-','-i',E+'/a.wav','-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-af',af,'-r','24','-ar','48000','-c:v','libx264','-preset','veryfast','-crf','20','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','256k','-aac_tns','0','-aac_pns','0','-aac_is','0','-movflags','+faststart','-shortest',sys.argv[1]],stdin=subprocess.PIPE)
    for i in range(N): f.stdin.write(image(i).tobytes())
    f.stdin.close(); f.wait(); print('monté')
