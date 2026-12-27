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
    f=bloc('feuilles',(-w/2+.03,-h/2+.02,.018),(w/2+.02,h/2-.03,.036),papier('liasse',None,'#f3efe4',froisse=.2),.002,g); e=I.dymo(titre,fond=(18,20,24)); H=.17*k; q=maille('ruban',[(-w*.40,h*.18,.056),(-w*.40+H*e.width/e.height,h*.18,.056),(-w*.40+H*e.width/e.height,h*.18+H,.056),(-w*.40,h*.18+H,.056)],[(0,1,2,3)],None,g,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); q.data.materials.append(ruban_grave('ruban',titre)); modif(q,'SOLIDIFY',thickness=.006,offset=-1)
    im=I.Image.new('RGB',(900,420),(250,247,238)); d=I.ImageDraw.Draw(im); d.rectangle([14,14,886,406],outline=(170,30,30),width=8); d.text((450,130),'AFFAIRE',font=I.pol('affiche',120),fill=(170,30,30),anchor='mm'); d.text((450,280),num,font=I.pol('machine',150),fill=(30,28,30),anchor='mm'); q=maille('etq',[(-w*.40,-h*.12,.054),(-w*.40+.62*k,-h*.12,.054),(-w*.40+.62*k,-h*.12+.29*k,.054),(-w*.40,-h*.12+.29*k,.054)],[(0,1,2,3)],papier('etq_affaire',im,froisse=.1,trans=.05),g,doux=False,uv=[(0,0),(1,0),(1,1),(0,1)]); return g
def ruban_grave(nom,txt,fond=(18,20,24)):
    im=I.dymo(txt,fond=fond); r=I.dymo(txt,relief=True); m,A=neuve(nom); uv=A('TexCoord').outputs['UV']; t=A.image(im,Vector=uv); b=A.image(r,'Non-Color',Vector=uv); A.fin(A('BsdfPrincipled',Base_Color=t.outputs[0],Roughness=.22,Coat_Weight=.5,Coat_Roughness=.08,Normal=A('Bump',Strength=.8,Distance=.010,Height=b.outputs[0]))); return m
def tasse(loc,k=1.,rz=0.):
    g=groupe('tasse',loc,rz); e=email('email_tasse','#f1ede2',.12); b=email('email_bord','#23508f',.12); R=.27*k; H=.50*k; tour('corps',[(0,.012),(R*.92,.012),(R,.05*k),(R,H-.02),(R*1.045,H),(R*.97,H),(R*.93,H-.04),(R*.93,.05*k),(0,.04*k)],e,72,g); tour('bord',[(R*1.0,H-.022),(R*1.055,H-.008),(R*1.05,H+.010),(R*.96,H+.010),(R*.95,H-.016)],b,72,g); tour('cafe',[(0,H*.80),(R*.935,H*.80),(R*.935,H*.78),(0,H*.78)],matiere('cafe','#1c0d06',.06,Coat_Weight=1.),64,g); fil('anse',[(R*.97,0,H*.82),(R*1.40,0,H*.84),(R*1.62,0,H*.56),(R*1.42,0,H*.26),(R*.98,0,H*.20)],.030*k,e,g,res=5); return g
def decor():
    neuf(); ciel('lebombo',.035,'#7f9bd0'); mur=3.4
    m,A=neuve('mur_salle'); tc=A('TexCoord').outputs['Object']; mp=A('Mapping',Vector=tc,Scale=(.24,)*3); d=A.image('painted_plaster_wall/disp.jpg','Non-Color',Vector=mp,_projection='BOX',_projection_blend=.2); z=A('SeparateXYZ',Vector=tc).outputs[2]; n=A('TexNoise',Vector=tc,Scale=1.1,Detail=8.,Roughness=.65); haut=A.rampe(n.outputs[0],(.30,'#33475f'),(.55,'#405873'),(.75,'#4c6683')); bas=A.rampe(n.outputs[0],(.30,'#141f2e'),(.60,'#1c2a3c'),(.80,'#223349')); s=A.calc('GREATER_THAN',z,1.62); l=A.calc('LESS_THAN',A.calc('ABSOLUTE',A.calc('SUBTRACT',z,1.62)),.030); c=A.mele(l,A.mele(s,bas.outputs[0],haut.outputs[0]),lin('#d8ceb4')); A.fin(A('BsdfPrincipled',Base_Color=c,Roughness=A.plage(n,.3,.7,.30,.62),Normal=A('Bump',Strength=.55,Distance=.03,Height=d.outputs[0]))); bloc('mur',(-7,mur,-3),(7,mur+.2,7),m,0)
    # la table en métal rayé
    m,A=neuve('table'); tc=A('TexCoord').outputs['Object']; r1=A('TexNoise',Vector=A('Mapping',Vector=tc,Rotation=(0,0,.5),Scale=(1.2,26.,1.)),Scale=2.2,Detail=6.,Roughness=.7); r2=A('TexNoise',Vector=A('Mapping',Vector=tc,Rotation=(0,0,-.35),Scale=(30.,1.0,1.)),Scale=1.7,Detail=5.,Roughness=.7); g=A('TexNoise',Vector=tc,Scale=1.6,Detail=5.); ray=A.calc('MAXIMUM',A.plage(r1.outputs[0],.60,.66,0,1).outputs[0],A.plage(r2.outputs[0],.62,.67,0,1).outputs[0]); A.fin(A('BsdfPrincipled',Base_Color=A.mele(ray,A.rampe(g.outputs[0],(.3,'#56636b'),(.7,'#75838b')).outputs[0],lin('#b9c4ca')),Metallic=1.,Roughness=A.calc('ADD',A.plage(g.outputs[0],.3,.7,.22,.40).outputs[0],A.calc('MULTIPLY',ray,.12)),Normal=A('Bump',Strength=.18,Distance=.006,Height=ray)))
    bloc('plateau',(-3.4,-3.6,-.10),(3.4,.42,0),m,.035); bloc('chant',(-3.42,-3.62,-.17),(3.42,.44,-.045),matiere('chant','#2a3136',.35,1.),.02)
    # la lampe, seule lumière de la pièce
    L=groupe('lampe',(0,-.35,5.4)); fil('cordon',[(0,0,0),(0,0,-1.0),(0,0,-2.0)],.020,matiere('cordon','#15161a',.6),L,doux=False); ab=matiere('abat_jour','#173a33',.18,Coat_Weight=.8); ab2=matiere('abat_int','#f4efe2',.35); P=[(.075,-1.95),(.095,-2.08),(.20,-2.16),(.42,-2.30),(.60,-2.52),(.645,-2.66)]; tour('abat',P,ab,96,L); tour('abat_dedans',[(x-.014,z-.008) for x,z in P][::-1],ab2,96,L); tour('ourlet',[(.632,-2.655),(.655,-2.655),(.655,-2.680),(.632,-2.680)],matiere('laiton_l','#caa04a',.25,1.),96,L); tour('douille',[(0,-1.93),(.080,-1.95),(.080,-2.14),(0,-2.14)],matiere('laiton_d','#caa04a',.25,1.),48,L)
    b=tour('ampoule',[(.040,-2.14),(.060,-2.24),(.125,-2.36),(.140,-2.46),(.105,-2.57),(0,-2.62)],lueur('ampoule','#ffd9a0',34.),48,L); b.visible_shadow=False
    s=spot((0,0,-2.44),(0,0,-9),900,'#ffe0b0',98,.45,.12); s.parent=L; s.rotation_euler=(0,0,0); q=rayon_lumiere((0,0,-2.60),(0,.1,-6.0),.55,2.2,'#ffe2b4',.022,1.5); q.parent=L; q.matrix_parent_inverse=Matrix()
    # indices sur la table
    cavalier((1.12,-.62,0),1,rad(-16),1.05); carte_sim((.80,-1.05,0),rad(28),1.05); dossier((1.16,-2.05,0),rad(14),'LE FORFAIT','N° 001'); tasse((-1.42,-.22,0),.92,rad(150)); T=matiere('trombone','#cfd3d8',.16,1.)
    for i,(x,y,a,k) in enumerate(((-.27,-.545,-6,.24),(-.10,-.575,12,.24),(.075,-.578,-10,.24),(.245,-.548,8,.24))): o=trombone('trombone',k,T); o.location=(x,y,.004); o.rotation_euler=(rad(10*(-1)**i),0,rad(a))
    for x,y,a in((.42,-1.62,40),(-.40,-1.90,-25)): o=trombone('perdu',.26,T); o.location=(x,y,0); o.rotation_euler=(0,0,rad(a))
    # le détective, de dos, au premier plan
    f=fakto((-1.00,-1.62,0),.50,rad(152),'enquete',bras=[[(-.36,-.04,.50),(-.46,-.10,.40),(-.47,-.14,.28)],[(.36,-.04,.52),(.48,-.12,.50),(.46,-.26,.56)]],lampe=0,force=1.6); point((-.80,-1.15,.35),3.2,'#22ff88',.18).visible_camera=False
    # contre-jours froids, un peu de face
    aire((3.4,2.6,2.8),(0,.4,1.0),95,'#7fa6ff',1.1); aire((-3.4,2.4,2.4),(0,.4,1.0),46,'#7fa6ff',1.1); aire((.5,-4.9,2.5),(0,.3,1.0),46,'#ffeeda',2.0); aire((0,1.4,3.9),(0,mur,2.2),26,'#9fb8e8',1.2)
    return L
FACE=dict(quoi='mobile',titre='MOBILE',accent='#2f7de0',clair='#6ea6ee',graine=3,w=1.34,h=1.88,z=-.30,lignes=['Forfait 200 Go','Utilisé : 12 Go','Appels illimités','Option « musique »'],mot='12 Go ??',cafe=False)
class Suspect:
    """un personnage qu'on repose à chaque image, comme en stop motion : corps, yeux, sourcils, bouche et mains remplacés"""
    def __init__(s,**d):
        s.d={**FACE,**d}; d=s.d; im=I.facture(d['quoi'],d['titre'],d['accent'],d['graine'],lignes=d['lignes'],mot=d['mot'],cafe=d['cafe']); s.mats=[papier('corps',im),papier('tranche',None,'#fbf8f0',froisse=.1)]
        s.M=dict(accent=papier('accent',None,d['clair'],froisse=.25),blanc=papier('gant',None,'#ebe6da',froisse=.25,trans=.12),noir=matiere('encre','#141216',.8),rouge=papier('langue',None,'#cf4244',froisse=.1),laiton=matiere('laiton','#d9a441',.22,1.),eau=plastique_clair('eau',.01,1.33)); s.E=yeux_mats(d['clair']); s.G=None
    def pose(s,yeux=(0,0),paup=.0,sourcils=(16,-14,0.),bouche='dents',mains='table',corps=(0.,0.,0.),goutte_=None,pupille=.42,**_):
        if s.G: efface(s.G)
        d=s.d; w,h=d['w'],d['h']; pe,to,av=corps; s.G=groupe('suspect',(0,.62-av*.55,0),rad(to)); F=Feuille('corps',None,w,h,d['graine'],parent=s.G,penche=pe,mats=s.mats,courbe=.34+.10*av); F.o.location=(0,0,d['z']); F.o.rotation_euler=(rad(-3+13*av),0,0); F.g,F.M,F.G=F.o,s.M,s.G; p=(paup,paup) if not isinstance(paup,(list,tuple)) else paup
        for (u,v,r),q in zip(((.32,.690,.232),(.685,.703,.208)),p): oeil(F.cadre(u,v,.004),r,yeux,q,s.E,F.o,pupille=pupille)
        a,b,dz=sourcils; sourcil(F.cadre(.295,.868+dz,.014,rad(a)),s.M['noir'],.33,.062,.034,F.o); sourcil(F.cadre(.71,.876+dz,.014,rad(b)),s.M['noir'],.30,.060,.032,F.o); m=F.cadre(.5,.515,.010); N,B,R=s.M['noir'],s.M['blanc'],s.M['rouge']
        if bouche=='dents': grimace(m,N,B,.46,.165,F.o)
        elif bouche=='e': grimace(m,N,B,.36,.115,F.o,sourire=.03)
        elif bouche=='o': bouche_o(m,N,R,.070,F.o)
        elif bouche=='a': bouche_o(m,N,R,.110,F.o,1.45)
        elif bouche=='u': bouche_o(m,N,R,.045,F.o,1.1)
        elif bouche=='m': l=.24; decoupe('trait',[(-l/2+l*i/7,.022*(1-(2*i/7-1)**2),-l/2+l*(i+1)/7,.022*(1-(2*(i+1)/7-1)**2),.017) for i in range(7)],N,.012,F.o,fond=.008,pas=.003).matrix_local=m
        bpy.context.view_layer.update()
        T=dict(table=([(.86,-.10,.52),(.72,-.42,.36),(.30,-.90+av*.4,.355)],(8,0,64),'moufle'),levees=([(.86,-.10,.86),(.98,-.24,1.08),(.88,-.34,1.40)],(90,-8,0),'ouverte'),mi=([(.88,-.10,.62),(1.0,-.34,.66),(.88,-.56,.92)],(74,-6,8),'ouverte'),epaules=([(.88,-.10,.66),(1.06,-.24,.70),(1.12,-.40,.96)],(70,-40,0),'ouverte'),coeur=([(.86,-.14,.52),(.76,-.36,.50),(.34,-.38,.66)],(90,72,0),'moufle'))
        G_,D_=(mains,mains) if isinstance(mains,str) else mains
        for cote,nom in((1,D_),(-1,G_)):
            q,r,f=T[nom]; q=[(x*cote,y,z) for x,y,z in q]; bras(F,.955 if cote>0 else .045,.44,q,f,(r[0],r[1]*cote,r[2]*cote),cote<0,k=1.32,larg=.150,pas=.050)
        for i,(u,v,r) in enumerate(((.115,.80,.026),(.90,.835,.022),(.505,.925,.020))): goutte(F.cadre(u,v,.005),r,s.M['eau'],F.o)
        if goutte_ is not None: goutte(F.cadre(.10+.004*math.sin(goutte_*9),.90-.42*goutte_,.005),.040,s.M['eau'],F.o)
        return F
CAM=(0,-5.35,1.42)
def cadrage(): return camera(CAM,(0,0,1.02),44.5,(0,.30,1.05),.040)
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='--film':
        D,J=sys.argv[2:4]; e=float(sys.argv[4]) if len(sys.argv)>4 else .5; q=int(sys.argv[5]) if len(sys.argv)>5 else 20; os.makedirs(D,exist_ok=True); L=decor(); S=Suspect(); cadrage(); jeu=json.load(open(J))
        for i,k in enumerate(jeu['images']):
            o=f'{D}/{i:04d}.png'
            if os.path.exists(o): continue
            S.pose(**{('goutte_' if a=='goutte' else a):b for a,b in k.items() if a!='lampe'}); L.rotation_euler=(rad(k.get('lampe',0)*.35),rad(k.get('lampe',0)),0); rend(o+'.t.png',q,e,expo=.10,graine=i); os.remove(o+'.t.png.brut.png'); os.replace(o+'.t.png',o)
    else:
        L=decor(); S=Suspect(); S.pose((.0,.08),.10,(20,-18,.006),'dents','table',(.03,-3,.10),.45); L.rotation_euler=(0,rad(4),0); cadrage(); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=.10,zone=tuple(map(float,Z.split(','))) if Z else None)
