"""python3 flou.py : prépare les fonds photo (HDR) avec un vrai flou d'objectif (disques lumineux) → objets/<nom>/fond.hdr et apercu.jpg."""
import os,sys,numpy as np
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'objets')
def lit_hdr(p):
    b=open(p,'rb').read(); i=b.index(b'\n\n')+2; j=b.index(b'\n',i); s=b[i:j].split(); h,w=int(s[1]),int(s[3]); q=j+1; out=np.zeros((h,w,4),np.uint8); a=np.frombuffer(b,np.uint8)
    for y in range(h):
        assert a[q]==2 and a[q+1]==2; q+=4
        for c in range(4):
            x=0
            while x<w:
                n=int(a[q])
                if n>128: out[y,x:x+n-128,c]=a[q+1]; x+=n-128; q+=2
                else: out[y,x:x+n,c]=a[q+1:q+1+n]; x+=n; q+=1+n
    e=np.ldexp(1.,out[...,3].astype(int)-136)[...,None]; return out[...,:3]*e
def ecrit_hdr(p,x):
    m=x.max(2); f,e=np.frexp(np.maximum(m,1e-32)); k=np.where(m>1e-32,f*256/np.maximum(m,1e-32),0)[...,None]; o=np.concatenate([np.clip(x*k,0,255),np.where(m>1e-32,e+128,0)[...,None]],2).astype(np.uint8)
    open(p,'wb').write(b'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n'%x.shape[:2]+o.tobytes())
def reduit(x,k): h,w,_=x.shape; return x.reshape(h//k,k,w//k,k,3).mean((1,3))
def disque(x,r):
    h,w,_=x.shape; y,X=np.mgrid[-(h//2):h-h//2,-(w//2):w-w//2]; d=np.sqrt(X**2+y**2); n=np.clip(r-d+.5,0,1)*(1+.35*np.clip((d-r*.82)/(r*.18),0,1)); n/=n.sum(); F=np.fft.rfft2(np.fft.ifftshift(n)); return np.maximum(np.stack([np.fft.irfft2(np.fft.rfft2(x[...,c])*F,s=(h,w)) for c in range(3)],2),0)
def apercu(x,p,ex=1.):
    from PIL import Image
    y=np.clip(x*ex,0,None); y=(y*(2.51*y+.03))/(y*(2.43*y+.59)+.14); Image.fromarray((np.clip(y,0,1)**(1/2.2)*255).astype(np.uint8)).save(p,quality=88)
RAYON={'photo_studio_loft_hall':13,'christmas_photo_studio_01':11,'christmas_photo_studio_05':12}
if __name__=='__main__':
    for n in sys.argv[1:] or ['christmas_photo_studio_01','christmas_photo_studio_05','photo_studio_loft_hall']:
        x=lit_hdr(f'{D}/{n}/4k.hdr'); apercu(reduit(x,2),f'{D}/{n}/net.jpg'); f=disque(np.minimum(x,40),RAYON.get(n,12)); ecrit_hdr(f'{D}/{n}/fond.hdr',f.astype(np.float64)); apercu(reduit(f,2),f'{D}/{n}/apercu.jpg'); print(n,x.shape,'moyenne',x.mean().round(2),'max',x.max().round(1))
