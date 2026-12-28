"""Accessoires de réveillon : chapeau, serpentins, confettis, sifflet qui se déroule, bonnet de Noël, feu d'artifice.
Règle de la série : jamais de vert ici, le vert est réservé à Fakto et à MyFakt."""
from accessoires import *
FETE=('#ffcf3a','#ff5d8f','#7c5cff','#ff8a2a','#f6f2ea')
def teintes(): return [papier(f'fete{i}',None,c,froisse=.10,trans=.18) for i,c in enumerate(FETE)]
def _raies(a='#7c5cff',b='#ffcf3a',n=9,W=1400,H=500,pois=None):
    """rayures en biais, avec des pois"""
    im=Image.new('RGB',(W,H),I.hexa(a)[:3]); d=ImageDraw.Draw(im); p=W/n
    for i in range(-2,n+2): d.polygon([(i*p,0),(i*p+p*.46,0),(i*p+p*.46+H*.55,H),(i*p+H*.55,H)],fill=I.hexa(b)[:3])
    if pois: G=random.Random(3); [d.ellipse([x-13,y-13,x+13,y+13],fill=I.hexa(pois)[:3]) for x,y in((G.uniform(0,W),G.uniform(20,H-20)) for _ in range(46))]
    return I._vieillir(im,2,plis=())
def _boule(n,r,ep,mat,parent,loc=(0,0,0),graine=1,cote=1.):
    """pompon : des lamelles qui partent de partout"""
    G=np.random.default_rng(graine); Q=[]
    for _ in range(n): v=G.normal(size=3); v/=np.linalg.norm(v); w=G.normal(size=3)*.25; t=np.linspace(0,1,6)[:,None]; Q.append(v*r*G.uniform(.75,1.05)*t+w*r*t*t)
    o=fibres('pompon',Q,ep,mat,parent,pointe=.7); o.location=loc; return o
def chapeau(M,h=.42,r=.175,parent=None,mats=None):
    """petit chapeau de fête en carton, rayé, un peu cabossé. M : centre de la base, y vers le haut"""
    g=groupe('chapeau',parent=parent); g.matrix_local=M@Matrix.Rotation(rad(-90),4,'X'); n,m=72,16; vs,fs,uv=[],[],[]
    for j in range(m+1):
        z=j/m; q=r*(1-z)+.008
        for i in range(n+1): a=TAU*i/n; k=1+.030*math.sin(3*a+1+z*2)+.018*math.sin(7*a+z*9); vs.append((q*k*math.cos(a),q*k*math.sin(a),h*z)); uv.append((i/n,z))
    fs=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(m) for i in range(n)]
    o=maille('cone',vs,fs,papier('chapeau',_raies(pois='#ff5d8f'),froisse=.18,trans=.10,rug=.45),g,uv=uv); modif(o,'SOLIDIFY',thickness=.007,offset=-1)
    j=(mats or teintes()); G=np.random.default_rng(4); Q=[]
    for i in range(260): a=TAU*i/260+G.uniform(-.02,.02); t=np.linspace(0,1,5)[:,None]; d=np.array([math.cos(a),math.sin(a),G.uniform(-.9,.7)]); w=np.array([-math.sin(a),math.cos(a),0])*G.uniform(-.5,.5); Q.append(np.array([math.cos(a)*r,math.sin(a)*r,.006])+(d*t+w*t*t)*.040)
    fibres('franges',Q,.0030,j[0],g,pointe=.6); _boule(230,.070,.0036,j[0],g,(0,0,h+.02)); return g
def bonnet(M,h=.40,r=.23,parent=None):
    """bonnet de Noël : décembre ne l'a pas encore enlevé. Il retombe sur le côté"""
    g=groupe('bonnet',parent=parent); g.matrix_local=M@Matrix.Rotation(rad(-90),4,'X'); C,_=chemin([(0,0,0),(.00,-.01,h*.45),(.10,-.03,h*.86),(.27,-.06,h*.80),(.36,-.08,h*.48)],40); n=40; vs,fs=[],[]; T=np.gradient(C,axis=0)
    for i,(c,t) in enumerate(zip(C,T)):
        d=V(t).normalized(); N=V((0,1,0)); N=(N-d*N.dot(d)).normalized(); B=d.cross(N); q=r*(1-(i/39)**1.25*.80)
        for k in range(n): a=TAU*k/n; w=q*(1+.05*math.sin(3*a+i*.35)+.03*math.sin(5*a-i*.5)); vs.append(V(c)+N*w*math.cos(a)+B*w*math.sin(a))
    for i in range(39): fs+=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for k in range(n)]
    maille('feutre',vs,fs,photo('feutre_rouge','rough_linen',.5,.5,.006,(.85,1.),teinte=lin('#c4161f')),g); bl=papier('fourrure',None,'#f7f3ea',froisse=.1,trans=.3); G=np.random.default_rng(6); Q=[]
    for i in range(900): a=G.uniform(0,TAU); z=G.uniform(-.045,.050); d=np.array([math.cos(a),math.sin(a),z*7])+G.normal(size=3)*.35; t=np.linspace(0,1,4)[:,None]; Q.append(np.array([math.cos(a)*r*1.02,math.sin(a)*r*1.02,z])+d*t*.050)
    fibres('fourrure',Q,.0026,bl,g,pointe=.4); _boule(380,.075,.0026,bl,g,tuple(C[-1]),5); return g
def serpentin(pts,mat,r=.070,tours=7,larg=.040,parent=None,phase=0.):
    """ruban de papier qui tire-bouchonne le long d'une courbe"""
    n=tours*26+1; q,_=chemin(pts,n); T=np.gradient(q,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; N=np.cross(T[0],(.3,.9,.2)); N/=np.linalg.norm(N); vs,fs,uv=[],[],[]
    for i in range(n):
        N=N-T[i]*N.dot(T[i]); N/=np.linalg.norm(N); B=np.cross(T[i],N); t=i/(n-1); a=TAU*tours*t+phase; k=r*(.55+.45*math.sin(math.pi*min(1,t*1.15))); c=q[i]+(N*math.cos(a)+B*math.sin(a))*k; vs+=[c-T[i]*larg/2,c+T[i]*larg/2]; uv+=[(0,t*tours),(1,t*tours)]
        if i: fs.append((2*i-2,2*i-1,2*i+1,2*i))
    o=maille('serpentin',vs,fs,mat,parent,uv=uv); modif(o,'SOLIDIFY',thickness=.003,offset=0); return o
def confettis(n,x0,x1,y0,y1,mats,z=.001,r=.021,graine=1):
    """ronds de papier tombés n'importe comment"""
    G=random.Random(graine)
    for k,m in enumerate(mats):
        vs,fs=[],[]
        for _ in range(n//len(mats)):
            M=Matrix.Translation((G.uniform(x0,x1),G.uniform(y0,y1),z))@Euler((rad(G.gauss(0,13)),rad(G.gauss(0,13)),G.random()*6)).to_matrix().to_4x4(); q=r*G.uniform(.8,1.15); b=len(vs); P=[M@V((q*math.cos(TAU*i/12),q*math.sin(TAU*i/12),0)) for i in range(12)]; bas=min(p.z for p in P); vs+=[p+V((0,0,z-bas)) for p in P]; fs.append(tuple(range(b,b+12)))
        o=maille('confettis',vs,fs,m,doux=False); modif(o,'SOLIDIFY',thickness=.003,offset=1)
def colle(F,n,mats,graine=1,evite=((.10,.90,.36,.86),(.0,1.,.155,.262),(.55,1.,.24,.40)),r=.020):
    """quelques confettis restés collés sur une feuille, jamais sur le visage ni sur les montants (zones u0,u1,v0,v1)"""
    G=random.Random(graine); i=0
    while i<n:
        u,v=G.uniform(.04,.96),G.uniform(.12,.96)
        if any(a<u<b and c<v<d for a,b,c,d in evite): continue
        o=maille('confetti',[(r*math.cos(TAU*k/12),r*math.sin(TAU*k/12),0) for k in range(12)],[tuple(range(12))],mats[i%len(mats)],F.o,doux=False); modif(o,'SOLIDIFY',thickness=.003,offset=1); o.matrix_local=F.cadre(u,v,.007)@Euler((rad(G.gauss(0,8)),rad(G.gauss(0,8)),0)).to_matrix().to_4x4(); i+=1
def sifflet(M,t=1.,L=.95,larg=.115,parent=None,mats=None):
    """langue de belle-mère. M : repère de la bouche, x dans le sens du souffle, y en haut. t = 1 : déroulée ; t = 0 : enroulée"""
    g=groupe('sifflet',parent=parent); g.matrix_local=M; n=150; s=np.linspace(0,L,n); ds=L/(n-1); droit=.10+(L*.84-.10)*max(0.,min(1.,t)); x,y,a=.10,0.,0.; P=[]
    for i in range(n):
        P.append((x,y,a)); q=s[i]-droit
        if q>0: a+=ds/(.026+.075*(1-q/max(L-droit,.01))**1.0*(.55 if t>.5 else 1.))
        x+=ds*math.cos(a); y+=ds*math.sin(a)
    m,vs,fs,uv=12,[],[],[]
    for i,(x,y,a) in enumerate(P):
        e=.030 if s[i]<droit else max(.0035,.030*math.exp(-(s[i]-droit)/.03)); f=1. if i else .5
        for k in range(m+1): b=TAU*k/m; w=larg/2*math.cos(b)*f; h=e*math.sin(b); vs.append((x-math.sin(a)*h,y+math.cos(a)*h,w)); uv.append((s[i]/L,k/m))
    fs=[(i*(m+1)+k,(i+1)*(m+1)+k,(i+1)*(m+1)+k+1,i*(m+1)+k+1) for i in range(n-1) for k in range(m)]
    c=mats if mats is not None else {} # matières gardées d'une image à l'autre
    if 'langue' not in c: im=Image.new('RGB',(1800,200),I.hexa('#ff5d8f')[:3]); d=ImageDraw.Draw(im); [d.rectangle([i*100,0,i*100+49,200],fill=I.hexa('#ffcf3a')[:3]) for i in range(18)]; c['langue']=papier('langue_fete',im,froisse=.12,trans=.22,rug=.5); c['embout']=matiere('embout','#f4f0e6',.3,Coat_Weight=.4)
    maille('langue',vs,fs,c['langue'],g,uv=uv); o=tour('embout',[(0,-.02),(.026,-.02),(.030,.0),(.024,.09),(.030,.125),(0,.125)],c['embout'],40,g); o.rotation_euler=(0,rad(90),0); return g
def feu_artifice(W=900,H=1300,graine=5):
    """minuit derrière la fenêtre : la nuit, les toits, et le ciel qui éclate en rose et en or"""
    G=np.random.default_rng(graine); im=ciel_nuit(W,H,lune=(3.,3.),graine=2); a=np.asarray(im,np.float32)*np.array([.80,.62,.95],np.float32); B=Image.new('RGB',(W,H)); d=ImageDraw.Draw(B)
    for cx,cy,r,c,n in((.30,.30,.34,(255,96,150),34),(.76,.20,.27,(255,196,70),30),(.60,.47,.22,(176,130,255),26),(.16,.56,.15,(255,150,60),20)):
        for i in range(n):
            b=TAU*(i+G.uniform(-.2,.2))/n; l=r*W*G.uniform(.78,1.06); p=None
            for k in range(26):
                u=k/25; x=cx*W+math.cos(b)*l*u; y=cy*H+math.sin(b)*l*u+l*.20*u*u; f=(.18+.82*u)*(1 if u>.25 else u*3)
                if p: d.line([p,(x,y)],fill=tuple(int(v*f) for v in c),width=int(2+3*u))
                p=(x,y)
            d.ellipse([x-6,y-6,x+6,y+6],fill=(255,250,235))
    b=np.asarray(B,np.float32)+1.5*np.asarray(B.filter(ImageFilter.GaussianBlur(9)),np.float32)+2.6*np.asarray(B.filter(ImageFilter.GaussianBlur(38)),np.float32); toits=(np.asarray(im,np.float32).max(axis=2)<40)&(np.mgrid[0:H,0:W][0]>H*.70); b[toits]*=.10; return Image.fromarray(np.clip(a+b,0,255).astype('uint8'))
BOUQUETS=((-.30,.62,.27,.36,(255,196,70),32,1),(.30,.30,.32,.40,(255,96,150),38,2),(1.05,.80,.50,.27,(176,130,255),30,3),(1.78,.42,.24,.38,(255,150,60),36,4),(2.15,.74,.30,.34,(255,96,150),34,5),(2.72,.26,.44,.30,(255,220,130),30,6),(3.05,.60,.24,.40,(176,130,255),38,7),(3.55,.34,.30,.34,(255,196,70),34,8),(4.00,.70,.36,.36,(255,96,150),36,9),(4.42,.40,.26,.36,(255,150,60),34,10)) # (instant, x, y, taille, couleur, branches, graine)
def eclat(t):
    """lumière des bouquets à l'instant t : (force de 0 à 1, couleur moyenne)"""
    k=[(math.exp(-(t-b[0])/.34)*b[3]/.40,b[4]) for b in BOUQUETS if 0<=t-b[0]<1.6]; f=sum(a for a,_ in k); return min(1.,f),tuple(sum(a*c[i] for a,c in k)/max(f,1e-6)/255 for i in range(3)) if k else (1.,.7,.6)
def ciel_de_fete(t,W=900,H=1300):
    """le même ciel, à l'instant t (secondes) : chaque bouquet s'ouvre, retombe et s'éteint"""
    im=ciel_nuit(W,H,lune=(3.,3.),graine=2); a=np.asarray(im,np.float32)*np.array([.80,.62,.95],np.float32); B=Image.new('RGB',(W,H)); d=ImageDraw.Draw(B); f0,c0=eclat(t)
    for t0,cx,cy,r,c,n,g in BOUQUETS:
        u=t-t0
        if not 0<=u<1.7: continue
        G=np.random.default_rng(g); o=1-math.exp(-u*5.2); vie=max(0.,1-(u/1.7)**1.6)
        for i in range(n):
            b=TAU*(i+G.uniform(-.2,.2))/n; l=r*W*G.uniform(.78,1.06); p=None
            for k in range(22):
                q=k/21; s=max(0.,o-(1-q)*min(.75,.25+u*.55)); x=cx*W+math.cos(b)*l*s; y=cy*H+math.sin(b)*l*s+l*(.10+.42*u)*s*s*min(1.,u*1.4); f=vie*(.10+.90*q**1.5)*(1. if u<.9 or (i*7+k+int(t*24))%3 else .35)
                if p: d.line([p,(x,y)],fill=tuple(int(v*f+(255-v)*f*max(0,.55-u)) for v in c),width=int(2+3.4*q))
                p=(x,y)
            d.ellipse([x-5,y-5,x+5,y+5],fill=tuple(int(v*vie) for v in(255,250,235)))
    b=np.asarray(B,np.float32)+1.5*np.asarray(B.filter(ImageFilter.GaussianBlur(9)),np.float32)+2.6*np.asarray(B.filter(ImageFilter.GaussianBlur(38)),np.float32)+np.array(c0,np.float32)*f0*26; toits=(np.asarray(im,np.float32).max(axis=2)<40)&(np.mgrid[0:H,0:W][0]>H*.70); b[toits]*=.10; return Image.fromarray(np.clip(a+b,0,255).astype('uint8'))
class Pluie:
    """confettis qui tombent en tournoyant. pose(t) : t en secondes depuis le lancer"""
    def __init__(s,n,mats,x=(-1.7,1.5),y=(-2.6,1.4),z=(2.2,6.4),graine=5,r=.024):
        G=np.random.default_rng(graine); s.m,s.r,s.o=mats,r,[]; s.p=np.c_[G.uniform(*x,n),G.uniform(*y,n),G.uniform(*z,n)]; s.v=G.uniform(.85,1.35,n); s.a=G.uniform(0,TAU,(n,3)); s.w=G.uniform(-9,9,(n,3)); s.f=G.uniform(1.4,2.6,n)
    def pose(s,t):
        for o in s.o: d=o.data; bpy.data.objects.remove(o,do_unlink=True); bpy.data.meshes.remove(d)
        s.o=[]; n=len(s.p)
        for k,m in enumerate(s.m):
            vs,fs=[],[]
            for i in range(k,n,len(s.m)):
                z=s.p[i,2]-s.v[i]*t
                if z<.03: continue
                c=V((s.p[i,0]+.16*math.sin(s.f[i]*t*2+s.a[i,0]),s.p[i,1]+.10*math.cos(s.f[i]*t*1.7+s.a[i,1]),z)); M=Matrix.Translation(c)@Euler(tuple(s.a[i]+s.w[i]*t)).to_matrix().to_4x4(); b=len(vs); vs+=[M@V((s.r*math.cos(TAU*q/10),s.r*math.sin(TAU*q/10),0)) for q in range(10)]; fs.append(tuple(range(b,b+10)))
            if fs: o=maille('pluie',vs,fs,m,doux=False); modif(o,'SOLIDIFY',thickness=.003,offset=0); s.o.append(o)
def fanions(txt,x0,x1,y,z,creux=.22,l=.46,h=.58,parent=None,graine=1):
    """guirlande de fanions en papier, une lettre par fanion"""
    G=random.Random(graine); n=len(txt); f=lambda t:z-creux*(1-(2*t-1)**2); fil('ficelle',[(x0+(x1-x0)*t,y,f(t)) for t in np.linspace(0,1,17)],.010,matiere('ficelle','#e9dcc0',.8),parent)
    for i,c in enumerate(txt):
        t=(i+.5)/n; fond=FETE[(i+graine)%4]; im=Image.new('RGB',(460,580),I.hexa(fond)[:3]); d=ImageDraw.Draw(im); d.rectangle([0,0,460,34],fill=tuple(int(v*.82) for v in I.hexa(fond)[:3])); d.text((230,262),c,font=I.pol('affiche',400),fill=(255,250,240) if fond!='#ffcf3a' else (60,34,110),anchor='mm')
        P=[(-l/2,0,0),(l/2,0,0),(l/2,0,-h),(0,-.03,-h*.80),(-l/2,0,-h)]; o=maille('fanion',P,[(0,4,3),(0,3,1),(1,3,2)],papier(f'fanion{graine}{i}',im,froisse=.25,trans=.22),parent,doux=False,uv=[(0,1),(1,1),(1,0),(.5,.20),(0,0)]); modif(o,'SOLIDIFY',thickness=.004,offset=0); o.location=(x0+(x1-x0)*t,y-.012,f(t)-.004); o.rotation_euler=(rad(G.uniform(2,9)),rad(G.uniform(-5,5)+(2*t-1)*-9),rad(G.uniform(-7,7)))
