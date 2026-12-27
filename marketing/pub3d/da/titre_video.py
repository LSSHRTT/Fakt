"""python da/titre_video.py <entrée.mp4> <sortie.mp4 ou .jpg> <durée> "<ligne 1>" "<ligne 2>" [y]   (depuis marketing/pub3d)
Pose un titre gravé (deux étiquettes) sur le début d'une vidéo déjà finie, sans toucher au son. Avec une sortie .jpg : seulement la première image, pour contrôler."""
import sys,os,subprocess,tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, imprimes as I
from PIL import Image,ImageDraw,ImageFilter
E,SO,DU,L1,L2=sys.argv[1:6]; Y=int(sys.argv[6]) if len(sys.argv)>6 else 385
def ruban(txt,h,fond,rot):
    a=I.dymo(txt,fond=tuple(fond)).convert('RGBA'); w=int(a.width*h/a.height)
    if w>860: h=int(h*860/w); w=860
    a=a.resize((w,h),Image.LANCZOS); x=np.asarray(a,np.float32).copy(); y=np.linspace(0,1,h)[:,None,None]; x[...,:3]=np.clip(x[...,:3]+42*np.exp(-((y-.13)/.07)**2)-20*np.clip((y-.72)/.28,0,1),0,255); a=Image.fromarray(x.astype('uint8'),'RGBA'); p=40; c=Image.new('RGBA',(w+2*p,h+2*p),(0,0,0,0)); o=Image.new('L',c.size,0); ImageDraw.Draw(o).rectangle([p+4,p+12,p+w+4,p+h+12],fill=170); c.putalpha(o.filter(ImageFilter.GaussianBlur(10))); c.alpha_composite(a,(p,p)); return c.rotate(rot,expand=True,resample=Image.BICUBIC)
C=Image.new('RGBA',(1080,1920),(0,0,0,0))
for t,f,r,y in((L1,(18,20,24),1.4,Y),(L2,(176,32,40),-1.2,Y+170)): q=ruban(t,150,f,r); C.alpha_composite(q,(540-q.width//2,y-q.height//2))
with tempfile.TemporaryDirectory() as T:
    C.save(f'{T}/t.png')
    if SO.endswith('.jpg'): subprocess.run(['ffmpeg','-v','error','-y','-i',E,'-i',f'{T}/t.png','-filter_complex','[0:v][1:v]overlay=0:0','-frames:v','1','-q:v','2',SO],check=True); sys.exit()
    subprocess.run(['ffmpeg','-v','error','-y','-i',E,'-i',f'{T}/t.png','-filter_complex',f"[0:v][1:v]overlay=0:0:enable='lt(t,{DU})',format=yuv420p[v]",'-map','[v]','-map','0:a','-c:a','copy','-c:v','libx264','-preset','medium','-crf','17','-maxrate','20M','-bufsize','40M','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-movflags','+faststart',SO],check=True)
print(subprocess.run(['ffprobe','-v','error','-show_entries','format=duration,size:stream=codec_name,width,height,r_frame_rate','-of','compact',SO],capture_output=True,text=True).stdout)
