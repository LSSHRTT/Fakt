"""Accessoires et décors de « La vie secrète de tes factures »."""
from atelier import *
from PIL import Image,ImageDraw,ImageFilter
from pieces_bocal import BOCAL
def bocal(loc=(0,0,0),texte='vacances',rz=0.,pieces=True,etiq=True,parent=None):
    """bocal en verre, tas de vraies pièces, étiquette écrite au feutre"""
    g=groupe('bocal',loc,rz,parent); tour('verre',BOCAL,verre('verre_bocal','#eef7f4',0.,1.47,.95),128,g,angle=60)
    if pieces:
        r=[I.relief_piece(graine=i) for i in(1,4)]; M=[metal_piece('or','#e2ab42',r[0]),metal_piece('cuivre','#c46a38',r[1],.28),metal_piece('argent','#c9c6bd',r[0],.2)]; me=[]
        for m in M: p=piece(m,parent=g); me.append(p.data); bpy.data.objects.remove(p)
        G=random.Random(3)
        for i,(x,y,z,a,b,c,d) in enumerate(json.load(open(f'{ICI}/pieces_bocal.json'))): o=lien(bpy.data.objects.new('piece',me[G.choices((0,1,2),(6,5,2))[0]]),g); o.location=(x,y,z); o.rotation_mode='QUATERNION'; o.rotation_quaternion=(a,b,c,d)
        g['or'],g['cuivre']=me[0].name,me[1].name
    if etiq:
        n,h0,h1,a=40,.27,.66,rad(43); vs=[(.5035*math.sin(t),-.5035*math.cos(t),z) for z in(h0,h1) for t in np.linspace(-a,a,n)]; o=maille('etiquette',vs,[(i,i+1,n+i+1,n+i) for i in range(n-1)],papier('etiquette',_etq(texte),froisse=.35,trans=.05),g,uv=[(i/(n-1),k) for k in(0,1) for i in range(n)]); modif(o,'SOLIDIFY',thickness=.004,offset=1)
    return g
def _etq(t):
    W,H=1100,570; im=Image.new('RGB',(W,H),(250,244,228)); d=ImageDraw.Draw(im); c=(176,44,40); d.rounded_rectangle([26,26,W-26,H-26],38,outline=c,width=9); d.rounded_rectangle([46,46,W-46,H-46],26,outline=c,width=3)
    s=H*.62
    while I.pol('feutre',s).getlength(t)>W*.80: s*=.97
    d.text((W/2,H*.52),t,font=I.pol('feutre',s),fill=(32,38,70),anchor='mm'); return I._vieillir(im,5,plis=(),jauni=.25)
def liege(loc,r=.36,h=.16,rot=(0,0,0),parent=None):
    m,A=neuve('liege'); tc=A('TexCoord'); v=A('TexVoronoi',Vector=tc.outputs['Object'],Scale=26.); n=A('TexNoise',Vector=tc.outputs['Object'],Scale=18.,Detail=8.); c=A.rampe(n.outputs[0],(.32,'#7a4e2a'),(.5,'#c08d58'),(.7,'#dcb07c')); A.fin(A('BsdfPrincipled',Base_Color=A.mele(A.plage(v.outputs[0],.0,.25,.65,0).outputs[0],c.outputs[0],lin('#5a371c')),Roughness=.85,Normal=A('Bump',Strength=.5,Distance=.01,Height=A.calc('ADD',n.outputs[0],A.calc('MULTIPLY',v.outputs[0],.6)))))
    o=tour('liege',[(0,h),(r*.94,h),(r,h-.02),(r*.93,.02),(r*.88,0),(0,0)],m,72,parent,angle=50); o.location=loc; o.rotation_euler=rot; return o
def horloge(loc,txt='02:47',coul=(255,120,40),rz=0.,k=1.,force=5.,parent=None):
    """petite horloge à chiffres lumineux : elle dit qu'on est en pleine nuit"""
    W,H=900,380; im=Image.new('RGB',(W,H),(3,2,2)); d=ImageDraw.Draw(im); SEG={'0':'abcdef','1':'bc','2':'abged','3':'abgcd','4':'fgbc','5':'afgcd','6':'afgedc','7':'abc','8':'abcdefg','9':'abcdfg'}
    def seg(x,y,w,h,s,on): e=26; q={'a':(x,y,x+w,y),'g':(x,y+h/2,x+w,y+h/2),'d':(x,y+h,x+w,y+h),'f':(x,y,x,y+h/2),'b':(x+w,y,x+w,y+h/2),'e':(x,y+h/2,x,y+h),'c':(x+w,y+h/2,x+w,y+h)}[s]; ax,ay,bx,by=q; v=ax==bx; z=e*.62; ax,ay,bx,by=(ax,ay+z,bx,by-z) if v else (ax+z,ay,bx-z,by); p=[(ax,ay),(ax+e/2,ay+e/2),(bx+e/2,by-e/2),(bx,by),(bx-e/2,by-e/2),(ax-e/2,ay+e/2)] if v else [(ax,ay),(ax+e/2,ay-e/2),(bx-e/2,by-e/2),(bx,by),(bx-e/2,by+e/2),(ax+e/2,ay+e/2)]; d.polygon(p,fill=coul if on else tuple(int(c*.045) for c in coul))
    x=95
    for ch in txt:
        if ch==':': [d.ellipse([x+8,y-15,x+38,y+15],fill=coul) for y in(145,235)]; x+=78; continue
        for s in 'abcdefg': seg(x,85,118,210,s,s in SEG[ch])
        x+=172
    g=groupe('horloge',loc,rz,parent); w,h,p=.92*k,.42*k,.34*k; b=maille('boitier',[(x*w/2,y*p/2,z*h) for x in(-1,1) for y in(-1,1) for z in(0,1)],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],matiere('boitier','#15161a',.35,Coat_Weight=.5),g); modif(b,'BEVEL',width=.05*k,segments=5)
    m,A=neuve('chiffres'); t=A.image(im,Vector=A('TexCoord').outputs['UV']); A.fin(A('BsdfPrincipled',Base_Color='#050505',Roughness=.08,Emission_Color=t.outputs[0],Emission_Strength=force)); maille('ecran',[(x*w*.44,-p/2-.002,h*z) for z in(.12,.88) for x in(-1,1)],[(0,1,3,2)],m,g,uv=[(0,0),(1,0),(0,1),(1,1)]); return g
def ciel_nuit(W=900,H=1300,lune=(.52,.70),graine=2):
    """la nuit derrière la fenêtre : lune, brume, toits et quelques fenêtres allumées"""
    G=random.Random(graine); y=np.linspace(0,1,H)[:,None,None]; a=np.array([10,20,48])*(1-y)+np.array([58,92,150])*y; a=np.repeat(a,W,1).astype(np.float32); Y,X=np.mgrid[0:H,0:W]; d=np.hypot(X-W*lune[0],Y-H*(1-lune[1])); a+=np.exp(-(d/(W*.30))**2)[...,None]*np.array([80,110,150])+np.exp(-(d/(W*.10))**2)[...,None]*np.array([90,110,130]); im=Image.fromarray(np.clip(a,0,255).astype('uint8')); e=ImageDraw.Draw(im); r=W*.062; e.ellipse([W*lune[0]-r,H*(1-lune[1])-r,W*lune[0]+r,H*(1-lune[1])+r],fill=(255,252,238)); x=-40
    while x<W: w=G.randint(90,190); h=G.randint(150,330); c=(9,13,28); e.rectangle([x,H-h,x+w,H],fill=c); e.polygon([(x-14,H-h),(x+w/2,H-h-G.randint(40,90)),(x+w+14,H-h)],fill=c); [e.rectangle([x+q,H-h+k,x+q+20,H-h+k+28],fill=G.choice([(255,190,96),(255,214,140),(14,20,40),(14,20,40),(14,20,40)])) for q in range(20,w-26,44) for k in range(26,h-34,60)]; x+=w+G.randint(-6,20)
    return im
def carreaux(x0,x1,z0,z1,y,mat,pas=1.,joint=.05,graine=1,parent=None,ep=.10,angle=1.5):
    """carreaux posés un par un, chacun très légèrement de travers : la lune s'y accroche"""
    G=random.Random(graine); p=(pas-joint)/2; b=maille('carreau',[(x*p,y_*ep/2,z*p) for x in(-1,1) for y_ in(-1,1) for z in(-1,1)],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],mat,parent); modif(b,'BEVEL',width=.022,segments=3); bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(b.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(b); me.shade_smooth(); me.set_sharp_from_angle(angle=rad(50))
    for i in range(int(round((x1-x0)/pas))):
        for j in range(int(round((z1-z0)/pas))): o=lien(bpy.data.objects.new('carreau',me),parent); o.location=(x0+(i+.5)*pas,y+G.uniform(-.006,.006),z0+(j+.5)*pas); o.rotation_euler=(rad(G.uniform(-angle,angle)),rad(G.uniform(-.35,.35)),rad(G.uniform(-angle,angle)))
def email(nom,couleur,var=.22):
    m,A=neuve(nom); oi=A('ObjectInfo'); tc=A('TexCoord'); n=A('TexNoise',Vector=tc.outputs['Object'],Scale=2.2,Detail=5.); c=A('HueSaturation',Color=couleur,Value=A.plage(oi.outputs['Random'],0,1,1-var,1+var*.5).outputs[0],Saturation=A.plage(oi.outputs['Random'],0,1,.75,1.2).outputs[0]); A.fin(A('BsdfPrincipled',Base_Color=c,Roughness=A.plage(n,.3,.7,.07,.20),Specular_IOR_Level=.6,Normal=A('Bump',Strength=.35,Distance=.03,Height=n.outputs[0]))); return m
def bloc(nom,a,b,mat,biseau=.01,parent=None):
    o=maille(nom,[(x,y,z) for x in(a[0],b[0]) for y in(a[1],b[1]) for z in(a[2],b[2])],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],mat,parent,doux=False); biseau and modif(o,'BEVEL',width=biseau,segments=3); return o
def miettes(n,x0,x1,y0,y1,mat,t=(.006,.02),graine=1,z=0.):
    G=random.Random(graine); B=bmesh.new()
    for _ in range(n):
        r=G.uniform(*t)*(G.random()**.6+.25); M=Matrix.Translation((G.uniform(x0,x1),G.uniform(y0,y1),z+r*.5))@Euler((G.random()*6,G.random()*6,G.random()*6)).to_matrix().to_4x4()@Matrix.Diagonal((r,r*G.uniform(.5,1),r*G.uniform(.5,1),1)); q=bmesh.ops.create_icosphere(B,subdivisions=1,radius=1,matrix=M)
        for v in q['verts']: v.co+=V((G.uniform(-1,1),G.uniform(-1,1),G.uniform(-1,1)))*r*.28
    me=bpy.data.meshes.new('miettes'); B.to_mesh(me); B.free(); me.materials.append(mat); return lien(bpy.data.objects.new('miettes',me))
def cuisine(mur=4.0,fen=(-2.55,-.35,2.05,6.4),lune=2.4,nuit=None):
    """plan de travail en bois, crédence en carreaux émaillés, fenêtre ouverte sur la nuit, étagère"""
    bois=photo('plan','kitchen_wood',.36,.55,.02,(.28,.62),vernis=.25,val=.85); bloc('plan',(-12,-9,-.4),(12,mur,0),bois,.03); platre=photo('platre','painted_plaster_wall',.16,.5,.03,(.6,.95),teinte=lin('#8fa3bd')); x0,x1,z0,z1=fen; T=.35; H=9.
    for n,a,b in(('g',(-12,mur,0),(x0,mur+T,H)),('d',(x1,mur,0),(12,mur+T,H)),('b',(x0,mur,0),(x1,mur+T,z0)),('h',(x0,mur,z1),(x1,mur+T,H))): bloc('mur_'+n,a,b,platre,0)
    ce=email('email','#e9e6da'); jt=matiere('joint','#6d6a63',.9); [bloc('joint',(a,mur-.035,0),(b,mur+.01,c),jt,0) for a,b,c in((-7,x0,3.),(x0,x1,2.),(x1,7,3.))]
    pas=(x1-x0)/2 if False else .5; carreaux(-7,7,0,2.,mur-.06,ce,pas); carreaux(-7,x0+.05,2.,3.,mur-.06,ce,pas,graine=2); carreaux(math.ceil(x1*2)/2,7,2.,3.,mur-.06,ce,pas,graine=3)
    pb=matiere('peinture','#d8dde2',.35,Coat_Weight=.2); e=.13
    for a,b in(((x0,z0),(x1,z0+e)),((x0,z1-e),(x1,z1)),((x0,z0),(x0+e,z1)),((x1-e,z0),(x1,z1)),(((x0+x1)/2-.055,z0),((x0+x1)/2+.055,z1)),((x0,(z0*.45+z1*.55)-.045),(x1,(z0*.45+z1*.55)+.045))): bloc('cadre',(a[0],mur+.08,a[1]),(b[0],mur+.22,b[1]),pb,.015)
    bloc('appui',(x0-.12,mur-.30,z0-.09),(x1+.12,mur+.1,z0),pb,.02); im=nuit or ciel_nuit(); m,A=neuve('nuit'); A.fin(A('Emission',Color=A.image(im,Vector=A('TexCoord').outputs['UV']).outputs[0],Strength=lune*.75)); o=maille('nuit',[(x0-.9,mur+1.6,z0-1.),(x1+.9,mur+1.6,z0-1.),(x0-.9,mur+1.6,z1+.4),(x1+.9,mur+1.6,z1+.4)],[(0,1,3,2)],m,uv=[(0,0),(1,0),(0,1),(1,1)]); o.visible_shadow=False
def farine(x0,x1,y0,y1,pas=(),z=.0025,graine=1,force=1.,n=1400,taille=(.27,.20)):
    """un voile de farine sur le bois, avec les traces de pas des pinces à dessin. pas : (x, y, angle en degrés)"""
    from scipy.ndimage import gaussian_filter as flou
    G=np.random.default_rng(graine); W,H=n,int(n*(y1-y0)/(x1-x0)); k=W/(x1-x0); Y,X=np.mgrid[0:H,0:W]; b=sum(np.asarray(Image.fromarray((G.random((q,int(q*W/H)+1))*255).astype('uint8')).resize((W,H),Image.BICUBIC),np.float32)/255*a for q,a in((5,.5),(13,.28),(40,.14),(160,.08))); e=np.hypot((X/W-.5)*2,(Y/H-.5)*2); m=np.clip((b-.16-.42*e**2.2)*3.6,0,1); grain=G.random((H,W)); m=np.clip(m*(.72+.5*grain),0,1)
    t=Image.new('L',(W,H),0); d=ImageDraw.Draw(t)
    for x,y,a in pas:
        c,s=math.cos(rad(a)),math.sin(rad(a)); q=[((x+u*taille[0]/2*c-v*taille[1]/2*s-x0)*k,H-(y+u*taille[0]/2*s+v*taille[1]/2*c-y0)*k) for u,v in((-1,-1),(1,-1),(1,1),(-1,1))]; d.polygon(q,fill=255)
    t=np.asarray(t,np.float32)/255; dou=flou(t,k*.010); bord=np.clip(flou(t,k*.022)-t*.9,0,1); m=np.clip(m*(1-dou*.97)+bord*.9*(m>.02)*b,0,1)*force; im=Image.fromarray((m*255).astype('uint8')); f,A=neuve('farine'); i=A.image(im,'Non-Color',Vector=A('TexCoord').outputs['UV']); p=A('BsdfPrincipled',Base_Color='#f3efe6',Roughness=.95,Normal=A('Bump',Strength=.8,Distance=.02,Height=i.outputs[0])); A.fin(A('MixShader',i0=i.outputs[0],i1=A('BsdfTransparent'),i2=p))
    return maille('farine',[(x0,y0,z),(x1,y0,z),(x0,y1,z),(x1,y1,z)],[(0,1,3,2)],f,uv=[(0,0),(1,0),(0,1),(1,1)])
def mouton(loc,r=.16,n=420,graine=1,coul='#8d8a86',yeux=None,mats=None,parent=None,ep=.0016):
    """mouton de poussière : des centaines de fibres emmêlées. Avec des yeux, c'est un animal de compagnie."""
    G=np.random.default_rng(graine); c=bpy.data.curves.new('mouton','CURVE'); c.dimensions='3D'; c.bevel_depth=ep; c.bevel_resolution=0; k=26
    for i in range(n):
        p=G.normal(0,1,3); p*=r*.80*G.random()**.33/np.linalg.norm(p); d=G.normal(0,1,3); q=[]
        for j in range(k):
            d+=G.normal(0,.62,3)-p/r*.55; d/=np.linalg.norm(d); p=p+d*r*.125; l=np.linalg.norm(p); lim=r*(1.0 if i%9 else 1.35); p=p*(lim/l) if l>lim else p; q.append(p*[1,1,.80])
        q=np.array(q); s=c.splines.new('POLY'); s.points.add(k-1); s.points.foreach_set('co',np.c_[q,np.ones(k)].ravel()); s.use_smooth=True
    m,A=neuve('poussiere'); A.fin(A('BsdfPrincipled',Base_Color=coul,Roughness=1.,Sheen_Weight=1.)); c.materials.append(m); g=groupe('mouton',(loc[0],loc[1],loc[2]+r*.72),0,parent); o=lien(bpy.data.objects.new('mouton',c),g); return g
def pop_corn(loc,r=.085,graine=1,parent=None):
    """grain de pop-corn : bulles serrées, coeur caramel"""
    G=random.Random(graine); B=bmesh.new()
    for i in range(11): a,b=G.uniform(0,TAU),G.uniform(-.7,1); q=r*G.uniform(.38,.62); d=V((math.cos(a)*math.cos(b),math.sin(a)*math.cos(b),math.sin(b)))*r*G.uniform(.45,.8); bmesh.ops.create_icosphere(B,subdivisions=3,radius=q,matrix=Matrix.Translation(d))
    me=bpy.data.meshes.new('pop'); B.to_mesh(me); B.free(); o=lien(bpy.data.objects.new('pop',me),parent); modif(o,'REMESH',mode='VOXEL',voxel_size=r*.075,use_smooth_shade=True); modif(o,'SMOOTH',factor=.6,iterations=5); t=bpy.data.textures.new('b','CLOUDS'); t.noise_scale=r*.55; modif(o,'DISPLACE',texture=t,strength=r*.16,mid_level=.5)
    m,A=neuve('popcorn'); g=A('VectorMath',_operation='LENGTH',i0=A('TexCoord').outputs['Object']); c=A.rampe(A.plage(g.outputs['Value'],r*.45,r*1.0).outputs[0],(.0,'#b5701f'),(.35,'#ecc070'),(.7,'#fbf0d2')); A.fin(A('BsdfPrincipled',Base_Color=c.outputs[0],Roughness=.55,Subsurface_Weight=.35,Subsurface_Radius=(1,.6,.3),Subsurface_Scale=.03)); o.data.materials.append(m); o.location=(loc[0],loc[1],loc[2]+r*.75); o.rotation_euler=(G.random()*6,G.random()*6,G.random()*6); return o
def poussieres(n,a,b,mat,t=(.0025,.007),graine=1):
    """grains de poussière en suspension dans la lumière"""
    G=random.Random(graine); B=bmesh.new()
    for _ in range(n): bmesh.ops.create_icosphere(B,subdivisions=1,radius=G.uniform(*t)*(1 if G.random()<.93 else 1.8),matrix=Matrix.Translation([G.uniform(p,q) for p,q in zip(a,b)]))
    me=bpy.data.meshes.new('grains'); B.to_mesh(me); B.free(); me.shade_smooth(); me.materials.append(mat); o=lien(bpy.data.objects.new('grains',me)); o.visible_shadow=False; return o
def bougie_led(loc,k=1.,parent=None,force=9.):
    """petite bougie à pile, celle qu'on retrouve toujours sous un meuble"""
    g=groupe('bougie',loc,0,parent); g.scale=(k,)*3; m,A=neuve('cire'); A.fin(A('BsdfPrincipled',Base_Color='#f5e9cf',Roughness=.45,Subsurface_Weight=.8,Subsurface_Radius=(1,.55,.25),Subsurface_Scale=.10,Emission_Color='#ff9a3c',Emission_Strength=.22)); tour('corps',[(0,.13),(.10,.125),(.165,.155),(.183,.165),(.19,.15),(.19,.01),(.18,0),(0,0)],m,64,g,angle=60)
    f=tour('flamme',[(0,.30),(.012,.275),(.028,.23),(.036,.19),(.030,.15),(.018,.125),(0,.12)],lueur('flamme','#ffb04a',26.),40,g); l=point((0,0,.24),force,'#ffa04a',.035); l.parent=g; l.visible_camera=False; return g
def _contour(w,h,r,n=10):
    P=[]
    for cx,cy,a in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)): P+=[(cx+r*math.cos(rad(a+90*i/n)),cy+r*math.sin(rad(a+90*i/n))) for i in range(n+1)]
    return P
def plaque_plate(nom,w,h,r,mat,z=0.,parent=None,ep=0.,biseau=0.):
    P=_contour(w,h,r); o=maille(nom,[(x,y,z) for x,y in P],[tuple(range(len(P)))],mat,parent,doux=False,uv=[(x/w+.5,y/h+.5) for x,y in P])
    if ep: modif(o,'SOLIDIFY',thickness=ep,offset=-1)
    if biseau: modif(o,'BEVEL',width=biseau,segments=5,limit_method='ANGLE',angle_limit=rad(50)); o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=rad(50))
    return o
def iphone(ecran,L=.72,force=1.3,parent=None,teinte='#b9b2a6'):
    """iPhone : cadre en titane, bords très fins, vrai écran de l'app. Repère : face vers +Z, haut vers +Y."""
    g=groupe('iphone',parent=parent); H=L*2.085; e=L*.116; r=L*.175; ti=matiere('titane',teinte,.28,1.); plaque_plate('cadre',L,H,r,ti,e/2,g,e,e*.30); plaque_plate('dos',L*.975,H*.985,r*.95,matiere('dos','#8f877c',.42,.2,Coat_Weight=.6),-e/2-.0006,g).rotation_euler=(0,0,0); v=matiere('verre_tel','#030303',.05,Coat_Weight=1.,Coat_Roughness=.02); plaque_plate('verre',L*.972,H*.986,r*.93,v,e/2+.0008,g)
    m,A=neuve('ecran'); t=A.image(ecran,Vector=A('TexCoord').outputs['UV']); A.fin(A('BsdfPrincipled',Base_Color='#000000',Roughness=.06,Specular_IOR_Level=.5,Emission_Color=t.outputs[0],Emission_Strength=force)); o=plaque_plate('ecran',L*.930,H*.965,r*.86,m,e/2+.0016,g)
    for x,y,h in((-1,.315,.10),(-1,.235,.175),(-1,.135,.175),(1,.2,.27)): b=bloc('bouton',(x*L/2-.006,H*y-h*L/2,-e*.16),(x*L/2+.006,H*y+h*L/2,e*.16),ti,.004,g)
    g['H'],g['e']=H,e; return g
def ecran_logo():
    """l'écran d'accueil de l'app : le ticket de verre et le nom"""
    R=os.path.join(ICI,'..','..','..','app','assets'); W,H=786,1704; im=Image.new('RGB',(W,H),(0,0,0)); Y,X=np.mgrid[0:H,0:W]; d=np.hypot((X-W/2)/W,(Y-H*.42)/W); a=np.exp(-(d/.62)**2)[...,None]*np.array([4,74,40]); im=Image.fromarray(np.clip(a,0,255).astype('uint8')).convert('RGBA'); l=Image.open(f'{R}/icon/logo_mark.png').convert('RGBA').resize((640,640),Image.LANCZOS); im.alpha_composite(l,((W-640)//2,int(H*.42)-320)); q=ImageDraw.Draw(im); f=ImageFont_sora(112); q.text((W/2,H*.655),'MyFakt',font=f,fill=(255,255,255,255),anchor='mm'); q.rounded_rectangle([W/2-126,22,W/2+126,96],37,fill=(0,0,0,255)); q.rounded_rectangle([W/2-135,H-24,W/2+135,H-14],5,fill=(255,255,255,220)); return im.convert('RGB')
def ImageFont_sora(t,gras=700):
    from PIL import ImageFont
    f=ImageFont.truetype(os.path.join(ICI,'..','..','..','app','assets','fonts','Sora.ttf'),int(t))
    try: f.set_variation_by_axes([gras])
    except Exception: pass
    return f
def plaque_emaillee(loc,w=2.7,h=1.5,parent=None):
    """la signature de fin : une plaque émaillée comme au coin des rues, vert MyFakt, lettres en relief, petits éclats"""
    from scipy.ndimage import gaussian_filter as flou
    W,H=2160,int(2160*h/w); im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im); b=int(W*.026); d.rounded_rectangle([b,b,W-b,H-b],int(W*.045),outline=255,width=int(W*.012)); f=ImageFont_sora(W*.222,800); d.text((W/2,H*.40),'MyFakt',font=f,fill=255,anchor='mm'); f2=ImageFont_sora(W*.0585,600); d.text((W/2,H*.735),'gratuit sur l’App Store',font=f2,fill=255,anchor='mm'); lettres=np.asarray(im,np.float32)/255
    G=np.random.default_rng(3); bord=np.ones((H,W),np.float32); n=np.asarray(Image.fromarray((G.random((60,100))*255).astype('uint8')).resize((W,H),Image.BICUBIC),np.float32)/255; Y,X=np.mgrid[0:H,0:W]; e=np.minimum(np.minimum(X,W-X),np.minimum(Y,H-Y))/W; ecl=np.clip((n-.60-e*13)*14,0,1)
    for cx,cy in((.052,.095),(.948,.095),(.052,.905),(.948,.905)): r=np.hypot(X-W*cx,(Y-H*cy))/W; ecl=np.maximum(ecl,np.clip((.0225+.010*(n-.5)-r)*260,0,1)*(n>.40))
    vert,blanc,rouille=np.array([9,104,66]),np.array([247,244,232]),np.array([54,34,26]); c=(1-lettres[...,None])*vert+lettres[...,None]*blanc; c=c*(1-ecl[...,None])+rouille*ecl[...,None]; rel=flou(lettres,3.)*.55+.45*(1-flou(ecl,2.)); g=groupe('plaque',loc,0,parent); g.rotation_euler=(rad(90),0,0)
    m,A=neuve('email_vert'); uv=A('TexCoord').outputs['UV']; t=A.image(Image.fromarray(np.clip(c,0,255).astype('uint8')),Vector=uv); r=A.image(Image.fromarray((rel*255).astype('uint8')),'Non-Color',Vector=uv); k=A.image(Image.fromarray((ecl*255).astype('uint8')),'Non-Color',Vector=uv); o_=A('TexNoise',Vector=A('TexCoord').outputs['Object'],Scale=2.6,Detail=3.); A.fin(A('BsdfPrincipled',Base_Color=t.outputs[0],Roughness=A.plage(k.outputs[0],0,1,.09,.75).outputs[0],Coat_Weight=.6,Coat_Roughness=.03,Normal=A('Bump',Strength=.7,Distance=.012,Height=r.outputs[0],Normal=A('Bump',Strength=.10,Distance=.05,Height=o_.outputs[0]))))
    nu,nv=48,28; P=[]; R_=.13
    for j in range(nv+1):
        for i in range(nu+1): u,v=i/nu,j/nv; x,y=(u-.5)*w,(v-.5)*h; qx,qy=max(0,abs(x)-(w/2-R_)),max(0,abs(y)-(h/2-R_)); l=math.hypot(qx,qy); s=min(1,R_/l) if l>R_ else 1; x=math.copysign(min(abs(x),w/2-R_)+qx*s,x); y=math.copysign(min(abs(y),h/2-R_)+qy*s,y); P.append((x,y,.075*(1-(2*u-1)**4)*(1-(2*v-1)**4)+.02))
    o=maille('plaque',P,[(j*(nu+1)+i,j*(nu+1)+i+1,(j+1)*(nu+1)+i+1,(j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)],m,g,uv=[(i/nu,j/nv) for j in range(nv+1) for i in range(nu+1)]); modif(o,'SOLIDIFY',thickness=.030,offset=-1)
    lt=matiere('vis','#caa04a',.25,1.); nr=matiere('fente','#2a1c10',.7)
    for cx,cy in((-.448,.405),(.448,.405),(-.448,-.405),(.448,-.405)): v=tour('vis',[(0,.034),(.018,.032),(.034,.020),(.040,.0),(0,0)],lt,32,g,angle=60); v.location=(cx*w,cy*h,.040); q=bloc('fente',(-.030,-.0045,.026),(.030,.0045,.036),nr,0,g); q.location=(cx*w,cy*h,.040); q.rotation_euler=(0,0,cx*7+cy*3)
    return g
def telecommande(loc,rot=(0,0,0),k=1.,parent=None):
    """la télécommande perdue sous le canapé. Debout, face vers -Y."""
    g=groupe('telecommande',loc,0,parent); g.rotation_euler=rot; g.scale=(k,)*3; w,h,e=.50,1.62,.17; pl=matiere('tele_plastique','#17181c',.38,Coat_Weight=.15); c=plaque_plate('corps',w,h,.13,pl,0,g,e,.045); c.rotation_euler=(rad(90),0,0); c.location=(0,-e/2,h/2)
    from PIL import Image,ImageDraw
    T={'gris':matiere('t_gris','#3b3d45',.55),'rouge':matiere('t_rouge','#d23a34',.45),'bleu':matiere('t_bleu','#3b6fd0',.45),'jaune':matiere('t_jaune','#e0b23c',.45),'blanc':matiere('t_blanc','#c9c9c4',.5)}
    def touche(x,z,r,m,l=0.): o=decoupe('touche',[(-l/2,0,l/2,0,r)],T[m],.030,g,pas=.004,biseau=.008); o.rotation_euler=(rad(90),0,0); o.location=(x,-e/2-.012,z)
    touche(-.15,1.49,.036,'rouge'); touche(.15,1.49,.030,'gris')
    for i in range(12): touche(-.14+.14*(i%3),1.34-.115*(i//3),.040,'gris')
    a=tour('anneau',[(.060,.022),(.135,.022),(.142,.012),(.142,-.01),(.056,-.01)],T['gris'],64,g,angle=50); a.rotation_euler=(rad(90),0,0); a.location=(0,-e/2-.012,.70); touche(0,.70,.045,'blanc')
    for i,m in enumerate(('rouge','jaune','bleu','blanc')): touche(-.15+.10*i,.46,.016,m,.045)
    for i in range(6): touche(-.14+.14*(i%3),.33-.11*(i//3),.032,'gris',.02)
    return g
def guirlande_led(pts,n=16,coul='#ffb257',force=26.,watts=.5,parent=None,graine=1):
    """guirlande à micro-ampoules, oubliée après Noël"""
    q,L=chemin(pts,200); f=matiere('fil_cuivre','#8a5a34',.35,1.); G=random.Random(graine); fil('fil',[p for p in q[::4]],.0055,f,parent,res=1); m=lueur('ampoule_led',coul,force); v=plastique_clair('goutte',.05)
    for i in range(n):
        p=V(q[int((i+.5)/n*199)])+V((0,0,-.012)); s=tour('led',[(0,.018),(.009,.012),(.012,0),(.009,-.012),(0,-.018)],m,14,parent); s.location=p; s.visible_shadow=False; g=tour('goutte',[(0,.040),(.018,.030),(.027,.006),(.024,-.022),(.012,-.036),(0,-.040)],v,18,parent); g.location=p; g.visible_shadow=False
        if watts: l=point(p+V((0,0,-.03)),watts*G.uniform(.7,1.2),coul,.03); l.visible_camera=False
def sangles(x0,x1,y0,y1,z,l=.52,pas=.74,parent=None,creux=.10):
    """sangles de tapissier en jute, tressées dessus-dessous, comme sous un vrai canapé"""
    m,A=neuve('jute'); uv=A('TexCoord').outputs['UV']; s=A('SeparateXYZ',Vector=uv); mp=A('Mapping',Vector=uv,Scale=(1.1,2.1,1)); t=A.image('hessian_230/diff.jpg',Vector=mp).outputs[0]; u=s.outputs[0]; r=lambda c,w:A.calc('LESS_THAN',A.calc('ABSOLUTE',A.calc('SUBTRACT',u,c)),w); ray=A.calc('MAXIMUM',r(.16,.035),r(.84,.035)); c=A.mele(A.calc('MULTIPLY',ray,.85),A('HueSaturation',Color=t,Saturation=1.1,Value=1.5).outputs[0],lin('#a5302a')); A.fin(A('BsdfPrincipled',Base_Color=c,Roughness=.95,Normal=A('Bump',Strength=.9,Distance=.02,Height=A.image('hessian_230/disp.jpg','Non-Color',Vector=mp).outputs[0]))); m.node_tree.nodes.update()
    def bande(p0,p1,d,phase,i):
        n=int((p1-p0)/.05); vs,uv_=[],[]
        for j in range(n+1):
            a=p0+(p1-p0)*j/n; f=.030*math.cos(math.pi*(a/pas)+math.pi*i)*phase; g=-creux*max(0,math.sin(math.pi*j/n))**.7
            for q in(-1,1): b=d+q*l/2; vs.append((a,b,z+f+g) if phase>0 else (b,a,z+f+g)); uv_.append(((q+1)/2,a/l))
        o=maille('sangle',vs,[(2*j,2*j+1,2*j+3,2*j+2) for j in range(n)],m,parent,uv=uv_); modif(o,'SOLIDIFY',thickness=.014,offset=0); return o
    for i in range(int((y1-y0)/pas)+1): bande(x0,x1,y0+i*pas,1,i)
    for i in range(int((x1-x0)/pas)+1): bande(y0,y1,x0+i*pas,-1,i)
