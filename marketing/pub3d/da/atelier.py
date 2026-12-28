"""Atelier de « La vie secrète de tes factures » : personnages en papier et accessoires fabriqués directement dans Blender.
1 unité = 10 cm. Z monte, X va à droite, la caméra regarde vers +Y (le devant d'un personnage regarde vers -Y)."""
import bpy,bmesh,math,random,os,sys,time,json
import numpy as np
from mathutils import Vector as V,Matrix,Quaternion,Euler
ICI=os.path.dirname(os.path.abspath(__file__)); OBJ=os.path.join(ICI,'..','objets'); sys.path[:0]=[ICI,os.path.join(ICI,'..')]; import imprimes as I
from carte_graphique import carte
TMP=os.environ.get('DA_TMP','/tmp/da_tmp'); os.makedirs(TMP,exist_ok=True); rad=math.radians; TAU=math.tau
def lin(h,a=1.0): f=lambda v:v/12.92 if v<=.04045 else((v+.055)/1.055)**2.4; return (*[f(int(h[i:i+2],16)/255) for i in(1,3,5)],a)
def lisse(x,a=0.,b=1.): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)

# ------------------------------------------------------------------ matières
class Arbre:
    """petit raccourci : A('Bump',Strength=.3,Height=noeud) crée le noeud et le branche"""
    def __init__(s,t,vide=True): s.t,s.n,s.l=t,t.nodes,t.links; vide and t.nodes.clear()
    def __call__(s,type_,**e):
        n=s.n.new('ShaderNode'+type_)
        for k,v in e.items():
            if k[0]=='_': setattr(n,k[1:],v)
        for k,v in e.items():
            if k[0]!='_': s.met(n,k,v)
        return n
    def met(s,n,k,v):
        c=n.inputs[int(k[1:])] if k[0]=='i' and k[1:].isdigit() else n.inputs[k.replace('_',' ')]
        if isinstance(v,bpy.types.Node): v=next(o for o in v.outputs if o.enabled)
        if isinstance(v,bpy.types.NodeSocket): s.l.new(v,c)
        else: c.default_value=lin(v) if isinstance(v,str) and v[:1]=='#' else v
    def image(s,f,cs='sRGB',**e): return s('TexImage',_image=charge(f,cs),**e)
    def calc(s,op,a,b=0.,c=None,borne=False): e={'i0':a,'i1':b}; c is None or e.update(i2=c); return s('Math',_operation=op,_use_clamp=borne,**e)
    def plage(s,v,a,b,c=0.,d=1.): return s('MapRange',Value=v,i1=a,i2=b,i3=c,i4=d)
    def mele(s,f,a,b,mode='MIX'): n=s.n.new('ShaderNodeMix'); n.data_type='RGBA'; n.blend_type=mode; s.met(n,'i0',f); s.met(n,'i6',a); s.met(n,'i7',b); return n.outputs[2]
    def rampe(s,v,*pts): n=s('ValToRGB',Fac=v); r=n.color_ramp; [r.elements.new(.5) for _ in pts[2:]]; [(setattr(e,'position',p),setattr(e,'color',lin(c) if isinstance(c,str) else c)) for e,(p,c) in zip(r.elements,pts)]; return n
    def fin(s,surf,vol=None,depl=None): o=s('OutputMaterial'); surf and s.met(o,'Surface',surf); vol and s.met(o,'Volume',vol); depl and s.met(o,'Displacement',depl)
_im={}
def charge(f,cs='sRGB'):
    if not isinstance(f,str): n=f'{TMP}/i{os.getpid()}_{len(_im)}.png'; f.save(n); f=n
    p=f if os.path.isabs(f) else f'{OBJ}/{f}'; k=(p,cs)
    if k not in _im or _im[k].name not in bpy.data.images: i=bpy.data.images.load(p); i.colorspace_settings.name=cs; _im[k]=i
    return _im[k]
def neuve(nom): m=bpy.data.materials.new(nom); m.use_nodes=True; return m,Arbre(m.node_tree)
def matiere(nom,couleur='#cccccc',rug=.5,metal=0.,**k): m,A=neuve(nom); A.fin(A('BsdfPrincipled',Base_Color=couleur,Roughness=rug,Metallic=metal,**k)); return m
def papier(nom,image=None,couleur='#f6f2e8',trans=.26,froisse=.85,fibre=.45,ech=1.,rug=.8,dos=None,bruit=0.):
    """papier : vrai scan de papier froissé (relief), fibres, lumière qui passe un peu au travers, dos vierge où l'encre transparaît"""
    m,A=neuve(nom); tc=A('TexCoord'); c=A.image(image,Vector=tc.outputs['UV']).outputs[0] if image else None; b=lin(dos or couleur)
    if c: g=A('NewGeometry'); d=A.mele(.10,b,c); d=A.mele(1.,d,b,'MULTIPLY') if dos else d; c=A.mele(g.outputs['Backfacing'],c,d)
    else: c=A.mele(A.plage(A('TexNoise',Vector=tc.outputs['Object'],Scale=9.,Detail=5.),.3,.7,0,.35).outputs[0],lin(couleur),tuple(v*.86 for v in lin(couleur)[:3])+(1,))
    mp=A('Mapping',Vector=tc.outputs['Object'],Scale=(ech*.62,)*3); d1=A.image('Paper003/disp.jpg','Non-Color',Vector=mp,_projection='BOX',_projection_blend=.3); f=A('TexNoise',Vector=tc.outputs['Object'],Scale=130.*ech,Detail=6.,Roughness=.72)
    n=A('Bump',Strength=fibre,Distance=.0016,Height=f,Normal=A('Bump',Strength=froisse,Distance=.055,Height=d1.outputs[0]))
    p=A('BsdfPrincipled',Base_Color=c,Roughness=rug,Specular_IOR_Level=.22,Normal=n); A.fin(A('MixShader',i0=trans,i1=p,i2=A('BsdfTranslucent',Color=c,Normal=n))); return m
def photo(nom,dossier,ech=1.,relief=.4,dist=.02,rug=(0.,1.),teinte=None,force=1.,coord='Object',vernis=0.,sat=1.,val=1.,boite=True,rot=0.):
    """vraie matière photographiée (couleur, rugosité, relief)"""
    F=lambda *n:next((f'{dossier}/{x}.jpg' for x in n if os.path.exists(f'{OBJ}/{dossier}/{x}.jpg')),None); m,A=neuve(nom); mp=A('Mapping',Vector=A('TexCoord').outputs[coord],Scale=(ech,)*3 if not isinstance(ech,tuple) else ech,Rotation=(0,0,rot)); k=dict(Vector=mp,_projection='BOX' if boite else 'FLAT'); boite and k.update(_projection_blend=.2)
    c=A.image(F('diff','couleur'),**k).outputs[0]; c=A('HueSaturation',Color=c,Saturation=sat,Value=val).outputs[0]; c=A.mele(force,c,teinte,'MULTIPLY') if teinte else c
    r=A.plage(A.image(F('rough','rugosite'),'Non-Color',**k).outputs[0],0,1,*rug); b=A('Bump',Strength=relief,Distance=dist,Height=A.image(F('disp','diff','couleur'),'Non-Color',**k).outputs[0]); A.fin(A('BsdfPrincipled',Base_Color=c,Roughness=r,Normal=b,Coat_Weight=vernis,Coat_Roughness=.12)); return m
def verre(nom,couleur='#ffffff',rug=0.,ior=1.46,ombre=.92):
    """verre : la caméra voit la vraie réfraction, la lumière le traverse sans s'éteindre"""
    m,A=neuve(nom); lp=A('LightPath'); s=A.calc('MAXIMUM',lp.outputs['Is Shadow Ray'],lp.outputs['Is Diffuse Ray']); c=lin(couleur); A.fin(A('MixShader',i0=s,i1=A('BsdfGlass',Color=c,Roughness=rug,IOR=ior),i2=A('BsdfTransparent',Color=tuple(v*ombre for v in c[:3])+(1,)))); return m
def plastique_clair(nom='dome',rug=.03,ior=1.5):
    """coque fine transparente : seulement des reflets"""
    m,A=neuve(nom); A.fin(A('MixShader',i0=A('Fresnel',IOR=ior),i1=A('BsdfTransparent'),i2=A('BsdfGlossy',Roughness=rug,Color=(1,1,1,1)))); return m
def lueur(nom,couleur,force): m,A=neuve(nom); A.fin(A('Emission',Color=couleur,Strength=force)); return m

# ------------------------------------------------------------------ formes
def lien(o,parent=None):
    if o.name not in bpy.context.scene.collection.all_objects: bpy.context.scene.collection.objects.link(o)
    if parent: o.parent=parent
    return o
def groupe(nom,loc=(0,0,0),rz=0.,parent=None): o=bpy.data.objects.new(nom,None); o.location=loc; o.rotation_euler=(0,0,rz); return lien(o,parent)
def maille(nom,vs,fs,mat=None,parent=None,doux=True,uv=None,angle=None):
    me=bpy.data.meshes.new(nom); me.from_pydata([tuple(map(float,v)) for v in vs],[],fs); me.validate()
    if uv is not None: l=me.uv_layers.new(name='UV'); uv=np.asarray(uv,np.float32); idx=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',idx); l.data.foreach_set('uv',uv[idx].ravel())
    if doux: me.shade_smooth()
    if angle: me.set_sharp_from_angle(angle=rad(angle))
    for x in (mat if isinstance(mat,(list,tuple)) else [mat]): x and me.materials.append(x)
    return lien(bpy.data.objects.new(nom,me),parent)
def modif(o,t,**k): m=o.modifiers.new(t.lower(),t); [setattr(m,a,b) for a,b in k.items()]; return m
def tour(nom,prof,mat=None,n=72,parent=None,angle=40,uv=False):
    """solide tourné (bocal, pièce, bouton) : profil [(rayon, hauteur)…]"""
    vs,fs,k=[],[],len(prof)
    for i in range(n): a=i*TAU/n; vs+=[(r*math.cos(a),r*math.sin(a),z) for r,z in prof]
    for i in range(n):
        j=(i+1)%n
        for q in range(k-1): fs.append((i*k+q,j*k+q,j*k+q+1,i*k+q+1))
    o=maille(nom,vs,fs,mat,parent,angle=None); b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-5); bmesh.ops.dissolve_degenerate(b,edges=b.edges,dist=1e-6); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free(); o.data.set_sharp_from_angle(angle=rad(angle)); return o
def chemin(pts,n=160):
    """courbe souple qui passe par tous les points, échantillonnée régulièrement"""
    P=np.array([tuple(p) for p in pts],float)
    if len(P)==2: q=P[0]+(P[1]-P[0])*np.linspace(0,1,n)[:,None]
    else:
        E=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); q=[]
        for i in range(1,len(E)-2):
            t=np.linspace(0,1,40,endpoint=i==len(E)-3)[:,None]; a,b,c,d=E[i-1:i+3]; q.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t**2+(-a+3*b-3*c+d)*t**3))
        q=np.vstack(q)
    l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; s=np.linspace(0,l[-1],n); return np.stack([np.interp(s,l,q[:,i]) for i in range(3)],1),l[-1]
def fil(nom,pts,r,mat,parent=None,ferme=False,res=3,doux=True):
    """fil, ficelle, métal plié"""
    c=bpy.data.curves.new(nom,'CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=res; c.use_fill_caps=True; P=chemin(pts,max(24,len(pts)*10))[0] if doux else np.array(pts,float); s=c.splines.new('POLY'); s.points.add(len(P)-1); s.points.foreach_set('co',np.c_[P,np.ones(len(P))].ravel()); s.use_cyclic_u=ferme; s.use_smooth=True; c.materials.append(mat); return lien(bpy.data.objects.new(nom,c),parent)
def decoupe(nom,capsules,mat,ep=.014,parent=None,fond=.035,pas=.006,biseau=.004,trous=()):
    """forme découpée dans du papier épais : somme de capsules (x1,y1,x2,y2,r), arrondies entre elles"""
    from skimage.measure import find_contours,approximate_polygon
    C=np.array(capsules,float); m=.05; x0,y0=(np.minimum(C[:,0],C[:,2])-C[:,4]).min()-m,(np.minimum(C[:,1],C[:,3])-C[:,4]).min()-m; x1,y1=(np.maximum(C[:,0],C[:,2])+C[:,4]).max()+m,(np.maximum(C[:,1],C[:,3])+C[:,4]).max()+m
    X,Y=np.meshgrid(np.arange(x0,x1,pas),np.arange(y0,y1,pas)); D=None
    for ax,ay,bx,by,r in C:
        dx,dy=bx-ax,by-ay; t=np.clip(((X-ax)*dx+(Y-ay)*dy)/max(dx*dx+dy*dy,1e-9),0,1); d=np.hypot(X-ax-t*dx,Y-ay-t*dy)-r
        if D is None: D=d
        else: h=np.clip(.5+.5*(D-d)/fond,0,1); D=D*(1-h)+d*h-fond*h*(1-h)
    c=max(find_contours(-D,0),key=len); c=approximate_polygon(c,.12)[:-1]; P=[(x0+q[1]*pas,y0+q[0]*pas,0) for q in c]
    o=maille(nom,P,[tuple(range(len(P)))],mat,parent,doux=False); b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.triangulate(b,faces=b.faces); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.normal_update()
    if sum(f.normal.z for f in b.faces)<0: bmesh.ops.reverse_faces(b,faces=b.faces)
    b.to_mesh(o.data); b.free(); modif(o,'SOLIDIFY',thickness=ep,offset=0); biseau and modif(o,'BEVEL',width=biseau,segments=2,limit_method='ANGLE',angle_limit=rad(50)); return o
def importe(n,loc=(0,0,0),rz=0.,h=None,ech=10.,garde=None,parent=None,rx=0.,ry=0.,pose=True):
    """vrai objet scanné (Poly Haven, CC0), posé sur son pied"""
    av=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{OBJ}/{n}/{n}.gltf'); ob=[o for o in bpy.data.objects if o not in av]
    if garde is not None:
        for o in [o for o in ob if o.type=='MESH' and not garde(o.name)]: ob.remove(o); bpy.data.objects.remove(o)
    bpy.context.view_layer.update(); B=np.array([tuple(o.matrix_world@V(c)) for o in ob if o.type=='MESH' for c in o.bound_box]); a,b=B.min(0),B.max(0); k=h/(b[2]-a[2]) if h else ech
    g=groupe(n,loc,0,parent); g.rotation_euler=(rx,ry,rz); s=groupe(n+'_pied',(-(a[0]+b[0])/2*k,-(a[1]+b[1])/2*k,-a[2]*k if pose else 0),0,g); s.scale=(k,)*3
    for o in ob:
        if o.parent is None: o.parent=s
    g['dim']=tuple(float(x) for x in (b-a)*k); return g

# ------------------------------------------------------------------ le papier et les personnages
def facettes(x,y,graine,n=8,f0=1.1):
    """grands plis droits d'un papier qui a vécu"""
    G=np.random.default_rng(graine); s=np.zeros(np.broadcast(x,y).shape)
    for i in range(n): a,f,p=G.uniform(0,np.pi),f0*G.uniform(.6,2.8),G.random(3)*6; t=(x*np.cos(a)+y*np.sin(a)+.05*np.sin(2.7*y+p[0])+.05*np.sin(3.1*x+p[1]))*f+p[2]; w=.5+.5*np.sin(1.9*x*np.cos(p[0])+2.3*y*np.sin(p[1])+p[2]*3); s=s+(np.abs((t%1)*2-1)-.5)/f*w
    return s/n*4
class Feuille:
    """une feuille imprimée : plis d'enveloppe, corne, coins qui rebiquent, froissures. P(u,v) donne un point de sa surface (u : gauche → droite, v : bas → haut)."""
    def __init__(s,nom,image,w=1.,h=1.4,graine=1,plis=(1/3,2/3),angles=(.21,-.25,.20),courbe=.42,coins=((0,1,.20,.7),(1,0,.16,.5)),corne=.17,froisse=.030,torsion=0.,penche=0.,mats=None,n=(96,136),parent=None,ep=.009,**kp):
        s.w,s.h,s.graine,s.courbe,s.coins,s.froisse,s.torsion,s.penche=w,h,graine,courbe,coins,froisse,torsion,penche; s.vv=np.linspace(0,1,1201); th=np.zeros(1201); b=[-1,*plis,2]; e=.012
        for i,a in enumerate(angles): th+=a*(lisse(s.vv,b[i]-e,b[i]+e)-lisse(s.vv,b[i+1]-e,b[i+1]+e))
        s.y,s.z=np.cumsum(np.sin(th))*h/1200,np.cumsum(np.cos(th))*h/1200
        B=bmesh.new(); bmesh.ops.create_grid(B,x_segments=n[0],y_segments=n[1],size=.5)
        for v in B.verts: v.co=(v.co.x+.5,v.co.y+.5,0)
        coupe=lambda co,no:bmesh.ops.bisect_plane(B,geom=B.verts[:]+B.edges[:]+B.faces[:],plane_co=co,plane_no=no,dist=1e-6)
        for q in plis: coupe((0,q,0),(0,1,0))
        if corne: c,k=corne,1.25; s.N=np.array([k*w,h]); s.N=s.N/np.hypot(*s.N); s.d0=float(np.dot(s.N,[w-c,h])); coupe((1-c/w,1,0),(s.N[0]*w,s.N[1]*h,0))
        B.verts.ensure_lookup_table(); U=np.array([v.co[:2] for v in B.verts]); X=U*[w,h]; R=X.copy(); off=np.zeros(len(U))
        if corne: d=X@s.N-s.d0; m=d>1e-6; R[m]=X[m]-2*d[m,None]*s.N; off[m]=.006+.022*lisse(d[m],0,.03)+.16*d[m]
        P=s.P(R[:,0]/w,R[:,1]/h,off)
        for v,p in zip(B.verts,P): v.co=p
        l=B.loops.layers.uv.new('UV')
        for f in B.faces:
            f.smooth=True
            for q in f.loops: q[l].uv=U[q.vert.index]
        for a in B.edges:
            i,j=a.verts[0].index,a.verts[1].index
            if any(abs(U[i,1]-q)<1e-5 and abs(U[j,1]-q)<1e-5 for q in plis) or (corne and abs(X[i]@s.N-s.d0)<1e-5 and abs(X[j]@s.N-s.d0)<1e-5): a.smooth=False
        me=bpy.data.meshes.new(nom); B.to_mesh(me); B.free(); s.o=lien(bpy.data.objects.new(nom,me),parent); M=mats or [papier(nom+'_p',image,**kp),papier(nom+'_tranche',None,'#fbf8f0',froisse=.1)]
        for m in M: me.materials.append(m)
        modif(s.o,'SOLIDIFY',thickness=ep,offset=-1,use_rim=True,use_rim_only=True,material_offset_rim=1)
    def P(s,u,v,off=0.):
        u,v=np.broadcast_arrays(np.asarray(u,float),np.asarray(v,float)); p=s._p(u,v)
        if np.any(off): p=p+s.normale(u,v)*np.broadcast_to(np.asarray(off,float),u.shape)[...,None]
        return p
    def _p(s,u,v):
        x=(u-.5)*s.w; y,z=np.interp(v,s.vv,s.y),np.interp(v,s.vv,s.z); k=s.courbe
        if k: y=y+(1-np.cos(k*x))/k; x=np.sin(k*x)/k
        for cu,cv,r,a in s.coins: d=r-(np.abs(u-cu)*s.w+np.abs(v-cv)*s.h); d=np.clip(d,0,None); y=y-a*d*d/r; z=z-(cv*2-1)*a*.5*d*d/r
        y=y+s.froisse*facettes(x,z,s.graine)*1.6; t=s.torsion*(v-.2); c,q=np.cos(t),np.sin(t); x,y=x*c-y*q,x*q+y*c; return np.stack([x+s.penche*v*v,y,z],-1)
    def normale(s,u,v,e=.012): a=s._p(u+e,v)-s._p(u-e,v); b=s._p(u,v+e)-s._p(u,v-e); n=np.cross(a,b); n=n/np.linalg.norm(n,axis=-1,keepdims=True); return n
    def cadre(s,u,v,off=0.,tourne=0.):
        """repère posé sur le papier : x à droite, y en haut, z vers celui qui regarde"""
        p=s.P(u,v,off); n=s.normale(u,v,.05); y=s._p(np.float64(u),np.float64(v+.03))-s._p(np.float64(u),np.float64(v-.03)); z=V(n); y=V(y); y=(y-z*y.dot(z)).normalized(); x=y.cross(z); M=Matrix((x,y,z)).transposed().to_4x4(); M.translation=V(p); return M@Matrix.Rotation(tourne,4,'Z')
def accordeon(nom,pts,mat,larg=.12,amp=.026,pas=.042,avant=(0,-1,0),parent=None,ep=.006,fin=1.,vrille=0.):
    """bras ou jambe : bande de papier pliée en accordéon le long d'une courbe"""
    q,L=chemin(pts,240); n=max(6,int(L/pas)); n+=n%2; vs,fs,uv=[],[],[]; A=V(avant).normalized(); T=np.gradient(q,axis=0)
    for i in range(n+1):
        t=i/n; k=t*239; j=int(min(k,238)); p=V(q[j]*(1-(k-j))+q[j+1]*(k-j)); d=V(T[min(j,239)]).normalized(); N=(A-d*A.dot(d)); N=N.normalized() if N.length>.08 else V((0,0,1)); N=Matrix.Rotation(vrille*t,3,d)@N; B=d.cross(N).normalized(); l=larg*(1+(fin-1)*t)/2; a=amp*(1 if i%2 else -1)*(.35 if i in(0,n) else 1); jig=.004*math.sin(i*2.3)
        vs+=[p+N*a-B*(l+jig),p+N*a+B*(l-jig)]; uv+=[(0,t*L/larg),(1,t*L/larg)]
        if i: fs.append((2*i-2,2*i-1,2*i+1,2*i))
    o=maille(nom,vs,fs,mat,parent,doux=False,uv=uv); modif(o,'SOLIDIFY',thickness=ep,offset=0); modif(o,'BEVEL',width=.0022,segments=2,limit_method='ANGLE',angle_limit=rad(30)); return o
def attache(M,mat,parent=None,r=.042):
    """attache parisienne : la tête en laiton qui tient les bras"""
    o=tour('attache',[(0,.026),(r*.45,.024),(r*.8,.016),(r,.003),(r*.97,-.004),(0,-.004)],mat,36,parent,angle=60); o.matrix_local=M; return o
def oeil(M,r=.17,regard=(0,0),paupiere=0.,mats=None,parent=None,incline=0.,bas=0.,pupille=.56):
    """oeil mobile collé : disque blanc, pupille libre, coque en plastique, paupière en papier. regard de -1 à 1."""
    g=groupe('oeil',parent=parent); g.matrix_local=M; B,N,D,P=mats; a=lambda k:r*k
    tour('blanc',[(0,a(.10)),(a(.93),a(.10)),(a(.985),a(.075)),(r,a(.03)),(r,0),(0,0)],B,64,g,angle=30); k=pupille; m=r*(1-k)*.90; x,y=regard; l=math.hypot(x,y); x,y=(x/l,y/l) if l>1 else (x,y)
    p=tour('pupille',[(0,a(.19)),(a(k*.80),a(.185)),(a(k*.96),a(.165)),(a(k),a(.14)),(a(k),a(.105)),(0,a(.105))],N,64,g,angle=50); p.location=(x*m,y*m,0)
    prof=[(a(1.0)*math.cos(t),a(.03)+a(.50)*math.sin(t)) for t in np.linspace(0,math.pi/2,22)]; d=tour('coque',[(a(1.045),0),(a(1.045),a(.035)),(a(1.005),a(.05))]+prof[1:],D,72,g,angle=30)
    def volet(nom,bord,dessus):
        vs,fs,nu,nv=[],[],40,14; h=1.075
        for j in range(nv+1):
            f=j/nv; yy=bord+(1-bord)*f if dessus else bord-(1+bord)*f; yy=max(-1,min(1,yy)); lx=math.sqrt(max(0,1-yy*yy))
            for i in range(nu+1): xx=lx*(2*i/nu-1); z=.50*math.sqrt(max(0,1-xx*xx-yy*yy)); vs.append((xx*r*h,yy*r*h,z*r*h+a(.03)))
        for j in range(nv):
            for i in range(nu): q=j*(nu+1)+i; fs.append((q,q+1,q+nu+2,q+nu+1) if dessus else (q,q+nu+1,q+nu+2,q+1))
        o=maille(nom,vs,fs,P,g,doux=True); b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-5); b.to_mesh(o.data); b.free(); modif(o,'SOLIDIFY',thickness=.010,offset=1); modif(o,'BEVEL',width=.0025,segments=2,limit_method='ANGLE',angle_limit=rad(50)); o.rotation_euler=(0,0,incline); return o
    if paupiere>0: volet('paupiere',1-2*paupiere,True)
    if bas>0: volet('paupiere_bas',-1+2*bas,False)
    return g
def yeux_mats(teinte): return (matiere('oeil_blanc','#f4f2ea',.42,Specular_IOR_Level=.4),matiere('oeil_noir','#08080a',.22,Coat_Weight=.6),plastique_clair(),papier('paupiere',None,teinte,froisse=.12,trans=.1))
def sourcil(M,mat,l=.26,ep=.052,arc=.035,parent=None,effile=.55):
    n=7; o=decoupe('sourcil',[(-l/2+l*i/n,arc*(1-(2*i/n-1)**2),-l/2+l*(i+1)/n,arc*(1-(2*(i+1)/n-1)**2),ep/2*(1-(1-effile)*abs(2*(i+.5)/n-1))) for i in range(n)],mat,.012,parent,fond=.01,pas=.004,biseau=.003); o.matrix_local=M; return o
def pince(loc,mat,acier,parent=None,w=.27,h=.16,d=.20,rz=0.,rx=0.):
    """pince à dessin en guise de chaussure : corps en tôle peinte, anses en fil d'acier"""
    g=groupe('pince',loc,rz,parent); g.rotation_euler=(rx,0,rz); r=.022; pr=[]
    for cx,cz,a0,a1 in ((-d/2+r,r,math.pi,1.5*math.pi),(d/2-r,r,1.5*math.pi,TAU)): pr+=[(cx+r*math.cos(t),cz+r*math.sin(t)) for t in np.linspace(a0,a1,7)]
    pr+=[(.020,h),(.030,h+.016),(-.030,h+.016),(-.020,h)]; k=len(pr); vs=[(x,y,z) for x in(-w/2,w/2) for y,z in pr]; fs=[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]+[tuple(range(k))[::-1],tuple(range(k,2*k))]
    o=maille('corps',vs,fs,mat,g,doux=True); modif(o,'BEVEL',width=.006,segments=3,limit_method='ANGLE',angle_limit=rad(35)); o.data.set_sharp_from_angle(angle=rad(40))
    for s in(-1,1): y0,y1=s*.030,s*(d/2+.012); fil('anse',[(-.045,y0,h+.02),(-.075,y0+s*.02,h-.01),(-.085,(y0+y1)/2+s*.012,h*.55),(-.055,y1+s*.008,.05),(0,y1+s*.016,.028),(.055,y1+s*.008,.05),(.085,(y0+y1)/2+s*.012,h*.55),(.075,y0+s*.02,h-.01),(.045,y0,h+.02)],.0085,acier,g)
    return g
def piece(mat,r=.125,ep=.022,parent=None):
    o=tour('piece',[(0,ep/2-.002),(r*.86,ep/2-.002),(r*.885,ep/2),(r*.97,ep/2),(r,ep/2-.003),(r,-ep/2+.003),(r*.97,-ep/2),(r*.885,-ep/2),(r*.86,-ep/2+.002),(0,-ep/2+.002)],mat,72,parent,angle=25); return o
def metal_piece(nom,couleur,relief,rug=.24):
    m,A=neuve(nom); tc=A('TexCoord'); mp=A('Mapping',Vector=tc.outputs['Object'],Scale=(4.0,4.0,4.0),Location=(.5,.5,0)); im=A.image(relief,'Non-Color',Vector=mp,_extension='EXTEND'); b=A('Bump',Strength=.9,Distance=.012,Height=im.outputs[0]); n=A('TexNoise',Vector=tc.outputs['Object'],Scale=14.,Detail=6.)
    c=A.mele(A.plage(n,.45,.75,0,.55).outputs[0],lin(couleur),tuple(v*.38 for v in lin(couleur)[:3])+(1,)); c=A.mele(A.plage(im.outputs[0],.2,.5,.55,0).outputs[0],c,tuple(v*.32 for v in lin(couleur)[:3])+(1,)); A.fin(A('BsdfPrincipled',Base_Color=c,Metallic=1.,Roughness=A.plage(n,.35,.7,rug,rug+.22),Normal=b)); return m

# ------------------------------------------------------------------ lumière, caméra, rendu
def aire(p,v,e,coul='#ffffff',t=1.,t2=None,forme=None,parent=None,**k):
    l=bpy.data.lights.new('aire','AREA'); l.shape=forme or ('RECTANGLE' if t2 else 'DISK'); l.size=t
    if t2: l.size_y=t2
    l.energy=e; l.color=lin(coul)[:3]; o=lien(bpy.data.objects.new('aire',l),parent); o.location=p; o.rotation_euler=(V(v)-V(p)).to_track_quat('-Z','Y').to_euler(); [setattr(l,a,b) for a,b in k.items()]; return o
def spot(p,v,e,coul='#ffffff',angle=40.,doux=.3,t=.05): l=bpy.data.lights.new('spot','SPOT'); l.energy=e; l.color=lin(coul)[:3]; l.spot_size=rad(angle); l.spot_blend=doux; l.shadow_soft_size=t; o=lien(bpy.data.objects.new('spot',l)); o.location=p; o.rotation_euler=(V(v)-V(p)).to_track_quat('-Z','Y').to_euler(); return o
def point(p,e,coul='#ffffff',t=.05): l=bpy.data.lights.new('point','POINT'); l.energy=e; l.color=lin(coul)[:3]; l.shadow_soft_size=t; o=lien(bpy.data.objects.new('point',l)); o.location=p; return o
def soleil(p,v,e,coul='#ffffff',angle=1.): l=bpy.data.lights.new('soleil','SUN'); l.energy=e; l.color=lin(coul)[:3]; l.angle=rad(angle); o=lien(bpy.data.objects.new('soleil',l)); o.location=p; o.rotation_euler=(V(v)-V(p)).to_track_quat('-Z','Y').to_euler(); return o
def ciel(hdr=None,force=.2,teinte=None,tourne=0.,fond=None):
    w=bpy.data.worlds.new('ciel'); bpy.context.scene.world=w; w.use_nodes=True; A=Arbre(w.node_tree); c=None
    if hdr: c=A('TexEnvironment',_image=charge(f'{hdr}/1k.hdr','Linear Rec.709'),Vector=A('Mapping',Vector=A('TexCoord').outputs['Generated'],Rotation=(0,0,tourne))).outputs[0]
    if hdr and teinte: c=A.mele(1.,A('RGBToBW',Color=c).outputs[0],lin(teinte),'MULTIPLY')
    b=A('Background',Color=c or lin(fond or '#000000'),Strength=force); A.l.new(b.outputs[0],A('OutputWorld').inputs[0]); return w
def camera(p,v,focale=50.,net=None,ouverture=.05,lames=7,capteur=36.):
    """ouverture : rayon du diaphragme en unités (plus grand = plus flou)"""
    c=bpy.data.cameras.new('cam'); c.sensor_fit='VERTICAL'; c.sensor_height=capteur; c.lens=focale; o=lien(bpy.data.objects.new('cam',c)); o.location=p; o.rotation_mode='QUATERNION'; o.rotation_quaternion=(V(v)-V(p)).to_track_quat('-Z','Y'); bpy.context.scene.camera=o
    c.clip_start=.01; c.clip_end=500; c.dof.use_dof=ouverture>0; c.dof.focus_distance=(V(net if net is not None else v)-V(p)).dot((V(v)-V(p)).normalized()); c.dof.aperture_fstop=max(1e-4,(focale/1000)/(2*ouverture)) if ouverture>0 else 100; c.dof.aperture_blades=lames; return o
def neuf(): bpy.ops.wm.read_factory_settings(use_empty=True); _im.clear(); return bpy.context.scene
def etalonne(src,out,sat=1.06,ctr=.16,halo=.30,seuil=.72,vign=.30,grain=.012,graine=1):
    """couleurs, halo doux des hautes lumières, bords assombris, grain de pellicule"""
    from PIL import Image,ImageFilter
    im=Image.open(src).convert('RGB'); s=np.asarray(im,np.float32)/255; l=(s@np.array([.2126,.7152,.0722],np.float32))[...,None]; a=l+(s-l)*sat; h,w=a.shape[:2]; hl=np.clip((s-seuil)/(1-seuil),0,1)
    for r,f in((w/110,.45),(w/26,.55)): g=np.asarray(Image.fromarray((hl*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)),np.float32)/255; a=1-(1-np.clip(a,0,1))*(1-g*halo*f)
    y,x=np.mgrid[0:h,0:w]; d=((x/w-.5)**2*.9+(y/h-.5)**2); a*=(1-vign*1.3*d)[...,None]; a=np.clip(a,0,1); a=a+(a*a*(3-2*a)-a)*ctr
    if grain: G=np.random.default_rng(graine); n=G.normal(0,1,(h,w,1)).astype(np.float32); a=a+n*grain*(.35+.65*(1-l))
    Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(out,quality=95) if out.endswith('.jpg') else Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(out,compress_level=2)
def rend(out,n=48,ech=.5,taille=(1080,1920),rebonds=(6,3,3,5),vue='AgX',look='AgX - Medium High Contrast',expo=0.,seuil=.02,flou=False,graine=0,gi=False,zone=None,**k):
    S=bpy.context.scene; S.render.engine='CYCLES'; Y=S.cycles; carte(S); Y.samples=n; Y.seed=graine; Y.use_adaptive_sampling=True; Y.adaptive_threshold=.05 if os.environ.get('BROUILLON') else seuil; Y.use_denoising=True; Y.denoiser='OPENIMAGEDENOISE'; Y.denoising_input_passes='RGB_ALBEDO_NORMAL'; Y.denoising_prefilter='FAST' if os.environ.get('BROUILLON') else 'ACCURATE'
    if os.environ.get('VITE'): Y.denoising_quality,Y.denoising_prefilter='BALANCED','FAST' # films : environ 30 % plus rapide, même rendu à l'oeil (comparé le 28 déc.)
    Y.max_bounces,Y.diffuse_bounces,Y.glossy_bounces,Y.transmission_bounces=rebonds; Y.transparent_max_bounces=16; Y.volume_bounces=0; Y.caustics_reflective=Y.caustics_refractive=False; Y.sample_clamp_indirect=6; Y.blur_glossy=.6; Y.use_fast_gi=gi; S.render.use_persistent_data=True
    S.render.use_motion_blur=flou; S.render.threads_mode='AUTO'; S.render.resolution_x,S.render.resolution_y=taille; S.render.resolution_percentage=int(ech*100); S.view_settings.view_transform=vue
    try: S.view_settings.look=look
    except Exception as e: print('look',e)
    if zone: S.render.use_border=True; S.render.use_crop_to_border=True; S.render.border_min_x,S.render.border_max_x,S.render.border_min_y,S.render.border_max_y=zone
    S.view_settings.exposure=expo; S.render.image_settings.file_format='PNG'; S.render.image_settings.compression=15; t=out+'.brut.png'; S.render.filepath=t; t0=time.time(); bpy.ops.render.render(write_still=True); etalonne(t,out,**k); print(f'rendu {time.time()-t0:.0f} s → {out}',flush=True)

# ------------------------------------------------------------------ bouches et mains en papier découpé
def grimace(M,noir,blanc,l=.30,h=.12,parent=None,dents=6,sourire=.02):
    """la grimace « oups » : dents serrées"""
    g=groupe('bouche',parent=parent); g.matrix_local=M; n=9; f=lambda x:sourire*(2*x/l)**2; q=[(-l/2+h/2+(l-h)*i/n,f(-l/2+h/2+(l-h)*i/n),-l/2+h/2+(l-h)*(i+1)/n,f(-l/2+h/2+(l-h)*(i+1)/n)) for i in range(n)]
    decoupe('fond',[(*c,h/2) for c in q],noir,.012,g,fond=.01,pas=.004); d=decoupe('dents',[(*c,h/2-.016) for c in q],blanc,.012,g,fond=.01,pas=.004); d.location.z=.010
    fil('trait',[(-l/2+.02,f(-l/2+.02),.0185),(-l/4,f(l/4),.0185),(0,0,.0185),(l/4,f(l/4),.0185),(l/2-.02,f(l/2-.02),.0185)],.0032,noir,g,res=1)
    for i in range(1,dents): x=-l/2+.03+(l-.06)*i/dents; k=h/2-.018; k*=math.sqrt(max(.15,1-max(0,(abs(x)-(l/2-h/2))/(h/2))**2)); fil('dent',[(x,f(x)-k,.0185),(x,f(x)+k,.0185)],.0028,noir,g,res=1)
    return g
def bouche_o(M,noir,rouge,r=.055,parent=None,haut=1.3): g=groupe('bouche',parent=parent); g.matrix_local=M; decoupe('o',[(0,-r*(haut-1),0,r*(haut-1),r)],noir,.012,g,pas=.004); d=decoupe('langue',[(-r*.35,-r*.75,r*.35,-r*.75,r*.42)],rouge,.010,g,pas=.004); d.location.z=.008; return g
DOIGTS={'ouverte':[(0,0,0,.06,.062),(-.055,.07,-.085,.17,.027),(-.012,.09,-.018,.205,.028),(.035,.085,.055,.185,.027),(.05,.02,.125,.075,.027)],
        'moufle':[(0,0,0,.09,.066),(.045,.02,.115,.085,.028)],'poing':[(-.02,.02,.03,.03,.066),(-.045,.075,.05,.08,.030)],
        'index':[(0,0,0,.05,.060),(-.03,.06,-.035,.235,.027),(.02,.07,.05,.085,.032),(.05,.01,.095,.05,.027)]}
def main(M,forme,mat,parent=None,k=1.,miroir=False): c=[tuple(v*k for v in d) for d in DOIGTS[forme]]; c=[(-a,b,-x,y,r) for a,b,x,y,r in c] if miroir else c; o=decoupe('main',c,mat,.016,parent,fond=.03*k,pas=.004); o.matrix_local=M; return o

def rayon_lumiere(p,v,r0,r1,coul,force=.05,net=2.2,parent=None):
    """poussière dans la lumière : cône presque invisible, plus vif près de la source"""
    p,v=V(p),V(v); d=v-p; bpy.ops.mesh.primitive_cone_add(vertices=96,radius1=r1,radius2=r0,depth=d.length,end_fill_type='NOTHING',location=(p+v)/2,rotation=(-d).to_track_quat('Z','Y').to_euler()); o=bpy.context.object; o.data.shade_smooth(); o.visible_shadow=o.visible_diffuse=o.visible_glossy=False; o.visible_transmission=True
    m,A=neuve('rayon'); lw=A('LayerWeight',Blend=.5); f=A.calc('POWER',A.calc('SUBTRACT',1.,lw.outputs['Facing']),net); z=A('SeparateXYZ',Vector=A('TexCoord').outputs['Object']); h=A.calc('POWER',A.plage(z.outputs[2],-d.length/2,d.length/2,0,1).outputs[0],1.6); n=A('TexNoise',Vector=A('TexCoord').outputs['Object'],Scale=1.3,Detail=3.); k=A.calc('MULTIPLY',A.calc('MULTIPLY',f,h),A.plage(n.outputs[0],.3,.7,.55,1.3).outputs[0]); A.fin(A('AddShader',i0=A('Emission',Color=coul,Strength=A.calc('MULTIPLY',k,force)),i1=A('BsdfTransparent'))); m.cycles.emission_sampling='NONE'; o.data.materials.append(m); return o

def fibres(nom,Q,r,mat,parent=None,pointe=.25):
    """poils, moustache : un seul objet pour des centaines de fibres qui s'affinent"""
    c=bpy.data.curves.new(nom,'CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=1
    for q in Q: q=np.asarray(q); k=len(q); s=c.splines.new('POLY'); s.points.add(k-1); s.points.foreach_set('co',np.c_[q,np.ones(k)].ravel()); s.points.foreach_set('radius',np.linspace(1,pointe,k)); s.use_smooth=True
    c.materials.append(mat); return lien(bpy.data.objects.new(nom,c),parent)
def moustache(M,mat,l=.44,n=230,parent=None,graine=1):
    G=np.random.default_rng(graine); Q=[]
    for i in range(n):
        s=1 if i%2 else -1; t=np.linspace(0,1,14); k=G.uniform(.55,1.)*l/2; y0=G.uniform(-.010,.045); z=G.uniform(.006,.045); x=.004+G.random()*.05+t*k; y=y0+.020*np.sin(t*2.4)-t**1.6*G.uniform(.055,.11)+.055*np.clip(t-.72,0,1)*G.uniform(0,1.6)*4*t; Q.append(np.stack([s*x,y,z*(1-.55*t)+.012*np.sin(t*3+G.random()*2)],1))
    o=fibres('moustache',Q,.0042,mat,parent); o.matrix_local=M; return o
def cils(M,r,mat,n=5,parent=None,l=.42):
    """faux cils en papier, au bord de la paupière"""
    g=groupe('cils',parent=parent); g.matrix_local=M
    for i in range(n): a=rad(90+(i-(n-1)/2)*24); p=V((math.cos(a),math.sin(a),0)); q=p*r*1.02+V((0,0,r*.10)); fil('cil',[q,q+p*r*l*.5+V((0,0,r*.16)),q+p*r*l+V((0,r*.12,r*.26))],r*.045,mat,g,res=2)
    return g
def levres(M,mat,noir,l=.26,parent=None):
    g=groupe('levres',parent=parent); g.matrix_local=M; decoupe('creux',[(-l*.38,0,l*.38,0,l*.055)],noir,.010,g,pas=.003); h=decoupe('haut',[(-l*.46,0,-l*.14,l*.10,l*.050),(-l*.14,l*.10,0,l*.065,l*.055),(0,l*.065,l*.14,l*.10,l*.055),(l*.14,l*.10,l*.46,0,l*.050)],mat,.018,g,fond=.02,pas=.003,biseau=.007); h.location.z=.010; b=decoupe('bas',[(-l*.38,-l*.045,-l*.12,-l*.14,l*.055),(-l*.12,-l*.14,l*.12,-l*.14,l*.080),(l*.12,-l*.14,l*.38,-l*.045,l*.055)],mat,.018,g,fond=.02,pas=.003,biseau=.007); b.location.z=.010; return g
def paillettes(F,mats,n=420,graine=1,r=.013,bord=.055):
    """paillettes collées sur les bords d'une feuille"""
    G=random.Random(graine); me=[]
    for m in mats: d=tour('paillette',[(0,.0012),(r,.0012),(r,-.0012),(0,-.0012)],m,10,angle=30); me.append(d.data); bpy.data.objects.remove(d)
    for i in range(n):
        t=G.random()*2*(F.w+F.h); e=abs(G.gauss(0,bord*.5)); u,v=(t/F.w,e/F.h) if t<F.w else ((F.w-e)/F.w,(t-F.w)/F.h) if t<F.w+F.h else ((t-F.w-F.h)/F.w,1-e/F.h) if t<2*F.w+F.h else (e/F.w,(t-2*F.w-F.h)/F.h)
        o=lien(bpy.data.objects.new('paillette',G.choice(me)),F.o); k=G.uniform(.7,1.3); o.matrix_local=F.cadre(min(.995,max(.005,u)),min(.995,max(.005,v)),.005+G.random()*.006)@Euler((G.gauss(0,.28),G.gauss(0,.28),0)).to_matrix().to_4x4()@Matrix.Diagonal((k,k,1,1))
