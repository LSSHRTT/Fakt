"""python ep1_bocal.py <sortie.png> [échelle] [échantillons] : image clé de l'épisode 1, « La main dans le bocal »."""
from fakto import *
from accessoires import *
A_=[] if '--film' in sys.argv else sys.argv[1:]; SORTIE=A_[0] if A_ else TMP+"/image.png"; ECH=float(A_[1]) if len(A_)>1 else .5; NB=int(A_[2]) if len(A_)>2 else 32
def personnage(quoi,titre,accent,clair,graine,loc,rz=0.,w=1.,h=1.4,z=.44,yeux=((.33,.672,.172),(.68,.686,.152)),regard=(0,0),paupiere=0.,sourcils=((.31,.835,14),(.70,.84,-10)),bouche='dents',jambes=((-.24,0),(.24,0)),pieds=((-.26,0),(.26,0)),penche=0.,pupille=.56,image=None,fac=None,lid=None,**kf):
    """monte une facture vivante ; renvoie la feuille, le groupe et ses matières pour ajouter les bras"""
    G=groupe('perso_'+quoi,loc,rz); F=Feuille('f_'+quoi,image or I.facture(quoi,titre,accent,graine,**(fac or {})),w,h,graine,parent=G,penche=penche,**kf); F.o.location=(0,0,z); g=F.o; M=dict(accent=papier('accent_'+quoi,None,clair,froisse=.25),blanc=papier('blanc_'+quoi,None,'#ebe6da',froisse=.25,trans=.12),noir=matiere('encre','#141216',.8),rouge=papier('langue',None,'#cf4244',froisse=.1),laiton=matiere('laiton','#d9a441',.22,1.),acier=matiere('acier','#c9ccd2',.18,1.),tole=matiere('tole_'+quoi,'#17181c',.28,Coat_Weight=.8,Coat_Roughness=.08)); E=yeux_mats(lid or clair)
    for i,(u,v,r) in enumerate(yeux): oeil(F.cadre(u,v,.004),r,regard if not isinstance(regard[0],tuple) else regard[i],paupiere,E,g,pupille=pupille)
    for i,(u,v,a) in enumerate(sourcils): sourcil(F.cadre(u,v,.012,rad(a)),M['noir'],[.25,.22][i%2]*w,parent=g)
    if bouche=='dents': grimace(F.cadre(.5,.502,.008),M['noir'],M['blanc'],.32*w,.12*w,g)
    elif bouche=='o': bouche_o(F.cadre(.5,.51,.008),M['noir'],M['rouge'],.06*w,g)
    for s,((x,y),(px,py)) in enumerate(zip(jambes,pieds)): accordeon('jambe',[(x*w,.02+y,z+.07),((x+px)/2*w,.0+(y+py)/2,z*.72),(px*w,-.02+py,.14)],M['accent'],larg=.13*w,parent=G); pince((px*w,-.02+py,0),M['tole'],M['acier'],G,rz=rad([14,-14][s]),w=.27*w)
    bpy.context.view_layer.update(); F.G,F.g,F.M=G,g,M; return F
def bras(F,u,v,pts,forme='moufle',rot=(90,0,0),miroir=False,k=1.1,larg=.115,pas=.042):
    """bras en accordéon : part de l'attache (u,v), passe par pts (repère du personnage, z du papier), finit par une main"""
    F.cadre(u,v); attache(F.cadre(u,v,.004),F.M['laiton'],F.g); b=V(F.P(u,v,-.02)); q=[b]+[V(p) for p in pts]; accordeon('bras',q,F.M['accent'],larg=larg,pas=pas,parent=F.g); d=(q[-1]-q[-2]).normalized(); m=main(Matrix.Translation(q[-1]+d*.02)@Euler([rad(x) for x in rot]).to_matrix().to_4x4(),forme,F.M['blanc'],F.g,k,miroir); return m
if __name__=='__main__':
    neuf(); ciel('lebombo',.12,'#6f93d8'); cuisine(); bocal((.60,.22,0),'vacances',rad(-6)); liege((-1.42,1.35,0.),rot=(0,0,rad(20))); G=random.Random(5)
    or_=bpy.data.meshes[bpy.data.objects['bocal']['or']]; cu=bpy.data.meshes[bpy.data.objects['bocal']['cuivre']]
    def jeton(x,y,z=.011,rx=0.,ry=0.,k=1.,rz=None,m=None,parent=None): o=lien(bpy.data.objects.new('jeton',m or or_),parent); o.location=(x,y,z); o.rotation_euler=(rx,ry,G.random()*6 if rz is None else rz); o.scale=(k,)*3; return o
    # la coupable : une main dans le bocal, l'autre en l'air
    F=personnage('gaz','GAZ','#e8782a','#f08a3c',1,(-.44,.0,0),rad(9),penche=.16,regard=(.50,-.30),pupille=.44,fac=dict(cafe=True)); m=bras(F,.955,.50,[(.60,-.03,1.02),(.85,.02,1.13),(.99,.08,1.02),(1.03,.10,.74)],'moufle',(90,192,0)); p=jeton(-.005,.115,.022,k=1.05,rz=.3,parent=m); pc=decoupe('pouce',[(.035,.03,.0,.115,.024)],F.M['blanc'],.014,m,pas=.004); pc.location.z=.045
    bras(F,.045,.50,[(-.62,-.08,.68),(-.74,-.14,.84),(-.70,-.20,1.08)],'ouverte',(90,-4,0),k=1.1,miroir=True)
    # la complice : suspendue à son propre câble, tête en bas
    B=personnage('box','BOX','#7a5cf0','#9b83f0',2,(.86,.75,4.02),rad(-10),regard=(-.45,.35),bouche='o',pupille=.46,jambes=((-.20,0),(.20,0)),pieds=((-.10,0),(.10,0)),fac=dict(lignes=['Abonnement box','Location du boîtier','Option « chaînes +»','Appels hors forfait'],mot='à voir…')); B.G.rotation_euler=(0,rad(180+7),rad(-10)); bras(B,.955,.52,[(.68,-.08,1.0),(.78,-.16,1.28),(.66,-.22,1.50)],'ouverte',(90,-10,0)); bras(B,.045,.52,[(-.66,-.08,.98),(-.80,-.16,1.24),(-.72,-.22,1.46)],'ouverte',(90,10,0),miroir=True)
    cable=matiere('cable','#2f6bd8',.38,Coat_Weight=.3); fil('cable',[(.80,.72,7.2),(.83,.74,5.6),(.86,.72,4.36),(.97,.66,4.22),(.86,.62,4.10),(.75,.70,4.20),(.86,.80,4.30),(.95,.72,4.16),(.88,.64,4.04),(.98,.60,3.90),(1.10,.62,3.72)],.032,cable,res=5); f=bloc('fiche',(1.07,.575,3.58),(1.17,.665,3.74),plastique_clair('fiche',.06),.01)
    for x,y in((-1.02,-.78),(-1.25,.45),(.14,-.66),(-.10,-1.35)): jeton(x,y)
    for i in range(5): jeton(1.55+G.uniform(-.015,.015),-.05+G.uniform(-.015,.015),.011+.022*i,m=[or_,cu][i%2])
    jeton(.215,-.56,.030,rad(9),rad(4),m=cu)
    # le guetteur : il devait surveiller… il dort contre la fenêtre
    D=personnage('mobile','MOBILE','#2f7de0','#6ea6ee',3,(-.92,3.80,2.05),rad(-14),w=.72,h=.98,z=.30,yeux=((.33,.665,.125),(.68,.68,.11)),paupiere=.80,sourcils=(),bouche='o',penche=.10); bras(D,.95,.50,[(.44,-.06,.42),(.50,-.12,.28),(.46,-.16,.14)],'moufle',(90,180,0),k=.8,larg=.085,pas=.032); bras(D,.05,.50,[(-.44,-.06,.42),(-.50,-.12,.28),(-.44,-.16,.14)],'moufle',(90,180,0),True,.8,.085,.032)
    farine(-1.9,.75,-3.3,-.25,[(-.95+.075*i+(.13 if i%2 else -.13),-2.95+.30*i,-12+2*i) for i in range(9)],graine=3)
    # le détective : petit, dos à nous, c'est lui qui éclaire
    CAM=(.12,-6.4,1.95); f=fakto((1.06,-1.25,0),.68,rad(-10),'enquete',bras=[[(-.36,-.06,.50),(-.40,-.32,.45),(-.25,-.51,.42),(-.085,-.56,.42)],[(.36,-.06,.50),(.41,-.32,.45),(.27,-.51,.42),(.06,-.56,.40)]],lampe=0,force=1.35,regard=(-.3,.1)); loupe_devant(f,CAM,dist=.23,r=.145,incline=24)
    spot((1.42,-1.45,.80),(-.36,.05,1.16),92,'#e2fff1',44,.40,.05); spot((.9,-2.4,.6),(.35,.6,.5),46,'#1dff86',80,.9,.12); point((1.0,-1.45,.42),4.5,'#22ff88',.2).visible_camera=False; rayon_lumiere((.95,-1.55,.52),(-.40,.05,1.18),.03,.90,'#6bffb4',.11)
    importe('lemon',(1.62,1.25,0),rad(40),.50); importe('yellow_onion',(-2.05,.75,0),rad(10),.72); importe('brass_pot_02',(-2.45,2.75,0),rad(20),.95); importe('potted_plant_04',(-1.75,3.72,2.05),0,.9); horloge((2.02,3.25,.0),rz=rad(-8),k=1.2,force=6.)
    miettes(170,-2.4,1.8,-2.4,.6,matiere('mie','#c98f4e',.9),graine=4)
    soleil((-4.6,9.2,8.2),(-.2,0,.2),12.,'#9dbdff',.6); aire((-1.45,3.7,4.2),(-.2,-1,.6),230,'#7aa6ff',1.9,3.6); aire((2.9,3.2,3.4),(2.2,3.6,0),42,'#ffab5e',.5,.2); aire((1.9,2.2,2.6),(.6,.2,.5),34,'#ffb878',.6); aire((-2.6,-.55,2.7),(-.4,0,1),58,'#9dbcff',.4)
    camera(CAM,(.14,0,1.48),41,(-.20,-.35,1.1),.034); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=.25,zone=tuple(map(float,Z.split(','))) if Z else None)
