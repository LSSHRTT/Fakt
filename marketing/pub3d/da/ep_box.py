"""Épisode 3 « La box » : le petit prix durait douze mois. C'était écrit, en gris, sur du gris.
POSE=bon python ep_box.py <sortie.png> [échelle] [échantillons]   (POSE : une des clés de SCENES, tout en bas)
Quatre moments, trois décors : la salle d'interrogatoire, la page grise vue de près, le salon du treizième mois.
Ce que l'app fait vraiment : pour une offre avec promo, elle affiche « Après 12 mois · X € par mois » avant de signer (app/lib/verdict.dart)."""
from ep_janvier import *
from fakto import _oval
ROSE=dict(accent='#d6338a',clair='#f27ab8')
BOX=dict(quoi='box',titre='BOX',graine=4,**ROSE,lignes=['Abonnement box','Wi-Fi « super rapide »','Location du boîtier','Fête des 12 mois (finie)'],montants=['••,•• €','••,•• €','••,•• €','+ 10,00 €'],total='40,00 €',barre='30,00 €',mot=None)
# ------------------------------------------------------------------ ses accessoires
def antenne(F,u,ang,pli,l=.44,parent=None):
    """antenne souple : ang = départ (degrés, 0 = droite), pli = de combien elle se courbe. Elle dit l'humeur de la box"""
    n=14; P=[V(F.P(u,.985,-.012))]; k=bpy.data.materials.get('antenne') or matiere('antenne','#191a20',.36,Coat_Weight=.4); b=bpy.data.materials.get('led_rose') or lueur('led_rose','#ff5fae',7.)
    for i in range(n): a=rad(ang)+rad(pli)*(i+.5)/n; P.append(P[-1]+V((math.sin(a),0,math.cos(a)))*l/n)
    for i,(q,r) in enumerate(((P[:6],.030),(P[4:],.021))): fil('antenne',q,r,k,F.o,res=4)
    s=tour('socle',[(0,.060),(.040,.058),(.050,.030),(.052,-.03),(0,-.03)],k,36,F.o,angle=60); s.location=P[0]; _oval('led',tuple(P[-1]),(.050,.050,.050),b,F.o,n=(36,24)); return P[-1]
def latex(nom,coul): m,A=neuve(nom); p=A('BsdfPrincipled',Base_Color=coul,Roughness=.20,Coat_Weight=.55,Coat_Roughness=.05); A.fin(A('MixShader',i0=.32,i1=p,i2=A('BsdfTranslucent',Color=lin(coul)))); return m
def ballon(loc,r=.34,coul='#ffcf3a',mou=0.,rot=(0,0,0),parent=None,graine=1):
    """ballon de baudruche : mou = 0 bien gonflé, 1 = le lendemain de la fête, tout fripé. Le noeud est à l'origine, le ballon monte vers +Z"""
    g=groupe('ballon',loc,0,parent); g.rotation_euler=rot; n,m=120,64; vs=[]; R=r*(1-.34*mou); G=random.Random(graine); ph=[G.random()*6 for _ in range(4)]
    for j in range(m+1):
        t=j/m; a=math.pi*t; q=R*math.sin(a)**(.86)*(1-.20*math.cos(a)*(1+mou)); z=R*1.22*(1-math.cos(a))*(1-.12*mou)
        for i in range(n): b=TAU*i/n; f=mou*((1-t)**1.6*.20*math.sin(11*b+ph[0])+.055*math.sin(5*b+ph[1]+4*t)+.045*math.sin(3*b+ph[2]-7*t)); vs.append((q*(1+f)*math.cos(b),q*(1+f)*math.sin(b),z+mou*.04*R*math.sin(2*b+ph[3])*math.sin(a)))
    mt=bpy.data.materials.get('latex'+coul) or latex('latex'+coul,coul); maille('ballon',vs,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m) for i in range(n)],mt,g); tour('noeud',[(.0,.02),(.018,.012),(.022,0),(.016,-.012),(.040,-.040),(.034,-.044),(0,-.02)],mt,28,g,angle=70); return g
def gonflable(nom,capsules,mat,H=.17,parent=None,pas=.016):
    """chiffre en ballon d'aluminium : capsules (x1,y1,x2,y2,r) gonflées, debout, face vers -Y"""
    from skimage.measure import marching_cubes
    C=np.array(capsules,float); r=C[:,4].max(); m=.06; x0,x1=(np.minimum(C[:,0],C[:,2])-C[:,4]).min()-m,(np.maximum(C[:,0],C[:,2])+C[:,4]).max()+m; z0,z1=(np.minimum(C[:,1],C[:,3])-C[:,4]).min()-m,(np.maximum(C[:,1],C[:,3])+C[:,4]).max()+m
    X,Z,Y=np.meshgrid(np.arange(x0,x1,pas),np.arange(z0,z1,pas),np.arange(-H-.04,H+.04,pas),indexing='ij'); D=None
    for ax,az,bx,bz,q in C:
        dx,dz=bx-ax,bz-az; t=np.clip(((X-ax)*dx+(Z-az)*dz)/max(dx*dx+dz*dz,1e-9),0,1); d=np.hypot(X-ax-t*dx,Z-az-t*dz)-q; h=np.clip(.5+.5*((D if D is not None else d)-d)/.05,0,1); D=d if D is None else D*(1-h)+d*h-.05*h*(1-h)
    v,f,_,_=marching_cubes((Y/H)**2+D/r,0.); return maille(nom,[(x0+a*pas,-H-.04+c*pas,z0+b*pas) for a,b,c in v],[tuple(int(i) for i in t) for t in f],mat,parent)
def alu(nom='alu',coul='#f2b53a'):
    m,A=neuve(nom); tc=A('TexCoord').outputs['Object']; n=A('TexNoise',Vector=A('Mapping',Vector=tc,Scale=(7.,7.,2.6)),Scale=1.5,Detail=3.); A.fin(A('BsdfPrincipled',Base_Color=coul,Metallic=.82,Roughness=.20,Emission_Color=coul,Emission_Strength=.10,Normal=A('Bump',Strength=.32,Distance=.05,Height=n.outputs[0]))); return m
class Box(Suspect):
    """la box : fêtarde pendant douze mois, deux antennes sur la tête, un ballon qui n'a plus la forme"""
    def __init__(s): super().__init__(**BOX); s.F=teintes()
    def pose(s,ant=((-20,-14),(20,14)),laisse=True,dx=0.,**k):
        F=super().pose(**k); s.G.location.x+=dx; T=[antenne(F,u,*a) for u,a in zip((.24,.76),ant)]; colle(F,8,s.F,7)
        if laisse: # le ballon fripé pend à son antenne droite
            p=T[1]; e=V((.93,-.40,.80)); fil('ficelle_ballon',[p,p+V((.12,-.06,.03)),p.lerp(e,.55)+V((.14,-.10,.02)),e],.0062,bpy.data.materials.get('ficelle_b') or matiere('ficelle_b','#f3ead6',.8),F.o,res=2); ballon(tuple(e),.31,'#ffcf3a',1.,(rad(170),rad(6),0),F.o)
        return F
def cable(loc,rz=0.,parent=None):
    """le câble réseau, enroulé : pièce à conviction"""
    g=groupe('cable',loc,rz,parent); j=matiere('cable','#e9e6dc',.42); P=[((.20+.012*math.sin(i*1.7))*math.cos(i*.55),(.20+.012*math.cos(i*1.3))*math.sin(i*.55),.022+.0052*i*.55) for i in range(36)]; fil('cable',P+[(.30,.16,.05),(.40,.02,.024),(.44,-.16,.022)],.020,j,g,res=3)
    q=bloc('fiche',(-.034,-.12,.006),(.034,0,.062),plastique_clair('fiche',.12,1.45),.006,g); q.location=(.445,-.16,0); [bloc('contact',(-.026+.0075*i,-.118,.050),(-.0225+.0075*i,-.075,.0635),matiere('contact','#e8b64a',.2,1.),0,g).__setattr__('location',(.445,-.16,0)) for i in range(8)]; return g
def boitier(loc,rz=0.,parent=None):
    """le boîtier Wi-Fi, posé debout, voyants allumés"""
    g=groupe('boitier',loc,rz,parent); b=plaque_plate('coque',.92,.60,.085,matiere('coque','#efeef2',.34,Coat_Weight=.3),0,g,.20,.040); b.rotation_euler=(rad(90),0,0); b.location=(0,-.10,.33); bloc('pied',(-.30,-.17,0),(.30,.17,.035),matiere('pied_b','#c9c8d0',.4),.012,g)
    for i,(c,f) in enumerate((('#ff5fae',9.),('#ff5fae',9.),('#ffb03a',9.),('#ff5fae',1.5))): o=_oval('voyant',(-.30+.10*i,-.104,.20),(.017,.008,.017),lueur(f'voyant{i}',c,f),g,n=(20,14))
    for r,l in((.055,.0),(.105,.0),(.155,.0)): fil('onde',[(.20+r*math.cos(q),-.104,.34+r*math.sin(q)) for q in np.linspace(rad(38),rad(142),12)],.0095,matiere('onde','#b9b7c6',.5),g,res=2)
    return g
# ------------------------------------------------------------------ la salle
def salle_box():
    L=decor('LA BOX','N° 003',False,(3,.70,-1.22,-12),False); T=teintes(); confettis(70,-1.4,1.4,-2.9,.36,T,graine=9); c=cable((-.30,-1.55,0),rad(215)); c.scale=(.72,)*3; return L
def interroge():
    p=os.environ.get('POSE','bon'); L=salle_box(); S=Box(); S.pose(**POSES[p]); L.rotation_euler=(0,rad(5),0); zoome(.10 if p=='bon' else .05); return .10
def loupe_vers(e,cam,dist,r,incline,mo,mb,bombe=.16):
    """place une loupe entre le point e et la caméra ; renvoie aussi le bout du manche"""
    e,cam=V(e),V(cam); d=(cam-e).normalized(); g=loupe(mo,mb,r,None,True,bombe); h=V((0,0,1)); h=(h-d*h.dot(d)).normalized(); X=(-d).cross(h).normalized(); M=Matrix((X,-d,h)).transposed().to_4x4(); M.translation=e+d*dist; g.matrix_world=M@Matrix.Rotation(rad(incline),4,'Y'); bpy.context.view_layer.update(); return g,g.matrix_world@V((0,0,-r*2.05))
def pris():
    """MyFakt arrive avec la plus grosse loupe de la série"""
    p=os.environ.get('POSE','quoi'); L=salle_box(); S=Box(); S.pose(**POSES[p]); assombrit(.46); b,h=scan(); b.location.z=.62; b.data.energy=62; h.data.energy=6; zoome(.10 if p=='quoi' else .02); L.rotation_euler=(0,rad(-5),0)
    if p=='loupe':
        for o in [o for o in bpy.data.objects if o.name.startswith('fakto') and o.parent is None]: efface(o)
        C=bpy.context.scene.camera; C.data.dof.aperture_fstop*=6; g,m=loupe_vers((-.24,.40,.99),C.location,.62,.47,36,matiere('laiton_loupe','#e6b552',.14,1.),matiere('manche','#4a2413',.3,Coat_Weight=.8,Coat_Roughness=.06),.10); k=.60; x,y=m.x-.12,m.y+.12
        q=lambda P:V(((P.x-x)/k,(P.y-y)/k,(P.z-.105*k)/k)); t=q(m); fakto((x,y,0),k,0,'enquete',bras=[[(-.36,-.04,.50),(-.46,-.10,.40),(-.42,-.20,.30)],[(.34,-.04,.52),tuple(V((.40,-.10,.54)).lerp(t,.55)),tuple(t)]],lampe=0,force=1.5,regard=(.7,.5)); point((x+.3,y-.2,.45),3.,'#22ff88',.2).visible_camera=False
    return .14
# ------------------------------------------------------------------ la page grise
GRIS,ENCRE=(150,153,158),(126,129,135)
def page(W=2000,H=2800):
    """les conditions, page 47 : gris sur gris"""
    im=Image.new('RGB',(W,H),GRIS); d=ImageDraw.Draw(im); m=int(W*.09); d.text((m,H*.040),'CONDITIONS',font=I.pol('noir',W*.060),fill=(92,95,102)); d.text((W-m,H*.052),'page 47 sur 62',font=I.pol('moyen',W*.026),fill=(104,107,114),anchor='ra'); d.line([m,H*.079,W-m,H*.079],fill=(112,115,121),width=5)
    T=('Le prix peut bouger. Il bouge souvent. Il ne prévient pas toujours. Merci de lire toutes les pages, y compris celle-ci, dans le calme et avec une bonne lumière. '*3).split(); y=H*.098; i=n=0; f=I.pol('fin',W*.0172)
    while y<H*.955:
        if n%9==0: d.text((m,y),f'Article {n//9+31}.',font=I.pol('gras',W*.0180),fill=(112,115,121)); y+=H*.0150
        l=''
        while f.getlength(l+T[i%len(T)])<W-2*m-10: l+=T[i%len(T)]+' '; i+=1
        d.text((m,y),l,font=f,fill=ENCRE); y+=H*.0112; n+=1
        if n%9==0: y+=H*.007
    return I._vieillir(im,3,plis=(1/3,2/3))
def grossie(T=1500):
    """ce qu'on voit dans la loupe : la petite ligne, énorme, toujours grise sur gris, bombée par le verre"""
    im=Image.new('RGB',(T,T),(150,153,158)); d=ImageDraw.Draw(im); e=(88,91,99)
    for y,t in((.10,'une bonne lumière. Article 47'),(.235,'bouge souvent. Il ne prévient'),(.80,'toujours. Merci de lire toutes'),(.925,'les pages, y compris')): d.text((T/2,T*y),t,font=I.pol('fin',T*.078),fill=(130,133,139),anchor='mm')
    d.text((T/2,T*.405),'Après 12 mois :',font=I.pol('gras',T*.098),fill=e,anchor='mm'); d.text((T/2,T*.560),'40 € par mois',font=I.pol('noir',T*.122),fill=e,anchor='mm'); d.text((T/2,T*.665),'(exemple)',font=I.pol('fin',T*.054),fill=(108,111,118),anchor='mm')
    a=np.asarray(im,np.float32); Y,X=np.mgrid[0:T,0:T]; u,v=(X/T-.5)*2,(Y/T-.5)*2; r=np.hypot(u,v); k=.90+.16*np.clip(r,0,1.2)**2.6; from scipy.ndimage import map_coordinates as mc
    return Image.fromarray(np.stack([mc(a[...,c],[(v*k/2+.5)*T,(u*k/2+.5)*T],order=1,mode='nearest') for c in range(3)],-1).clip(0,255).astype('uint8'))
def gros_plan():
    p=os.environ.get('POSE','petit'); L=decor('LA BOX','N° 003',False,(3,9,9,0),False)
    for o in [o for o in bpy.data.objects if o.parent is None and o.name.split('.')[0] in('fakto','dossier','cavalier','trombone','perdu')]: efface(o)
    T=teintes(); confettis(46,-1.5,1.5,-3.2,.3,T,graine=5); M=dict(accent=papier('accent',None,ROSE['clair'],froisse=.25),gant=papier('gant',None,'#ebe6da',froisse=.25,trans=.12))
    n=40; w,h=1.62,2.27; x0,y0=0.,-2.42; vs=[((i/n-.5)*w,j/n*h,.012+.030*abs(math.sin(math.pi*3*j/n))*(1-j/n*.3)+.05*max(0,(i/n-.82)/.18)**2*max(0,(.16-j/n)/.16)) for j in range(n+1) for i in range(n+1)]; g=groupe('page',(x0,y0,0),rad(1.2)); maille('page',vs,[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(n) for i in range(n)],papier('page_grise',page(),froisse=.45,trans=.05),g,uv=[(i/n,j/n) for j in range(n+1) for i in range(n+1)])
    if p=='petit': accordeon('bras_d',[(1.05,.55,.55),(1.12,-.45,.62),(.78,-1.32,.42),(.45,-1.72,.20)],M['accent'],larg=.20,amp=.036,pas=.062); main(Matrix.Translation((.41,-1.77,.165))@Euler((rad(-14),0,rad(146))).to_matrix().to_4x4(),'index',M['gant'],None,1.45)
    if p=='gris':
        c=V((-.02,-1.86,.40)); g=groupe('loupe_page',c); g.rotation_euler=(rad(-62),0,0); q=groupe('tourne',(0,0,0),0,g); q.rotation_euler=(0,rad(-157),0); R=.56; loupe(matiere('laiton_loupe','#e6b552',.14,1.),matiere('manche','#4a2413',.3,Coat_Weight=.8,Coat_Roughness=.06),R,q,False)
        m,A=neuve('lentille'); t=A.image(grossie(),Vector=A('TexCoord').outputs['UV']); A.fin(A('BsdfPrincipled',Base_Color=t.outputs[0],Roughness=.5,Coat_Weight=1.,Coat_Roughness=.02)); k,r_=64,14; vs=[(0,-.09*R*0-.010,0)]+[(R*.99*a/r_*math.cos(TAU*i/k),.09*(a/r_)**2-.055,R*.99*a/r_*math.sin(TAU*i/k)) for a in range(1,r_+1) for i in range(k)]; vs[0]=(0,-.055,0)
        fs=[(0,1+i,1+(i+1)%k) for i in range(k)]+[(1+a*k+i,1+(a+1)*k+i,1+(a+1)*k+(i+1)%k,1+a*k+(i+1)%k) for a in range(r_-1) for i in range(k)]; maille('lentille',vs,fs,m,g,uv=[(x/(2*R)+.5,z/(2*R)+.5) for x,_,z in vs])
        b=V((0,0,0)); bpy.context.view_layer.update(); b=q.matrix_world@V((0,0,-R*2.10)); accordeon('bras_g',[(1.10,1.30,.60),(1.12,.35,1.05),tuple(b+V((.10,.24,.14)))],M['accent'],larg=.20,amp=.036,pas=.062); main(Matrix.Translation(b+V((.03,.06,.07)))@Euler((rad(-10),0,rad(165))).to_matrix().to_4x4(),'poing',M['gant'],None,1.75)
    L.rotation_euler=(0,rad(3),0); assombrit(.55); aire((-1.6,-4.2,2.6),(0,-1.6,0),30,'#fff0de',1.4).visible_glossy=False; aire((2.2,-1.0,2.0),(0,-1.6,0),18,'#8fb0ff',1.)
    camera((0,-4.10,2.60),(0,-1.52,.04),52,(0,-1.86,.40) if p=='gris' else (0,-1.7,.03),.020); return .12
# ------------------------------------------------------------------ le salon du treizième mois
def cadeau(loc,w=1.42,p=1.10,h=.78,ouvert=1.,rz=0.):
    """gros paquet : papier bleu nuit à pois dorés, bolduc. ouvert = 0 : le couvercle se soulève à peine ; 1 : il a volé"""
    g=groupe('cadeau',loc,rz); im=Image.new('RGB',(900,600),(44,52,132)); d=ImageDraw.Draw(im); G=random.Random(2)
    for j in range(7):
        for i in range(10): x,y=45+i*94+(47 if j%2 else 0),45+j*88; r=17 if (i+j)%3 else 9; d.ellipse([x-r,y-r,x+r,y+r],fill=(255,205,84))
    m=papier('papier_cadeau',I._vieillir(im,2,plis=()),froisse=.22,trans=.05,rug=.36); ja=matiere('bolduc','#ffcf3a',.24,.25,Coat_Weight=.6); inte=papier('interieur',None,'#d8c9a8',froisse=.2)
    def boite(nom,a,b,z0,z1,par,ferme): # quatre côtés (et un dessus) en papier, avec de l'épaisseur
        P=[(-a,-b),(a,-b),(a,b),(-a,b)]; vs,fs,uv=[],[],[]
        for i in range(4): q,r=P[i],P[(i+1)%4]; l=math.dist(q,r); k=len(vs); vs+=[(*q,z0),(*r,z0),(*r,z1),(*q,z1)]; uv+=[(0,0),(l/1.3,0),(l/1.3,(z1-z0)/.86),(0,(z1-z0)/.86)]; fs.append((k,k+1,k+2,k+3))
        if ferme: k=len(vs); vs+=[(*q,z1) for q in P]; uv+=[(0,0),(a*2/1.3,0),(a*2/1.3,b*2/.86),(0,b*2/.86)]; fs.append((k,k+1,k+2,k+3))
        o=maille(nom,vs,fs,[m,inte],par,doux=False,uv=uv); modif(o,'WELD',merge_threshold=.0005); modif(o,'SOLIDIFY',thickness=.022,offset=-1,material_offset=1,material_offset_rim=0); modif(o,'BEVEL',width=.010,segments=2,limit_method='ANGLE',angle_limit=rad(40)); return o
    boite('caisse',w/2,p/2,.004,h,g,False); [bloc('ruban',a,b,ja,.003,g) for a,b in(((-.095,-p/2-.012,.004),(.095,-p/2+.004,h)),((-w/2-.012,-.095,.004),(-w/2+.004,.095,h)),((w/2-.004,-.095,.004),(w/2+.012,.095,h)))]
    c=groupe('couvercle',(0,0,h-.10),0,g); W,Q=w/2+.035,p/2+.035; boite('dessus',W,Q,0,.20,c,True); [bloc('ruban',a,b,ja,.003,c) for a,b in(((-.095,-Q-.010,0),(.095,Q+.010,.212)),((-W-.010,-.095,0),(W+.010,.095,.2115)))]
    for i in range(9): a=TAU*i/9; L=G.uniform(.26,.42); serpentin([(0,0,.21),(math.cos(a)*L*.45,math.sin(a)*L*.45,.21+L*.62),(math.cos(a)*L,math.sin(a)*L,.21+L*.30),(math.cos(a)*L*1.25,math.sin(a)*L*1.25,.215)],ja,.040,3,.034,c,phase=i)
    if ouvert>=1: c.location=(-1.30,.75,.46); c.rotation_euler=(rad(-20),rad(-68),rad(12))
    else: c.location=(0,.05,h-.10+.30*ouvert); c.rotation_euler=(rad(-13*ouvert),rad(3*ouvert),0)
    return g
def souvenir(loc,rz=0.):
    """« Le petit prix », encadré, avec son ruban noir : il n'est plus parmi nous"""
    im=Image.new('RGB',(900,1140),(246,240,226)); d=ImageDraw.Draw(im); d.text((450,205),'LE PETIT PRIX',font=I.pol('affiche',142),fill=(48,40,58),anchor='mm'); d.ellipse([165,320,735,890],fill=(255,207,58)); d.text((450,590),'30 €',font=I.pol('noir',206),fill=(48,40,58),anchor='mm'); d.arc([355,650,545,790],20,160,fill=(48,40,58),width=16); d.text((450,975),'parti après 12 mois',font=I.pol('feutre',92),fill=(48,40,58),anchor='mm'); d.text((450,1060),'(exemple)',font=I.pol('fin',40),fill=(120,112,124),anchor='mm')
    g=groupe('souvenir',loc,rz); q=groupe('penche',(0,0,0),0,g); q.rotation_euler=(rad(-11),0,0); w,h=.66,.84; b=photo('cadre_bois','dark_wood',.9,.4,.01,(.25,.55),vernis=.4); e=.055
    for a,c in(((-w/2-e,-.05,0),(w/2+e,.02,e)),((-w/2-e,-.05,h+e),(w/2+e,.02,h+2*e)),((-w/2-e,-.05,e),(-w/2,.02,h+e)),((w/2,-.05,e),(w/2+e,.02,h+e))): bloc('cadre',a,c,b,.010,q)
    maille('image',[(-w/2,-.010,e),(w/2,-.010,e),(w/2,-.010,h+e),(-w/2,-.010,h+e)],[(0,1,2,3)],papier('image_prix',im,froisse=.08,trans=.03),q,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); n=matiere('crepe','#0d0c10',.55,Coat_Weight=.2)
    o=maille('crepe',[(w/2-.26,-.062,h+2*e+.004),(w/2-.13,-.062,h+2*e+.004),(w/2+e+.004,-.062,h-.13),(w/2+e+.004,-.062,h-.26)],[(0,3,2,1)],n,q,doux=False); modif(o,'SOLIDIFY',thickness=.006); return g
def salon():
    neuf(); ciel('lebombo',.10,'#c79bff'); mur=2.5; bloc('mur',(-7,mur,-3),(7,mur+.2,8),photo('mur_salon','beige_wall_001',.35,.5,.02,(.55,.95),teinte=lin('#7d4aa8')),0); bois=photo('buffet','dark_wood',.34,.5,.015,(.18,.48),vernis=.30,val=1.35); bloc('buffet',(-7,-3.4,-.16),(7,mur-.06,0),bois,.03); bloc('chant',(-7,-3.36,-.75),(7,-3.2,-.16),bois,.01)
    T=teintes(); confettis(260,-2.2,2.2,-3.1,1.9,T,graine=6); boitier((-1.12,.20,0),rad(14)); souvenir((1.12,.12,0),rad(-13)); bougie_led((.74,-.62,0),.85,force=30.); bougie_led((1.52,-.55,0),.70,force=30.)
    A_=alu(); a=gonflable('un',[(0,-.44,0,.42,.145),(0,.42,-.20,.24,.110)],A_); a.location=(-1.22,1.45,2.12); a.rotation_euler=(0,rad(-7),rad(10)); b=gonflable('trois',[(-.20,.42,.06,.44,.125),(.06,.44,.17,.26,.125),(.17,.26,.02,.03,.120),(.02,.03,.20,-.20,.125),(.20,-.20,.06,-.42,.125),(.06,-.42,-.22,-.40,.125)],A_); b.location=(1.24,1.45,2.12); b.rotation_euler=(0,rad(6),rad(-10))
    f=matiere('ficelle_or','#f3ead6',.8); [fil('ficelle',[(x,1.45,1.54),(x*1.05,1.47,.9),(x*.98,1.45,0)],.007,f) for x in(-1.22,1.24)]
    for x,y,z,r,c,i in((-1.52,1.95,3.05,.36,'#ff5d8f',2),(1.58,2.0,3.12,.38,'#ff8a2a',3),(-.98,2.1,3.62,.33,'#7c5cff',4),(1.02,2.1,3.70,.31,'#ffcf3a',5)): ballon((x,y,z),r,c,0.,(rad(4*(-1)**i),rad(7*(-1)**i),0),None,i); fil('ficelle',[(x,y,z-.02),(x*.95,y,z-1.1),(x*.98,y,z-2.4)],.006,f)
    guirlande_led([(-3.0,2.42,3.9),(-1.6,2.38,3.1),(-.3,2.38,3.75),(.9,2.40,3.05),(2.2,2.38,3.7),(3.2,2.4,3.1)],26,'#ffc46b',30.,.7)
    # le secret du décor : il est déjà là, caché derrière la plante
    fakto((-1.50,1.55,0),.62,rad(16),'enquete',lampe=0,force=.7,regard=(.8,.1)); importe('potted_plant_04',(-1.86,1.10,0),rad(30),1.25)
    aire((-3.2,-2.6,3.6),(0,0,1.2),205,'#ffd9b0',1.4); aire((3.2,-1.4,2.6),(0,0,1.1),105,'#ff9fd0',1.2); aire((0,-4.6,1.8),(0,0,1.2),58,'#fff0e0',1.4).visible_glossy=False; aire((2.6,1.9,4.4),(0,.2,1.4),120,'#b59cff',1.0); aire((0,1.6,.9),(0,mur,2.4),52,'#ff9a5e',1.2); aire((0,-5.2,4.6),(0,1.4,2.0),70,'#ffe9c8',3.0,1.2); return T
def treizieme():
    p=os.environ.get('POSE','paquet'); T=salon()
    if p=='paquet':
        cadeau((0,.05,0),ouvert=1.-.001); E=yeux_mats(ROSE['clair']); bloc('noir_dedans',(-.62,-.40,.62),(.62,.45,.80),matiere('noir_dedans','#050409',1.),0)
        for x,r in((-.17,.150),(.17,.138)): oeil(Matrix.Translation((x,-.44,.845))@Euler((rad(84),0,0)).to_matrix().to_4x4(),r,(.0,.05),.18,E,pupille=.40)
        for x in(-1,1): P=[(x*.36,-.52,.84),(x*.42,-.66,.86),(x*.52,-.74,.98),(x*.60,-.74,1.12)]; fil('antenne',P,.020,matiere('antenne','#191a20',.36),res=3); _oval('led',P[-1],(.045,)*3,lueur('led_rose','#ff5fae',7.),None,n=(28,20))
    else:
        cadeau((0,.05,0),ouvert=1.); S=Box(); F=S.pose(laisse=False,**POSES[p]); k=.86; S.G.scale=(k,)*3; S.G.location=(.02,.02,1.16); S.G.rotation_euler=(0,rad(4),rad(-3)); z=1.16+(-.30)*k
        accordeon('ressort',[(0,.10,.10),(-.05,.10,.45),(.05,.10,z*.80),(.03,.08,z+.16)],papier('ressort',None,ROSE['accent'],froisse=.2),larg=.62,amp=.085,pas=.115)
        Pluie(320,T,(-1.7,1.7),(-2.2,1.6),(.4,3.9),5,.026).pose(.45); [serpentin([(x*.3,-.1,1.0),(x*.7,-.45,2.0),(x*1.1,-.7,1.7),(x*1.25,-.8,1.1)],T[i],.060,6,.040) for i,x in enumerate((-1.15,1.15))]
        im=I.etiquette('40 €',fond=(240,232,214),encre=(176,32,40)); q=maille('prix',[(-.30,0,-.35),(.30,0,-.35),(.30,0,0),(-.30,0,0)],[(0,1,2,3)],papier('prix',im,froisse=.12,trans=.05),None,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); modif(q,'SOLIDIFY',thickness=.008); q.location=(.95,-.42,1.58); q.rotation_euler=(rad(6),rad(-8),rad(-8)); fil('ficelle_prix',[(.83,-.32,2.06),(.88,-.40,1.82),(.95,-.42,1.56)],.007,matiere('ficelle_p','#f3ead6',.8))
    camera((0,-6.5,1.72),(0,0,1.34),41,(0,-.35,1.2),.026); return .20
POSES=dict(bon=dict(yeux=(-.30,.10),paup=.14,sourcils=(22,-20,.0),bouche='e',mains='mi',corps=(.03,2,.06),goutte_=.35,pupille=.42,ant=((-14,-70),(14,80))),
    prix=dict(yeux=(.0,.12),paup=.08,sourcils=(17,-15,.0),bouche='a',mains='epaules',corps=(-.03,-3,.10),goutte_=.5,pupille=.42,ant=((-24,-34),(24,40))),
    ecrit=dict(yeux=(.0,.10),paup=.0,sourcils=(-15,15,-.010),bouche='cri',mains=['joues','index'],corps=(.03,3,.16),pupille=.36,grand=1.06,ant=((-7,3),(7,-3))),
    surprise=dict(yeux=(.0,.05),paup=.0,sourcils=(10,-10,.016),bouche='rire',mains='levees',corps=(.0,0,.04),pupille=.46,grand=1.05,ant=((-30,-12),(30,12))),
    quoi=dict(yeux=(-.05,.10),paup=0.,sourcils=(22,-22,.014),bouche='o',mains=['joues','joues'],corps=(.0,2,.02),goutte_=.3,pupille=.27,grand=1.12,ant=((-3,0),(3,0))),
    loupe=dict(yeux=(-.18,-.05),paup=0.,sourcils=(24,-24,.016),bouche='cri',mains=['levees','levees'],corps=(.05,-3,-.04),goutte_=.6,pupille=.25,grand=1.10,ant=((-38,40),(38,-40))))
SCENES=dict(bon=interroge,prix=interroge,ecrit=interroge,petit=gros_plan,gris=gros_plan,paquet=treizieme,surprise=treizieme,quoi=pris,loupe=pris)
if __name__=='__main__': e=SCENES[os.environ.get('POSE','bon')](); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=e,zone=tuple(map(float,Z.split(','))) if Z else None)
