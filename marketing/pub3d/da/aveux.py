"""Les aveux : une facture parle face caméra dans la salle d'interrogatoire.
image fixe  : python aveux.py <sortie.png> [échelle] [échantillons]
animation   : python aveux.py --film <dossier> <jeu.json> [échelle] [échantillons]   (reprend là où il s'est arrêté)
jeu.json    : {"ips":12,"images":[{"yeux":[x,y],"paup":.2,"sourcils":[a,b,dz],"bouche":"a","mains":"table","corps":[penche,tourne,avance],"lampe":deg,"goutte":0..1}, …]}"""
import json
from ep2_planque import *
def efface(o):
    for c in list(o.children): efface(c)
    d=o.data; bpy.data.objects.remove(o,do_unlink=True)
    if d is not None and d.users==0:
        for t in(bpy.data.meshes,bpy.data.curves,bpy.data.lights):
            if d.name in t and t.get(d.name)==d: t.remove(d); break
def trombone(nom,k,mat,parent=None):
    """trombone en fil d'acier, posé à plat, long de k"""
    r=.13; L=[(-.5,-r*1.0),(.30,-r*1.0),(.44,-r*.55),(.44,r*.55),(.30,r*1.0),(-.34,r*1.0),(-.45,r*.60),(-.45,-r*.22),(-.34,-r*.62),(.18,-r*.62),(.28,-r*.30),(.28,r*.28),(.18,r*.60),(-.18,r*.60)]
    return fil(nom,[(x*k,y*k,.012+.004*(i%2)) for i,(x,y) in enumerate(L)],.0095,mat,parent,res=3)
def goutte(M,r,mat,parent=None):
    """goutte de sueur : elle fait loupe sur l'encre"""
    o=tour('goutte',[(0,r*.62),(r*.34,r*.56),(r*.68,r*.38),(r*.92,r*.14),(r,0),(0,0)],mat,40,parent,angle=80); o.matrix_local=M@Matrix.Diagonal((1,1.28,1,1)); return o
def cavalier(loc,n,rz=0.,k=1.):
    """chevalet jaune numéroté, comme sur les scènes de crime"""
    im=I.Image.new('RGB',(600,760),(250,200,30)); d=I.ImageDraw.Draw(im); d.text((300,350),str(n),font=I.pol('noir',520),fill=(20,20,22),anchor='mm'); d.text((300,690),'pièce à conviction',font=I.pol('gras',52),fill=(20,20,22),anchor='mm'); m=papier('cavalier',im,froisse=.08,trans=.12); g=groupe('cavalier',loc,rz); w,h=.30*k,.38*k
    for s in(-1,1): o=maille('face',[(-w/2,-s*.11*k,0),(w/2,-s*.11*k,0),(w/2,0,h),(-w/2,0,h)],[(0,1,2,3)],m,g,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); modif(o,'SOLIDIFY',thickness=.008)
    return g
def carte_sim(loc,rz=0.,k=1.):
    g=groupe('sim',loc,rz); w,h=.25*k,.36*k; P=[(-w/2,-h/2),(w/2,-h/2),(w/2,h/2-.09*k),(w/2-.09*k,h/2),(-w/2,h/2)]; o=maille('sim',[(x,y,.012) for x,y in P],[tuple(range(5))],matiere('sim','#eef0f4',.35,Coat_Weight=.4),g,doux=False); modif(o,'SOLIDIFY',thickness=.016,offset=-1); modif(o,'BEVEL',width=.004,segments=2)
    im=I.Image.new('RGB',(400,400),(226,178,78)); d=I.ImageDraw.Draw(im)
    for q in([0,133,140,133],[260,133,400,133],[0,266,140,266],[260,266,400,266],[140,0,140,400],[260,0,260,400]): d.line(q,fill=(120,84,26),width=9)
    d.rounded_rectangle([140,110,260,290],24,outline=(120,84,26),width=9); m,A=neuve('puce'); t=A.image(im,Vector=A('TexCoord').outputs['UV']); A.fin(A('BsdfPrincipled',Base_Color=t.outputs[0],Roughness=.2,Metallic=1.)); q=plaque_plate('puce',w*.56,h*.38,.018*k,m,.0135,g); q.location=(0,-h*.10,0); return g
def dossier(loc,rz,titre,num,k=1.):
    """chemise en carton et son étiquette en ruban gravé"""
    g=groupe('dossier',loc,rz); w,h=1.5*k,2.05*k; m=photo('kraft','Cardboard004',.8,.5,.01,(.55,.95),teinte='#d9a566',force=.55)
    for i,(dx,a) in enumerate(((0,0),(.012,.8))): o=bloc('chemise',(-w/2+dx,-h/2,.006+.030*i),(w/2+dx,h/2,.018+.030*i),m,.004,g); o.rotation_euler=(0,0,rad(a))
    f=bloc('feuilles',(-w/2+.03,-h/2+.02,.018),(w/2+.02,h/2-.03,.036),papier('liasse',None,'#f3efe4',froisse=.2),.002,g); e=I.dymo(titre,fond=(18,20,24)); H=.125*k; q=maille('ruban',[(-w*.40,h*.18,.056),(-w*.40+H*e.width/e.height,h*.18,.056),(-w*.40+H*e.width/e.height,h*.18+H,.056),(-w*.40,h*.18+H,.056)],[(0,1,2,3)],None,g,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); q.data.materials.append(ruban_grave('ruban',titre)); modif(q,'SOLIDIFY',thickness=.006,offset=-1)
    im=I.Image.new('RGB',(900,420),(250,247,238)); d=I.ImageDraw.Draw(im); d.rectangle([14,14,886,406],outline=(170,30,30),width=8); d.text((450,130),'AFFAIRE',font=I.pol('affiche',120),fill=(170,30,30),anchor='mm'); d.text((450,280),num,font=I.pol('machine',150),fill=(30,28,30),anchor='mm'); q=maille('etq',[(-w*.40,-h*.12,.054),(-w*.40+.62*k,-h*.12,.054),(-w*.40+.62*k,-h*.12+.29*k,.054),(-w*.40,-h*.12+.29*k,.054)],[(0,1,2,3)],papier('etq_affaire',im,froisse=.1,trans=.05),g,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); return g
def ruban_grave(nom,txt,fond=(18,20,24)):
    im=I.dymo(txt,fond=fond); r=I.dymo(txt,relief=True); m,A=neuve(nom); uv=A('TexCoord').outputs['UV']; t=A.image(im,Vector=uv); b=A.image(r,'Non-Color',Vector=uv); A.fin(A('BsdfPrincipled',Base_Color=t.outputs[0],Roughness=.22,Coat_Weight=.5,Coat_Roughness=.08,Normal=A('Bump',Strength=.8,Distance=.010,Height=b.outputs[0]))); return m
def tasse(loc,k=1.,rz=0.):
    g=groupe('tasse',loc,rz); e=email('email_tasse','#f1ede2',.12); b=email('email_bord','#23508f',.12); R=.27*k; H=.50*k; tour('corps',[(0,.012),(R*.92,.012),(R,.05*k),(R,H-.02),(R*1.045,H),(R*.97,H),(R*.93,H-.04),(R*.93,.05*k),(0,.04*k)],e,72,g); tour('bord',[(R*1.0,H-.022),(R*1.055,H-.008),(R*1.05,H+.010),(R*.96,H+.010),(R*.95,H-.016)],b,72,g); tour('cafe',[(0,H*.80),(R*.935,H*.80),(R*.935,H*.78),(0,H*.78)],matiere('cafe','#1c0d06',.06,Coat_Weight=1.),64,g); fil('anse',[(R*.97,0,H*.82),(R*1.40,0,H*.84),(R*1.62,0,H*.56),(R*1.42,0,H*.26),(R*.98,0,H*.20)],.030*k,e,g,res=5); return g
def decor(titre='LE FORFAIT',num='N° 001',sim=True,chevalet=(1,.80,-.78,-14),mug=True):
    neuf(); ciel('lebombo',.035,'#7f9bd0'); mur=3.4
    m,A=neuve('mur_salle'); tc=A('TexCoord').outputs['Object']; mp=A('Mapping',Vector=tc,Scale=(.24,)*3); d=A.image('painted_plaster_wall/disp.jpg','Non-Color',Vector=mp,_projection='BOX',_projection_blend=.2); z=A('SeparateXYZ',Vector=tc).outputs[2]; n=A('TexNoise',Vector=tc,Scale=1.1,Detail=8.,Roughness=.65); haut=A.rampe(n.outputs[0],(.30,'#33475f'),(.55,'#405873'),(.75,'#4c6683')); bas=A.rampe(n.outputs[0],(.30,'#141f2e'),(.60,'#1c2a3c'),(.80,'#223349')); s=A.calc('GREATER_THAN',z,.98); l=A.calc('LESS_THAN',A.calc('ABSOLUTE',A.calc('SUBTRACT',z,.98)),.030); c=A.mele(l,A.mele(s,bas.outputs[0],haut.outputs[0]),lin('#d8ceb4')); A.fin(A('BsdfPrincipled',Base_Color=c,Roughness=A.plage(n,.3,.7,.30,.62),Normal=A('Bump',Strength=.55,Distance=.03,Height=d.outputs[0]))); bloc('mur',(-7,mur,-3),(7,mur+.2,7),m,0)
    # la table en métal rayé
    m,A=neuve('table'); tc=A('TexCoord').outputs['Object']; r1=A('TexNoise',Vector=A('Mapping',Vector=tc,Rotation=(0,0,.5),Scale=(1.2,26.,1.)),Scale=2.2,Detail=6.,Roughness=.7); r2=A('TexNoise',Vector=A('Mapping',Vector=tc,Rotation=(0,0,-.35),Scale=(30.,1.0,1.)),Scale=1.7,Detail=5.,Roughness=.7); g=A('TexNoise',Vector=tc,Scale=1.6,Detail=5.); ray=A.calc('MAXIMUM',A.plage(r1.outputs[0],.60,.66,0,1).outputs[0],A.plage(r2.outputs[0],.62,.67,0,1).outputs[0]); A.fin(A('BsdfPrincipled',Base_Color=A.mele(ray,A.rampe(g.outputs[0],(.3,'#56636b'),(.7,'#75838b')).outputs[0],lin('#b9c4ca')),Metallic=1.,Roughness=A.calc('ADD',A.plage(g.outputs[0],.3,.7,.22,.40).outputs[0],A.calc('MULTIPLY',ray,.12)),Normal=A('Bump',Strength=.18,Distance=.006,Height=ray)))
    bloc('plateau',(-3.4,-3.6,-.10),(3.4,.42,0),m,.035); bloc('chant',(-3.42,-3.62,-.17),(3.42,.44,-.045),matiere('chant','#2a3136',.35,1.),.02)
    # la lampe, seule lumière de la pièce
    L=groupe('lampe',(0,-.35,5.4)); fil('cordon',[(0,0,0),(0,0,-1.0),(0,0,-2.0)],.020,matiere('cordon','#15161a',.6),L,doux=False); ab=matiere('abat_jour','#173a33',.18,Coat_Weight=.8); ab2=matiere('abat_int','#f4efe2',.35); P=[(.075,-1.95),(.095,-2.08),(.20,-2.16),(.42,-2.30),(.60,-2.52),(.645,-2.66)]; tour('abat',P,ab,96,L); tour('abat_dedans',[(x-.014,z-.008) for x,z in P][::-1],ab2,96,L); tour('ourlet',[(.632,-2.655),(.655,-2.655),(.655,-2.680),(.632,-2.680)],matiere('laiton_l','#caa04a',.25,1.),96,L); tour('douille',[(0,-1.93),(.080,-1.95),(.080,-2.14),(0,-2.14)],matiere('laiton_d','#caa04a',.25,1.),48,L)
    b=tour('ampoule',[(.040,-2.14),(.060,-2.24),(.125,-2.36),(.140,-2.46),(.105,-2.57),(0,-2.62)],lueur('ampoule','#ffd9a0',34.),48,L); b.visible_shadow=False
    s=spot((0,0,-2.44),(0,0,-9),1050,'#ffe0b0',98,.45,.12); s.parent=L; s.rotation_euler=(0,0,0); q=rayon_lumiere((0,0,-2.60),(0,.1,-6.0),.55,2.2,'#ffe2b4',.022,1.5); q.parent=L; q.matrix_parent_inverse=Matrix()
    # indices sur la table
    cavalier((chevalet[1],chevalet[2],0),chevalet[0],rad(chevalet[3]),.98); sim and carte_sim((.60,-1.10,0),rad(30),.95); dossier((.64,-2.30,0),rad(10),titre,num,.92); mug and tasse((1.10,.02,0),.80,rad(-20)); T=matiere('trombone','#cfd3d8',.16,1.)
    for i,(x,y,a,k) in enumerate(((-.235,-.60,-7,.31),(-.008,-.63,9,.31),(.225,-.60,-8,.31))): o=trombone('trombone',k,T); o.location=(x,y,.004); o.rotation_euler=(rad(10*(-1)**i),0,rad(a))
    for x,y,a in((.42,-1.62,40),(-.40,-1.90,-25)): o=trombone('perdu',.26,T); o.location=(x,y,0); o.rotation_euler=(0,0,rad(a))
    # le détective, de dos, au premier plan
    f=fakto((-.76,-1.22,0),.46,rad(66),'enquete',bras=[[(-.36,-.04,.50),(-.46,-.12,.40),(-.38,-.24,.32)],[(.36,-.04,.52),(.44,-.16,.46),(.34,-.30,.42)]],lampe=0,force=1.6,regard=(.4,.5)); point((-.46,-1.05,.30),2.4,'#22ff88',.18).visible_camera=False
    # contre-jours froids, un peu de face
    aire((3.4,2.6,2.8),(0,.4,1.0),95,'#7fa6ff',1.1); aire((-3.4,2.4,2.4),(0,.4,1.0),46,'#7fa6ff',1.1); aire((.7,-4.6,2.3),(0,.3,1.0),135,'#fff0de',1.8).visible_glossy=False; aire((0,-3.3,.35),(0,.4,1.05),16,'#ffe6cc',.8); aire((0,1.4,3.9),(0,mur,2.2),26,'#9fb8e8',1.2)
    return L
FACE=dict(quoi='mobile',titre='MOBILE',accent='#2f7de0',clair='#6ea6ee',graine=3,w=1.34,h=1.88,z=-.30,lignes=['Forfait 100 Go','Appels illimités','SMS illimités','Option « musique »'],total='20,00 €',mot='20 € ?!',cafe=False)
class Suspect:
    """un personnage qu'on repose à chaque image, comme en stop motion : corps, yeux, sourcils, bouche et mains remplacés"""
    def __init__(s,**d):
        s.d={**FACE,**d}; d=s.d; im=I.facture(d['quoi'],d['titre'],d['accent'],d['graine'],lignes=d['lignes'],mot=d['mot'],cafe=d['cafe'],total=d.get('total','••,•• €'),montants=d.get('montants'),barre=d.get('barre')); s.mats=[papier('corps',im),papier('tranche',None,'#fbf8f0',froisse=.1)]
        s.M=dict(accent=papier('accent',None,d['clair'],froisse=.25),blanc=papier('gant',None,'#ebe6da',froisse=.25,trans=.12),noir=matiere('encre','#141216',.8),rouge=papier('langue',None,'#cf4244',froisse=.1),laiton=matiere('laiton','#d9a441',.22,1.),eau=plastique_clair('eau',.01,1.33)); s.E=yeux_mats(d['clair']); s.G=None
    BRAS=dict(table=([(.86,-.10,.52),(.72,-.42,.36),(.30,-.90,.355)],(8,0,64),'moufle'),levees=([(.88,-.10,.80),(1.00,-.24,1.02),(.92,-.34,1.32)],(90,-8,0),'ouverte'),mi=([(.88,-.10,.62),(1.0,-.34,.66),(.88,-.56,.92)],(74,-6,8),'ouverte'),
        epaules=([(.88,-.10,.64),(1.06,-.24,.66),(1.16,-.40,.90)],(72,-42,0),'ouverte'),coeur=([(.86,-.14,.52),(.76,-.36,.50),(.34,-.38,.66)],(90,72,0),'moufle'),nuque=([(.90,.00,.92),(1.14,.06,1.16),(.86,.12,1.50)],(90,58,0),'moufle'),
        joues=([(.90,-.20,.58),(.94,-.48,.74),(.575,-.44,.93)],(90,16,0),'ouverte'),index=([(.86,-.14,.58),(.92,-.42,.66),(.62,-.80,.86)],(62,24,10),'index'))
    def _bras(s,b):
        if isinstance(b,str): p,r,f=s.BRAS[b]; return [V(q) for q in p],list(r),f
        a,c,t=b; (p,r,f),(q,w,g)=s.BRAS[a],s.BRAS[c]; return [V(x).lerp(V(y),t)+V((.10*math.sin(math.pi*t),-.05*math.sin(math.pi*t),0)) for x,y in zip(p,q)],[x+(y-x)*t for x,y in zip(r,w)],g if t>.5 else f
    def pose(s,yeux=(0,0),paup=.0,sourcils=(16,-14,0.),bouche='dents',mains='table',corps=(0.,0.,0.),goutte_=None,pupille=.42,grand=1.,haut=0.,ecrase=0.,lunettes=None,chaine=0,**_):
        if s.G: efface(s.G)
        d=s.d; w,h=d['w'],d['h']; pe,to,av=corps; s.G=groupe('suspect',(0,.62-av*.55,haut),rad(to)); s.G.scale=(1+.5*ecrase,1,1-ecrase); F=Feuille('corps',None,w,h,d['graine'],parent=s.G,penche=pe,mats=s.mats,courbe=.34+.10*av); F.o.location=(0,0,d['z']); F.o.rotation_euler=(rad(-3+13*av),0,0); F.g,F.M,F.G=F.o,dict(s.M,blanc=s.M.get('gant',s.M['blanc'])),s.G; p=(paup,paup) if not isinstance(paup,(list,tuple)) else paup
        for (u,v,r),q in zip(((.32,.672,.236),(.685,.685,.212)),p): oeil(F.cadre(u,v,.004),r*grand,yeux,q,s.E,F.o,pupille=pupille/grand)
        a,b,dz=sourcils; sourcil(F.cadre(.295,.846+dz,.014,rad(a)),s.M['noir'],.33,.062,.034,F.o); sourcil(F.cadre(.71,.854+dz,.014,rad(b)),s.M['noir'],.30,.060,.032,F.o); m=F.cadre(.5,.492,.010); N,B,R=s.M['noir'],s.M['blanc'],s.M['rouge']
        if bouche=='dents': grimace(m,N,B,.46,.165,F.o)
        elif bouche=='rire': grimace(m,N,B,.50,.150,F.o,sourire=.07)
        elif bouche=='e': grimace(m,N,B,.36,.115,F.o,sourire=.03)
        elif bouche=='o': bouche_o(m,N,R,.084,F.o)
        elif bouche=='a': bouche_o(m,N,R,.128,F.o,1.45)
        elif bouche=='cri': bouche_o(m,N,R,.150,F.o,1.70)
        elif bouche=='u': bouche_o(m,N,R,.056,F.o,1.1)
        elif bouche in('m','triste'): l=.24; k=.022*(1 if bouche=='m' else -1); decoupe('trait',[(-l/2+l*i/7,-k*(1-(2*i/7-1)**2),-l/2+l*(i+1)/7,-k*(1-(2*(i+1)/7-1)**2),.017) for i in range(7)],N,.012,F.o,fond=.008,pas=.003).matrix_local=m
        bpy.context.view_layer.update(); G_,D_=mains if isinstance(mains,(list,tuple)) and len(mains)==2 else (mains,mains)
        for cote,b in((1,D_),(-1,G_)): q,r,f=s._bras(b); bras(F,.955 if cote>0 else .045,.44,[(x*cote,y,z) for x,y,z in q],f,(r[0],r[1]*cote,r[2]*cote),cote<0,k=1.32,larg=.150,pas=.050)
        for u,v,r in((.095,.775,.040),(.925,.80,.034),(.075,.885,.026),(.915,.70,.022)): goutte(F.cadre(u,v,.005),r,s.M['eau'],F.o)
        if goutte_ is not None: goutte(F.cadre(.10+.004*math.sin(goutte_*9),.90-.42*goutte_,.005),.040,s.M['eau'],F.o)
        if lunettes is not None: s._lunettes(F,lunettes)
        if chaine: s._chaine(F)
        return F
    def _lunettes(s,F,t):
        """lunettes de soleil : t = hauteur au-dessus du nez (0 = posées, négatif = elles glissent)"""
        if 'verre_noir' not in s.M: s.M['verre_noir']=matiere('verre_noir','#08080b',.30,Specular_IOR_Level=.10); s.M['or']=matiere('or_chaine','#f2b22e',.34,.45)
        M=F.cadre(.50,.648+t*.30,.150,rad(-1.5)); g=groupe('lunettes',parent=F.o); g.matrix_local=M@Matrix.Scale(1.24,4); decoupe('verres',[(-.42,.10,-.10,.10,.060),(-.40,.02,-.14,.02,.135),(-.34,-.07,-.20,-.07,.085),(.10,.10,.42,.10,.060),(.14,.02,.40,.02,.135),(.20,-.07,.34,-.07,.085),(-.12,.10,.12,.10,.040)],s.M['verre_noir'],.045,g,fond=.03,pas=.005,biseau=.014)
        bl=s.M.setdefault('reflet',matiere('reflet','#dfe6ef',.9))
        for x in(0,.54): # reflets de dessin animé, découpés dans du papier blanc
            q=decoupe('reflet',[(-.415+x,-.035,-.335+x,.095,.017)],bl,.006,g,pas=.004,biseau=0); q.location.z=.030; q=decoupe('reflet',[(-.350+x,-.055,-.262+x,.088,.008)],bl,.006,g,pas=.003,biseau=0); q.location.z=.030
        for x in(-1,1): fil('branche',[(x*.50,.12,-.01),(x*.62,.11,-.10),(x*.66,.09,-.26)],.018,s.M['or'],g,res=3)
    def _chaine(s,F):
        if 'or' not in s.M: s.M['or']=matiere('or_chaine','#f2b22e',.34,.45)
        n=26
        for i in range(n+1):
            a=math.pi*(i/n); u=.5-.40*math.cos(a); v=.435-.150*math.sin(a); M=F.cadre(u,v,.030,math.atan2(-.150*math.cos(a)*F.h,.40*math.sin(a)*F.w)); t=groupe('maillon',parent=F.o); t.matrix_local=M; fil('anneau',[(.030*math.cos(q),.019*math.sin(q),.008*(-1)**i) for q in np.linspace(0,TAU,13)[:-1]],.0085,s.M['or'],t,ferme=True,res=2,doux=False)
        M=F.cadre(.5,.262,.045); p=piece(s.M['or'],.135,.030,F.o); p.matrix_local=M # médaillon « € »
        e=decoupe('euro',[(.012+.052*math.cos(q),.066*math.sin(q),.012+.052*math.cos(q+.45),.066*math.sin(q+.45),.0125) for q in np.arange(.85,5.0,.45)]+[(-.074,.018,.022,.018,.0085),(-.074,-.018,.016,-.018,.0085)],matiere('noir_e','#241603',.45),.010,F.o,fond=.004,pas=.003,biseau=.002); e.matrix_local=M@Matrix.Translation((0,0,.034))
CAM=(0,-5.35,1.36)
VISE=(0,0,.895)
def cadrage(): return camera(CAM,VISE,44.5,(0,.30,1.05),.024)
def scan():
    """la ligne verte de MyFakt qui descend sur le papier"""
    b=aire((0,-.62,1.2),(0,1,1.2),1,'#3dffa0',2.2,.022); b.visible_camera=False; h=aire((0,-3.4,1.6),(0,.4,1.0),1,'#22ff88',1.6); return b,h
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='--film':
        D,J=sys.argv[2:4]; e=float(sys.argv[4]) if len(sys.argv)>4 else .5; q=int(sys.argv[5]) if len(sys.argv)>5 else 20; os.makedirs(D,exist_ok=True); L=decor(); S=Suspect(); cadrage(); C=bpy.context.scene.camera; c0,v0=V(CAM),V(VISE); b,h=scan(); lum=[(l,l.data.energy) for l in bpy.data.objects if l.type=='LIGHT' and l not in(b,h)]; jeu=json.load(open(J))['images']; P=int(os.environ.get('PAS','1'))
        for i in range(int(os.environ.get('DEB','0')),len(jeu),P):
            k=jeu[i]; o=f'{D}/{i:04d}.png'
            if os.path.exists(o): continue
            S.pose(**{('goutte_' if a=='goutte' else a):x for a,x in k.items()}); L.rotation_euler=(rad(k.get('lampe',0)*.30),rad(k.get('lampe',0)),0); z=k.get('zoom',0.); dv=V((0,0,.04*z)); C.location=c0.lerp(v0,z)+dv*2; R_=(v0+dv-C.location); C.rotation_quaternion=R_.to_track_quat('-Z','Y'); C.data.dof.focus_distance=(V((0,.30,1.05))-C.location).dot(R_.normalized()); f=k.get('noirceur',0.)
            for l,w in lum: l.data.energy=w*(1-f)
            y=k.get('scan'); b.hide_render=h.hide_render=y is None
            if y is not None: b.location.z=1.62-1.75*y; b.data.energy=150; h.data.energy=17*k.get('halo_scan',1.)
            rend(o+'.t.png',q,e,expo=.10,graine=i); os.remove(o+'.t.png.brut.png'); os.replace(o+'.t.png',o)
    else:
        L=decor(); S=Suspect(); S.pose((.0,.08),.10,(20,-18,.006),'dents','table',(.03,-3,.10),.45); L.rotation_euler=(0,rad(4),0); cadrage(); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=.10,zone=tuple(map(float,Z.split(','))) if Z else None)
