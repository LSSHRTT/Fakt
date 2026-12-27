"""Fakto en volume : une petite créature de verre vert, avec une aurore qui tourne à l'intérieur. C'est lui, la lumière verte de la série."""
from atelier import *
from scipy.interpolate import PchipInterpolator
_z=np.array([0,.004,.03,.08,.18,.30,.45,.60,.72,.82,.90,.96,.99,1.0]); _r=np.array([.0,.27,.345,.392,.426,.428,.407,.374,.345,.303,.243,.163,.086,.0]); _f=PchipInterpolator(np.r_[0,np.cumsum(np.hypot(np.diff(_z),np.diff(_r)))],np.c_[_r,_z]); PROF=_f(np.linspace(0,_f.x[-1],90)); PLAT=.88
def rayon(z): return float(np.interp(z,PROF[:,1],PROF[:,0]))
def gelee(nom,teinte='#d6ffec',ior=1.30,rug=.012,reflet=1.75):
    """peau de verre : réfraction légère et vrais reflets de studio ; la lumière passe au travers"""
    m,A=neuve(nom); lp=A('LightPath'); s=A.calc('MAXIMUM',lp.outputs['Is Shadow Ray'],lp.outputs['Is Diffuse Ray']); g=A('MixShader',i0=A('Fresnel',IOR=reflet),i1=A('BsdfRefraction',Color=teinte,Roughness=rug,IOR=ior),i2=A('BsdfGlossy',Color='#f2fffa',Roughness=.03)); A.fin(A('MixShader',i0=s,i1=g,i2=A('BsdfTransparent',Color='#9dffcf'))); return m
def aurore(nom,force=1.,ech=1.,graine=0.,trans=.20,tour_=2.6):
    """le coeur lumineux : rubans d'aurore vert, citron et cyan qui montent en s'enroulant. L'entrée « temps » les fait tourner."""
    m,A=neuve(nom); tc=A('TexCoord'); xyz=A('SeparateXYZ',Vector=tc.outputs['Object']); t=A('Value'); t.name='temps'; w=A('TexNoise',Vector=tc.outputs['Object'],Scale=1.5*ech,Detail=1.); an=A.calc('ADD',A.calc('ADD',A.calc('MULTIPLY',xyz.outputs[2],tour_*ech),A.calc('MULTIPLY',w.outputs[0],3.4)),A.calc('ADD',t.outputs[0],graine)); rot=A('VectorRotate',_rotation_type='Z_AXIS',Vector=tc.outputs['Object'],Angle=an)
    n1=A('TexNoise',Vector=A('Mapping',Vector=rot,Scale=(2.5*ech,2.5*ech,.75*ech),Location=(graine,2.3,graine)),Scale=1.,Detail=1.5,Roughness=.4,Distortion=.5); n2=A('TexNoise',Vector=A('Mapping',Vector=rot,Scale=(1.5*ech,1.5*ech,.9*ech),Location=(5.1,graine,1.7)),Scale=1.,Detail=1.)
    k=A.plage(n1.outputs[0],.36,.66,0,1); base=A.mele(A.plage(n2.outputs[0],.40,.60,0,1).outputs[0],lin('#04c98a'),lin('#0aa9d8')); vif=A.mele(A.plage(n2.outputs[0],.42,.62,0,1).outputs[0],lin('#7dff3c'),lin('#3dffd0')); c=A.mele(A.calc('POWER',k.outputs[0],1.6),lin('#013a2e'),base); c=A.mele(A.calc('POWER',k.outputs[0],4.2),c,vif)
    lw=A('LayerWeight',Blend=.30); b=A.calc('POWER',lw.outputs['Facing'],2.6); f=A.calc('MULTIPLY',A.calc('ADD',A.calc('ADD',.30,A.calc('MULTIPLY',A.calc('POWER',k.outputs[0],2.4),1.7)),A.calc('MULTIPLY',b,1.25)),force); c2=A.mele(A.calc('MULTIPLY',b,.8),c,lin('#66ffd2'))
    lp=A('LightPath'); s=A.calc('MAXIMUM',lp.outputs['Is Shadow Ray'],A.calc('MULTIPLY',lp.outputs['Is Diffuse Ray'],.8)); A.fin(A('MixShader',i0=A.calc('MAXIMUM',s,trans),i1=A('Emission',Color=c2,Strength=f),i2=A('BsdfTransparent',Color='#b8ffdc'))); return m
def _oval(nom,loc,s,mat,parent,rot=(0,0,0),n=(80,48),doux=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=n[0],ring_count=n[1],radius=1); o=bpy.context.object; o.name=nom; o.location=loc; o.scale=s; o.rotation_euler=rot; o.data.materials.append(mat); o.data.shade_smooth(); o.parent=parent; return o
def _boyau(nom,pts,rayons,mat,parent,n=48,m=72):
    """bras : tube arrondi de rayon variable"""
    q,L=chemin(pts,m); r=np.interp(np.linspace(0,1,m),np.linspace(0,1,len(rayons)),rayons); u=np.linspace(0,1,m)*L; r0,r1=r[0],r[-1]; r=np.where(u<r0,np.sqrt(np.clip(r0**2-(r0-u)**2,0,None)),r); v=L-u; r=np.where(v<r1,np.minimum(r,np.sqrt(np.clip(r1**2-(r1-v)**2,0,None))),r); T=np.gradient(q,axis=0); vs,fs=[],[]
    for i in range(m):
        d=V(T[i]).normalized(); a=d.cross(V((0,1,.01))).normalized(); b=d.cross(a)
        for j in range(n): t=j*TAU/n; vs.append(V(q[i])+(a*math.cos(t)+b*math.sin(t))*max(r[i],1e-4))
        if i: fs+=[((i-1)*n+j,(i-1)*n+(j+1)%n,i*n+(j+1)%n,i*n+j) for j in range(n)]
    fs+=[tuple(range(n))[::-1],tuple(range((m-1)*n,m*n))]; o=maille(nom,vs,fs,mat,parent); b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free(); return o
def _feuille(nom,l,w,mat,parent,M,courbe=.5,ep=.05):
    """feuille charnue : bombée, nervure creuse"""
    nu,nv=22,30; vs,fs=[],[]
    for sg in(1,-1):
        for j in range(nv+1):
            v=j/nv; g=math.sin(math.pi*v**.80)**.80*(1-.10*v) if 0<v<1 else 0
            for i in range(nu+1): u=2*i/nu-1; x=u*w/2*g; h=ep*g*math.sqrt(max(0,1-u*u))*.5*sg-.012*g*math.exp(-(u/.10)**2)*(sg>0); vs.append((x,h+courbe*l*(v*v)*.35+abs(u)*w*g*.10,v*l))
    k=(nu+1)*(nv+1)
    for sg in(0,1):
        for j in range(nv):
            for i in range(nu): q=sg*k+j*(nu+1)+i; f=(q,q+1,q+nu+2,q+nu+1); fs.append(f if sg else f[::-1])
    o=maille(nom,vs,fs,mat,parent); b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=2e-4); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free(); o.matrix_local=M; return o
def _sceau():
    """la pièce € lumineuse du ventre"""
    from PIL import Image,ImageDraw,ImageFilter
    n=640; im=Image.new('RGB',(n,n),(3,60,30)); d=ImageDraw.Draw(im); d.ellipse([10,10,n-10,n-10],fill=(20,150,52)); d.ellipse([60,60,n-60,n-60],fill=(4,74,30))
    for r,w,c in((n/2-22,20,(140,255,90)),(n/2-62,8,(110,240,90))): d.ellipse([n/2-r,n/2-r,n/2+r,n/2+r],outline=c,width=w)
    d.text((n/2-4,n/2),'€',font=I.pol('noir',n*.60),fill=(214,255,150),anchor='mm'); g=im.filter(ImageFilter.GaussianBlur(16)); return Image.blend(im,Image.fromarray(np.maximum(np.asarray(im),np.asarray(g))),.8)
def fakto(loc=(0,0,0),k=.85,rz=0.,humeur='content',bras=None,force=1.,lampe=14.,regard=(0,0),feuilles=(0.,0.),parent=None,penche=0.):
    """k : hauteur du corps (unités). bras : liste de deux chemins (repère du corps, hauteur 1). lampe : lumière verte qu'il projette autour de lui."""
    G=groupe('fakto',loc,rz,parent); g=groupe('fakto_corps',(0,0,.105*k),0,G); g.scale=(k,)*3; g.rotation_euler=(0,penche,0); ge,au,au2,au3,vf=gelee('gelee'),aurore('aurore',1.15*force),aurore('aurore2',1.05*force,1.9,4.,.12),aurore('aurore3',1.1*force,.22,7.,.12),gelee('gelee_fine','#e2ffee',1.16)
    noir=matiere('fakto_noir','#030405',.05,Coat_Weight=1.,Coat_Roughness=.02); blanc=lueur('fakto_reflet','#ffffff',1.6); rouge=matiere('fakto_bouche','#e23f63',.35,Coat_Weight=.4,Emission_Color='#e23f63',Emission_Strength=.25)
    c=tour('corps',[tuple(p) for p in PROF],ge,112,g,angle=80); c.scale=(1,PLAT,1); a=tour('coeur',[(r*.915,.5+(z-.5)*.915) for r,z in PROF],au,96,g,angle=80); a.scale=(1,PLAT,1)
    for s in(-1,1): _oval('pied',(s*.205,-.035,-.035),(.135,.150,.078),ge,g); _oval('pied_coeur',(s*.205,-.035,-.035),(.118,.131,.063),au3,g)
    P=lambda x,z,d=0.:V((x,-(math.sqrt(max(1e-6,rayon(z)**2-x*x))+d)*PLAT,z))
    def pose(x,z,d=0.,t=0.): e=.01; p=P(x,z,d); n=(P(x+e,z)-P(x-e,z)).cross(P(x,z+e)-P(x,z-e)).normalized(); y=V((0,0,1)); y=(y-n*y.dot(n)).normalized(); M=Matrix((y.cross(n),y,n)).transposed().to_4x4(); M.translation=p; return M@Matrix.Rotation(t,4,'Z')
    for i,s in enumerate((-1,1)):
        Ml=Matrix.Translation((s*.012,0,1.035))@Euler((rad(-8),rad([-66,30][i]+feuilles[i]),rad([-10,12][i]))).to_matrix().to_4x4(); _feuille('feuille',.40,.225,vf,g,Ml); _feuille('feuille_coeur',.385,.200,au2,g,Ml@Matrix.Translation((0,.001,.007)),ep=.022)
    _boyau('tige',[(0,0,.965),(0,0,1.02),(0,0,1.065)],[.040,.026,.030],vf,g); _boyau('tige_coeur',[(0,0,.93),(0,0,1.02),(0,0,1.06)],[.030,.016,.018],au2,g)
    for i,q in enumerate(bras or [[(-.36,-.02,.52),(-.455,-.07,.42),(-.485,-.10,.29)],[(.36,-.02,.54),(.47,-.06,.62),(.545,-.08,.77)]]): _boyau('bras',q,[.058,.070,.082,.086],ge,g); _boyau('bras_coeur',q,[.040,.052,.064,.066],au2,g); e=V(q[-1]); f=(e-V(q[-2])).normalized(); w=f.cross(V((0,1,0))).normalized()*(1 if i else -1); _oval('pouce',e-f*.055-w*.075,(.036,.036,.048),ge,g)
    s=tour('sceau',[(0,.012),(.150,.012),(.158,.006),(.158,-.02),(0,-.02)],None,72,g,angle=30); m,A=neuve('sceau'); im=A.image(_sceau(),Vector=A('Mapping',Vector=A('TexCoord').outputs['Object'],Scale=(3.16,)*3,Location=(.5,.5,0)),_extension='EXTEND'); A.fin(A('BsdfPrincipled',Base_Color=im.outputs[0],Roughness=.15,Coat_Weight=1.,Emission_Color=im.outputs[0],Emission_Strength=1.35*force)); s.data.materials.append(m); s.matrix_local=pose(0,.30,-.004)
    m,A=neuve('joue'); r=A('VectorMath',_operation='LENGTH',i0=A('TexCoord').outputs['Object']); A.fin(A('MixShader',i0=A.plage(r.outputs['Value'],.35,1.,1.,.0),i1=A('BsdfTransparent'),i2=A('Emission',Color='#ff6f8d',Strength=.85)))
    for x in(-.232,.232): j=maille('joue',[(math.cos(t)*q,math.sin(t)*q,-.45*q*q) for q in(0.001,.5,1) for t in np.linspace(0,TAU,40,endpoint=False)],[(a*40+i,a*40+(i+1)%40,(a+1)*40+(i+1)%40,(a+1)*40+i) for a in(0,1) for i in range(40)],m,g); j.matrix_local=pose(x,.585,.012)@Matrix.Diagonal((.066,.046,.05,1)); j.visible_shadow=False
    def arc(x,z,l,h,e,t=0.): o=decoupe('oeil_arc',[(l*(i/9-.5),h*(1-(2*i/9-1)**2),l*((i+1)/9-.5),h*(1-(2*(i+1)/9-1)**2),e*(1-.25*abs(2*(i+.5)/9-1))) for i in range(9)],noir,.03,g,fond=.01,pas=.004,biseau=.012); o.matrix_local=pose(x,z,.004,t); return o
    def ouvert(x,z,rx,rz_): M=pose(x+regard[0]*.012,z+regard[1]*.012,-.004); o=_oval('oeil',(0,0,0),(1,1,1),noir,g); o.matrix_local=M@Matrix.Diagonal((rx,rz_,.030,1)); h=_oval('reflet',(0,0,0),(1,1,1),blanc,g); h.matrix_local=M@Matrix.Translation((-rx*.30,rz_*.42,.0235))@Matrix.Diagonal((rx*.26,rz_*.24,.006,1)); h=_oval('reflet2',(0,0,0),(1,1,1),blanc,g); h.matrix_local=M@Matrix.Translation((rx*.32,-rz_*.38,.0215))@Matrix.Diagonal((rx*.12,rz_*.11,.005,1))
    if humeur=='content': arc(-.150,.690,.115,.045,.024,rad(6)); arc(.150,.690,.115,.045,.024,rad(-6)); b=decoupe('bouche',[(-.055,.022,.055,.022,.012),(-.030,-.004,.030,-.004,.030),(-.012,-.022,.012,-.022,.030)],noir,.02,g,fond=.02,pas=.003,biseau=.006); b.matrix_local=pose(0,.590,.004); l=decoupe('langue',[(-.014,-.030,.014,-.030,.019)],rouge,.02,g,pas=.003,biseau=.006); l.matrix_local=pose(0,.590,.012)
    elif humeur=='enquete': ouvert(.150,.695,.056,.078); arc(-.150,.675,.110,.030,.023,rad(-4)); arc(-.155,.772,.115,.012,.0115,rad(-14)); arc(.155,.812,.120,.026,.0115,rad(8)); b=_oval('bouche',(0,0,0),(1,1,1),noir,g); b.matrix_local=pose(-.005,.578,-.002)@Matrix.Diagonal((.024,.030,.016,1))
    else: ouvert(-.150,.695,.052,.072); ouvert(.150,.695,.052,.072); b=decoupe('bouche',[(-.040+.08*i/7,.020*(2*i/7-1)**2,-.040+.08*(i+1)/7,.020*(2*(i+1)/7-1)**2,.0085) for i in range(7)],noir,.018,g,fond=.006,pas=.003,biseau=.004); b.matrix_local=pose(0,.592,.004)
    if lampe: l=point((0,0,0),lampe,'#2dff8c',.16); l.parent=g; l.location=(0,-.05,.5); l.visible_camera=l.visible_transmission=l.visible_glossy=False
    G['k']=k; return G
def loupe(mat_or,mat_bois,r=.30,parent=None,lentille=True,bombe=.16):
    """vraie loupe : la lentille grossit ce qu'il y a derrière. Repère : la lentille est dans le plan XZ, manche vers le bas."""
    g=groupe('loupe',parent=parent); o=tour('cerclage',[(r*1.0,-.035),(r*1.07,-.045),(r*1.13,-.030),(r*1.145,0),(r*1.13,.030),(r*1.07,.045),(r*1.0,.035),(r*.985,0),(r*1.0,-.035)],mat_or,96,g,angle=60); o.rotation_euler=(rad(90),0,0)
    if lentille: e=bombe*r; p=[(r*t,e*(1-t*t)+.004) for t in np.linspace(0,1,24)]; l=tour('lentille',p+[(a,-b) for a,b in p[::-1]],verre('lentille','#f4fff9',0,1.52,.97),96,g,angle=50); l.rotation_euler=(rad(90),0,0)
    t=tour('col',[(.030,-r*1.12),(.040,-r*1.18),(.032,-r*1.26),(.046,-r*1.34),(.046,-r*1.42)],mat_or,40,g,angle=50); m=tour('manche',[(0,-r*2.62),(.040,-r*2.60),(.060,-r*2.50),(.054,-r*2.0),(.040,-r*1.62),(.048,-r*1.42),(0,-r*1.42)],mat_bois,48,g,angle=60); return g
def loupe_devant(F,cam,oeil=(.150,.695),dist=.22,r=.14,incline=-25.,mat_or=None,mat_bois=None,bombe=.16):
    """place la loupe pile entre l'oeil de Fakto et la caméra : l'oeil paraît deux fois plus grand"""
    bpy.context.view_layer.update(); k=F['k']; x,z=oeil; y=-math.sqrt(rayon(z)**2-x*x)*PLAT; W=F.matrix_world; e=W@V((x*k,y*k,(z+.105)*k)); d=(V(cam)-e).normalized(); g=loupe(mat_or or matiere('laiton_loupe','#e0b050',.16,1.),mat_bois or matiere('manche','#4a2413',.3,Coat_Weight=.8,Coat_Roughness=.06),r,None,True,bombe)
    h=V((0,0,1)); h=(h-d*h.dot(d)).normalized(); X=(-d).cross(h).normalized(); M=Matrix((X,-d,h)).transposed().to_4x4(); M.translation=e+d*dist; g.matrix_world=M@Matrix.Rotation(rad(incline),4,'Y'); return g
