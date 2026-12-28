"""Tout ce qui est imprimé ou écrit dans « La vie secrète de tes factures » : factures inventées, étiquettes, pièces, farine.
Aucun vrai logo ni nom de fournisseur, aucun vrai montant : les papiers portent la mention « exemple »."""
import os,random,math
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops
ICI=os.path.dirname(os.path.abspath(__file__)); G=os.path.join(ICI,'..','node_modules','@expo-google-fonts')
POL={'fin':'inter/400Regular/Inter_400Regular.ttf','moyen':'inter/600SemiBold/Inter_600SemiBold.ttf','gras':'inter/800ExtraBold/Inter_800ExtraBold.ttf','noir':'inter/900Black/Inter_900Black.ttf',
     'feutre':'covered-by-your-grace/400Regular/CoveredByYourGrace_400Regular.ttf','bille':'reenie-beanie/400Regular/ReenieBeanie_400Regular.ttf','machine':'special-elite/400Regular/SpecialElite_400Regular.ttf',
     'mono':'space-mono/400Regular/SpaceMono_400Regular.ttf','monog':'space-mono/700Bold/SpaceMono_700Bold.ttf','promo':'shrikhand/400Regular/Shrikhand_400Regular.ttf','affiche':'barlow-condensed/800ExtraBold/BarlowCondensed_800ExtraBold.ttf'}
def pol(n,t): return ImageFont.truetype(os.path.join(G,POL[n]),int(t))
def hexa(h,a=255): return (*[int(h[i:i+2],16) for i in(1,3,5)],a)

def _logo(d,quoi,x,y,t,c):
    """petits pictos maison : flamme, wifi, téléphone, éclair, bouclier"""
    if quoi=='gaz':
        d.polygon([(x+t*.5,y),(x+t*.78,y+t*.34),(x+t*.86,y+t*.62),(x+t*.5,y+t),(x+t*.14,y+t*.62),(x+t*.24,y+t*.36),(x+t*.38,y+t*.46)],fill=c); d.ellipse([x+t*.14,y+t*.38,x+t*.86,y+t],fill=c); d.ellipse([x+t*.36,y+t*.62,x+t*.64,y+t*.95],fill=(255,255,255,255))
    elif quoi=='box':
        for i,r in enumerate((.5,.34,.18)): d.arc([x+t*(.5-r),y+t*(.62-r),x+t*(.5+r),y+t*(.62+r)],215,325,fill=c,width=int(t*.085))
        d.ellipse([x+t*.43,y+t*.62,x+t*.57,y+t*.76],fill=c)
    elif quoi=='mobile': d.rounded_rectangle([x+t*.26,y,x+t*.74,y+t],t*.1,outline=c,width=int(t*.08)); d.ellipse([x+t*.45,y+t*.82,x+t*.55,y+t*.92],fill=c)
    elif quoi=='elec': d.polygon([(x+t*.58,y),(x+t*.18,y+t*.58),(x+t*.46,y+t*.58),(x+t*.4,y+t),(x+t*.82,y+t*.4),(x+t*.54,y+t*.4)],fill=c)
    elif quoi=='cal': d.rounded_rectangle([x+t*.08,y+t*.12,x+t*.92,y+t*.96],t*.10,outline=c,width=int(t*.08)); d.rectangle([x+t*.08,y+t*.20,x+t*.92,y+t*.38],fill=c); [d.line([x+t*k,y,x+t*k,y+t*.2],fill=c,width=int(t*.09)) for k in(.30,.70)]; d.text((x+t*.5,y+t*.67),'1',font=pol('noir',t*.50),fill=c,anchor='mm')
    elif quoi=='assur': d.polygon([(x+t*.5,y),(x+t*.9,y+t*.16),(x+t*.86,y+t*.6),(x+t*.5,y+t),(x+t*.14,y+t*.6),(x+t*.1,y+t*.16)],fill=c)

def _vieillir(im,graine,plis=(1/3,2/3),jauni=.0,taches=1):
    """encre irrégulière, plis blanchis, bords salis, traces de doigts"""
    R=np.random.default_rng(graine); a=np.asarray(im.convert('RGB'),np.float32)/255; h,w=a.shape[:2]
    def nuage(n,fl): t=Image.fromarray((R.random((n,int(n*w/h)+1))*255).astype('uint8')).resize((w,h),Image.BICUBIC); return np.asarray(t.filter(ImageFilter.GaussianBlur(fl)),np.float32)/255
    encre=1-a.min(axis=2); manque=np.clip((nuage(h//3,.8)-.60)*5,0,1)*.42*encre # petits manques d'encre
    a=a+(1-a)*manque[...,None]
    y=np.arange(h)[:,None]/h
    for v in plis: # au pli, l'encre s'écaille et le papier s'éclaircit
        d=np.abs(y-(1-v)-(nuage(60,8)-.5)*.004)*h; f=np.exp(-(d/5.5)**2)*(.45+.55*nuage(200,2)); a=a+(1-a)*(f*.85)[...,None]; a*=1-(np.exp(-((d-10)/9)**2)*.055)[...,None]
    x=np.arange(w)[None,:]/w; bord=np.minimum(np.minimum(x,1-x)*w/h,np.minimum(y,1-y)); s=np.exp(-bord/.006)*(.2+nuage(26,14)); a*=1-(s*(.10+.22*jauni))[...,None]*np.array([.7,.85,1.1],np.float32)
    n=nuage(9,40); a*=1-((n-.5)*.035)[...,None]*np.array([.5,.8,1.3],np.float32)
    if jauni: a*=1-jauni*np.array([.10,.24,.52],np.float32)*(.72+.5*nuage(7,60))[...,None]
    return Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))

def rond_cafe(im,cx,cy,r,graine=3,force=.5):
    """la trace de tasse que tout le monde connaît"""
    w,h=im.size; R=np.random.default_rng(graine); Y,X=np.mgrid[0:h,0:w].astype(np.float32); an=np.arctan2(Y-cy,X-cx); d=np.hypot(X-cx,Y-cy); on=r*(1+.012*np.sin(an*3+1)+.007*np.sin(an*7+2)); e=np.abs(d-on)
    k=(.55+.45*np.sin(an*1.0+.6))*(.8+.2*np.sin(an*11)); f=(np.exp(-(e/(r*.022))**2)*.95+np.exp(-(e/(r*.075))**2)*.32)*k+(d<on)*.05
    a=np.asarray(im.convert('RGB'),np.float32)/255; a*=1-(np.clip(f,0,1)*force)[...,None]*np.array([.42,.66,.92],np.float32); return Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))

def facture(quoi='gaz',titre='GAZ',accent='#e8782a',graine=1,W=1500,H=2100,lignes=None,visage=True,cafe=False,tampon=None,mot=None,total='••,•• €',montants=None,barre=None):
    """une facture crédible : en-tête, adresse, tableau, code-barres, petites lignes. Le milieu haut reste calme : le visage s'y pose."""
    R=random.Random(graine); im=Image.new('RGBA',(W,H),(252,251,247,255)); d=ImageDraw.Draw(im); g=(58,60,66,255); g2=(140,143,150,255); c=hexa(accent); m=int(W*.075)
    d.rectangle([0,0,W,int(H*.018)],fill=c); _logo(d,quoi,m,int(H*.045),int(W*.105),c); d.text((m+W*.13,H*.034),titre,font=pol('noir',W*.092),fill=c); d.text((m+W*.137,H*.1035),'facture d’exemple',font=pol('moyen',W*.03),fill=g2)
    for i in range(4): d.text((W-m,H*(.042+.0165*i)),['Client n° 000 000','Contrat : exemple','Date : —','Page 1 sur 3'][i],font=pol('fin',W*.0235),fill=g2,anchor='ra')
    y=int(H*(.545 if visage else .19)); d.text((m,y),'Ce que tu paies',font=pol('gras',W*.043),fill=g); y+=int(H*.036); d.line([m,y,W-m,y],fill=c,width=5); y+=int(H*.012)
    for i,l in enumerate(lignes or ['Abonnement','Consommation','Option « confort »','Taxes et contributions']):
        d.text((m,y),l,font=pol('moyen',W*.034),fill=g); d.text((W-m,y),montants[i] if montants else '••,•• €',font=pol('moyen',W*.034),fill=g,anchor='ra'); d.text((m,y+W*.0385),'période du 1er au 31',font=pol('fin',W*.019),fill=g2); y+=int(H*.0475); d.line([m,y-int(H*.0065),W-m,y-int(H*.0065)],fill=(214,214,212,255),width=2)
    y+=int(H*.006); d.rounded_rectangle([m,y,W-m,y+int(H*.052)],14,fill=tuple(int(252-(252-v)*.16) for v in c[:3])+(255,),outline=c,width=5); d.text((m+W*.03,y+H*.026),'À payer',font=pol('gras',W*.041),fill=g,anchor='lm'); d.text((W-m-W*.03,y+H*.026),total,font=pol('noir',W*.05),fill=c,anchor='rm')
    if barre: f=pol('gras',W*.040); x=W-m-W*.06-pol('noir',W*.05).getlength(total); d.text((x,y+H*.026),barre,font=f,fill=g2,anchor='rm'); d.line([x-f.getlength(barre)-8,y+H*.029,x+8,y+H*.023],fill=(196,38,34,255),width=7)
    y+=int(H*.068)
    x=m
    while x<m+W*.34: l=R.choice([3,3,5,8,11]); d.rectangle([x,y,x+l,y+int(H*.043)],fill=(30,30,34,255)); x+=l+R.choice([4,5,8,11])
    d.text((m,y+H*.046),'0000 0000 0000 0000',font=pol('mono',W*.019),fill=g2)
    t='Ce document est inventé pour une histoire. Aucun fournisseur, aucun client et aucun montant réels. Les petites lignes, c’est justement là que tout se cache.'.split(); L=['']; 
    for k in t: L[-1:]=[L[-1]+' '+k] if len(L[-1]+k)<46 else [L[-1],k]
    for i,l in enumerate(L[:5]): d.text((W*.46,y+i*H*.0112),l.strip(),font=pol('fin',W*.0185),fill=g2)
    if tampon:
        s=Image.new('RGBA',(int(W*.62),int(W*.2)),(0,0,0,0)); e=ImageDraw.Draw(s); r=(196,38,34,235); e.rounded_rectangle([8,8,s.width-8,s.height-8],18,outline=r,width=12); t=W*.092
        while pol('noir',t).getlength(tampon)>s.width-70: t-=2
        e.text((s.width/2,s.height/2+4),tampon,font=pol('noir',t),fill=r,anchor='mm')
        n=Image.fromarray((np.random.default_rng(graine).random((s.height//5,s.width//5))*255).astype('uint8')).resize(s.size,Image.BICUBIC).point(lambda v:255 if v>62 else 90); s.putalpha(ImageChops.multiply(s.getchannel('A'),n)); s=s.rotate(11,expand=True,resample=Image.BICUBIC); im.alpha_composite(s,(int(W*.32),int(H*.80)))
    if mot: e=Image.new('RGBA',(W,int(H*.09)),(0,0,0,0)); ImageDraw.Draw(e).text((W*.06,0),mot,font=pol('bille',W*.12),fill=(28,52,150,235)); im.alpha_composite(e.rotate(3,resample=Image.BICUBIC,expand=False),(0,int(H*.905)))
    im=im.convert('RGB'); im=rond_cafe(im,W*.80,H*.83,W*.17,graine) if cafe else im
    return _vieillir(im,graine)

def etiquette(txt,W=900,H=520,fond=(233,205,160),encre=(52,33,24),trou=True):
    """étiquette en kraft écrite au feutre"""
    R=np.random.default_rng(5); a=np.ones((H,W,3),np.float32)*np.array(fond,np.float32)/255; n=Image.fromarray((R.random((H//2,W//2))*255).astype('uint8')).resize((W,H),Image.BICUBIC); a*=.93+.14*(np.asarray(n,np.float32)/255)[...,None]
    im=Image.fromarray((np.clip(a,0,1)*255).astype('uint8')); d=ImageDraw.Draw(im); t=H*.62
    while pol('feutre',t).getlength(txt)>W*.86: t*=.96
    d.text((W/2,H*.53),txt,font=pol('feutre',t),fill=encre,anchor='mm'); w=pol('feutre',t).getlength(txt)
    d.line([(W/2-w*.46,H*.86),(W/2+w*.3,H*.835),(W/2+w*.45,H*.85)],fill=encre,width=int(H*.022)); return im

def relief_piece(n=700,signe='€',graine=1):
    """relief d'une pièce inventée : listel, grènetis, signe au centre, rayures d'usure"""
    im=Image.new('L',(n,n),70); d=ImageDraw.Draw(im); d.ellipse([4,4,n-4,n-4],fill=225); d.ellipse([n*.065,n*.065,n*.935,n*.935],fill=95)
    for i in range(72): a=i*math.tau/72; x,y=n/2+n*.405*math.cos(a),n/2+n*.405*math.sin(a); d.ellipse([x-n*.0105,y-n*.0105,x+n*.0105,y+n*.0105],fill=205)
    d.text((n/2,n*.5),signe,font=pol('noir',n*.56),fill=215,anchor='mm'); im=im.filter(ImageFilter.GaussianBlur(n*.0045)); R=random.Random(graine); s=Image.new('L',(n,n),0); e=ImageDraw.Draw(s)
    for _ in range(170): x,y,a,l=R.random()*n,R.random()*n,R.random()*math.tau,R.random()*n*.22; e.line([x,y,x+l*math.cos(a),y+l*math.sin(a)],fill=R.randint(3,10),width=1)
    return ImageChops.subtract(im,s)

def contrat(W=1500,H=2500,graine=6):
    """le vieux contrat : tapé à la machine, jauni, jamais relu"""
    im=Image.new('RGBA',(W,H),(240,226,190,255)); d=ImageDraw.Draw(im); e=(62,48,38,255); e2=(120,98,78,255); d.text((W/2,H*.055),'CONTRAT',font=pol('machine',W*.150),fill=e,anchor='mm'); d.text((W/2,H*.100),'conditions générales, exemple',font=pol('machine',W*.036),fill=e2,anchor='mm'); d.line([W*.14,H*.122,W*.86,H*.122],fill=e2,width=4)
    t=('Article 1. Le présent contrat dure. Article 2. Il se renouvelle tout seul, sans bruit, chaque année. Article 3. Personne ne le relit jamais, et c’est bien dommage. Article 4. Voir l’article 5. Article 5. Voir l’article 4. Article 6. Les petites lignes sont petites exprès. ')*4; m=t.split(); y=H*.535; f=pol('machine',W*.0285); l=''
    for k in m:
        if f.getlength(l+' '+k)>W*.80: d.text((W*.10,y),l.strip(),font=f,fill=e); y+=H*.0165; l=k
        else: l+=' '+k
        if y>H*.875: break
    d.text((W*.10,H*.905),'Signé le :  il y a longtemps',font=pol('machine',W*.034),fill=e); s=Image.new('RGBA',(int(W*.40),int(H*.07)),(0,0,0,0)); ImageDraw.Draw(s).text((10,0),'illisible',font=pol('bille',W*.13),fill=(30,48,130,230)); im.alpha_composite(s.rotate(6,expand=True,resample=Image.BICUBIC),(int(W*.52),int(H*.915))); im=rond_cafe(im.convert('RGB'),W*.24,H*.80,W*.19,2,.75); return _vieillir(im,graine,plis=(1/3,2/3),jauni=.40)
def promo(W=1300,H=1650,graine=7):
    """la promo : elle brille, elle promet, elle s'en va"""
    Y,X=np.mgrid[0:H,0:W]; a=np.arctan2(Y-H*.36,X-W*.5); r=(np.sin(a*18)>0)[...,None]; im=Image.fromarray((r*np.array([255,74,96])+(1-r)*np.array([240,44,74])).astype('uint8')).convert('RGBA'); d=ImageDraw.Draw(im); j=(255,224,64,255); b=(255,255,255,255)
    e=Image.new('RGBA',(W,int(H*.2)),(0,0,0,0)); q=ImageDraw.Draw(e); f=pol('promo',W*.215); q.text((W/2+9,H*.1+9),'Promo !',font=f,fill=(120,8,40,255),anchor='mm'); q.text((W/2,H*.1),'Promo !',font=f,fill=j,anchor='mm'); im.alpha_composite(e.rotate(4,resample=Image.BICUBIC),(0,int(H*.022)))
    y=H*.66; pts=[]; cx,cy=W*.5,H*.775
    for i in range(36): k=W*(.385 if i%2 else .33); t=i*math.tau/36; pts.append((cx+k*math.cos(t),cy+k*.70*math.sin(t)))
    d.polygon(pts,fill=j); d.text((cx,cy-H*.052),'C’est super !',font=pol('noir',W*.078),fill=(190,16,56,255),anchor='mm'); d.text((cx,cy+H*.004),'les premiers mois',font=pol('gras',W*.056),fill=(190,16,56,255),anchor='mm'); d.text((cx,cy+H*.05),'(après, on verra)',font=pol('fin',W*.030),fill=(150,40,60,255),anchor='mm'); d.text((W/2,H*.975),'Exemple. Le prix change à la fin de la promo.',font=pol('fin',W*.022),fill=(255,220,225,255),anchor='mm'); return _vieillir(im,graine,plis=(.5,))
def mur_suspects(W=2064,H=3672,ech=500.,z0=-.1,lignes=(.5,2.51),decal=.32,titre=('LA VIE SECRÈTE','DE TES','FACTURES')):
    """peinture au mur : lignes de taille, centimètres et titre de la série, légèrement usés (masque)"""
    im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im); Z=lambda z:H-(z-z0)*ech
    for i,z in enumerate(np.arange(lignes[0],lignes[1],.25)):
        g=i%2==0; e=9 if g else 4; z+=decal; d.rectangle([0,Z(z)-e/2,W,Z(z)+e/2],fill=235 if g else 150)
        if g:
            for x,an in((W*.028,'ls'),(W*.972,'rs')): d.text((x,Z(z)-12),f'{(z-decal)*10:.0f} cm',font=pol('affiche',ech*.135),fill=240,anchor=an)
    y=Z(4.98)
    for i,(t,k) in enumerate(zip(titre,(1.,.52,1.))):
        f=100.
        while pol('affiche',f).getlength(t)<W*(.80 if i!=1 else .20): f+=6
        b=d.textbbox((0,0),t,font=pol('affiche',f)); d.text((W/2-(b[2]+b[0])/2,y-b[1]),t,font=pol('affiche',f),fill=245); y+=b[3]-b[1]+ech*.11
    R=np.random.default_rng(4); a=np.asarray(im,np.float32)/255; n=sum(np.asarray(Image.fromarray((R.random((q,int(q*W/H)+1))*255).astype('uint8')).resize((W,H),Image.BICUBIC),np.float32)/255*k for q,k in((14,.4),(120,.35),(700,.25))); return Image.fromarray((np.clip(a*np.clip((n-.20)*6,.25,1),0,1)*255).astype('uint8'))
def dymo(txt,fond=(18,20,24),h=240,relief=False,k=.60):
    """ruban gravé des étiqueteuses à main : lettres embossées, blanchies par la frappe"""
    f=pol('mono',h*k); e=h*k*.66; W=int(len(txt)*e+h*.7); l=Image.new('L',(W,h),0); d=ImageDraw.Draw(l)
    hc=f.getbbox('0')[3]-f.getbbox('0')[1]; b=f.getbbox('€'); fe=pol('mono',h*k*hc/(b[3]-b[1])*1.18) # le signe € de cette police est petit : on le met à la hauteur des chiffres
    for i,c in enumerate(txt):
        if c=='€': x=h*.35+(i+.5)*e; q=d.textbbox((0,0),c,font=fe); d.text((x-(q[0]+q[2])/2,h*.50-(q[1]+q[3])/2),c,font=fe,fill=255,stroke_width=int(h*.010)); continue
        d.text((h*.35+(i+.5)*e,h*.50+(2 if i%3 else -2)),c,font=f,fill=255,anchor='mm',stroke_width=int(h*.016))
    a=np.asarray(l.filter(ImageFilter.GaussianBlur(h*.010)),np.float32)/255
    if relief: return Image.fromarray((np.asarray(l.filter(ImageFilter.GaussianBlur(h*.022)))).astype('uint8'))
    R=np.random.default_rng(len(txt)); n=np.asarray(Image.fromarray((R.random((40,int(40*W/h)))*255).astype('uint8')).resize((W,h),Image.BICUBIC),np.float32)/255; halo=np.asarray(l.filter(ImageFilter.GaussianBlur(h*.05)),np.float32)/255; c=np.array(fond,float)[None,None]*(1+.10*(n[...,None]-.5)); c=c+halo[...,None]*26; b=a*(.80+.28*n); c=c*(1-b[...,None])+np.array([246,246,242])*b[...,None]; return Image.fromarray(np.clip(c,0,255).astype('uint8'))
