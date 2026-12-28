"""Épisode « La hausse de janvier » : la facture a pris 2 € à minuit, pendant que tout le monde faisait la fête.
SCENE=1|2|3 POSE=souffle python ep_janvier.py <sortie.png> [échelle] [échantillons]   (POSE : une des clés de POSES)
1 : elle avoue, chapeau de travers et sifflet dans la bouche   2 : à minuit, la main dans le bocal   3 : décembre la dénonce, le scan arrive
Ce que l'app fait vraiment : elle compare avec la facture d'avant (« a augmenté, +X € par mois depuis la dernière facture »)."""
from aveux import *
from fete import *
GANT='#ffc93c'
VIOLET=dict(accent='#7a4fe0',clair='#a78bf5')
JANVIER=dict(quoi='cal',titre='JANVIER',graine=3,**VIOLET,lignes=['Abonnement','Consommation','Taxes et contributions','Cadeau du Nouvel An (pour moi)'],montants=['••,•• €','••,•• €','••,•• €','+ 2,00 €'],total='32,00 €',barre='30,00 €',mot=None)
class Fetarde(Suspect):
    """la suspecte de janvier : elle porte encore les restes du réveillon"""
    def __init__(s): super().__init__(**JANVIER); s.F=teintes(); s.M['gant']=papier('gant_jaune',None,GANT,froisse=.25,trans=.12)
    def pose(s,sifflet_=None,chapeau_=0.,dx=0.,**k):
        F=super().pose(**k); s.G.location.x+=dx; chapeau(F.cadre(.83,.965,0.,rad(-24+chapeau_)),.40,.172,F.o,s.F); colle(F,9,s.F,4)
        serpentin([F.P(.015,.93,.03)+V(q) for q in((.03,-.05,.10),(-.09,-.06,.02),(-.12,-.09,-.22),(-.07,-.10,-.46),(-.14,-.12,-.66))],s.F[1],.055,6,.038,F.o)
        if sifflet_ is not None: sifflet(F.cadre(.5,.492,.02)@Euler((0,rad(-40),0)).to_matrix().to_4x4()@Matrix.Rotation(rad(13),4,'Z')@Matrix.Rotation(rad(-38),4,'X'),sifflet_,parent=F.o)
        return F
def salle():
    """la salle d'interrogatoire, le lendemain du réveillon"""
    L=decor('LA HAUSSE','N° 002',False,(2,.90,-1.00,-16),False); T=teintes(); confettis(150,-1.5,1.5,-3.0,.36,T,graine=2); confettis(34,.25,1.05,-3.0,-1.5,T,z=.066,graine=8)
    serpentin([(-1.25,-.25,.05),(-.95,-.62,.05),(-.55,-.50,.05),(-.30,-.80,.05)],T[0],.050,6,.040); serpentin([(1.42,-.55,.05),(1.02,-.92,.05),(1.18,-1.35,.05)],T[2],.050,5,.040)
    serpentin([(.50,-.44,2.76),(.60,-.52,2.58),(.55,-.56,2.30),(.63,-.58,2.02)],T[3],.050,6,.036,phase=1.); return L
def zoome(z=0.,dx=0.):
    """même mouvement de caméra que dans aveux.py : z = 0 plan large, plus grand = plus près du visage"""
    cadrage(); C=bpy.context.scene.camera; c0,v0=V(CAM),V(VISE); dv=V((dx,0,.04*z)); C.location=c0.lerp(v0,z)+dv*2-V((dx,0,0)); R=v0+dv-C.location; C.rotation_mode='QUATERNION'; C.rotation_quaternion=R.to_track_quat('-Z','Y'); C.data.dof.focus_distance=(V((0,.30,1.05))-C.location).dot(R.normalized())
def assombrit(f,sauf=()):
    for l in bpy.data.objects:
        if l.type=='LIGHT' and l not in sauf: l.data.energy*=1-f
POSES=dict(souffle=dict(sifflet_=1.,yeux=(.12,.12),paup=.05,sourcils=(15,-15,-.012),bouche='u',mains='levees',corps=(.05,-2,.02),goutte_=.35,pupille=.40,grand=1.05),
    enroule=dict(sifflet_=0.,yeux=(-.45,.10),paup=.12,sourcils=(20,-20,-.006),bouche='u',mains='mi',corps=(.03,1,.0),goutte_=.35,pupille=.42),
    gene=dict(yeux=(.55,-.10),paup=.18,sourcils=(22,-20,-.004),bouche='e',mains='nuque',corps=(-.05,-5,-.04),goutte_=.55,pupille=.42),
    avoue=dict(yeux=(.0,.12),paup=.08,sourcils=(16,-14,.0),bouche='a',mains='epaules',corps=(.02,2,.12),pupille=.42),
    fiere=dict(yeux=(.0,.14),paup=.42,sourcils=(-6,6,-.004),bouche='rire',mains='epaules',corps=(.08,-6,.06),pupille=.44),
    minuit=dict(regard=(-.10,-.20),bouche='o'),minuit2=dict(regard=(.55,-.35),bouche='o'),minuit3=dict(regard=(-.60,.30),bouche='dents'),
    panique=dict(yeux=(.66,-.02),paup=0.,sourcils=(20,-20,.0),bouche='cri',mains=['joues','table'],corps=(-.06,-4,.10),goutte_=.5,pupille=.27,grand=1.10),
    quoi=dict(yeux=(.0,.14),paup=0.,sourcils=(22,-22,.014),bouche='o',mains=['joues','joues'],corps=(.0,2,.02),goutte_=.3,pupille=.27,grand=1.12))
def aveu():
    p=os.environ.get('POSE','souffle'); L=salle(); S=Fetarde(); S.pose(**POSES[p]); L.rotation_euler=(0,rad(6),0); zoome(.27 if p in('souffle','enroule') else .12); return .10
def denonce():
    L=salle(); S=Fetarde(); p=os.environ.get('POSE','panique'); S.pose(dx=-.30 if p=='panique' else 0.,**POSES[p]); assombrit(.42)
    if p=='quoi': b,h=scan(); b.location.z=1.30; b.data.energy=150; h.data.energy=11; zoome(.10); return .10 # elle est encore seule : décembre n'est pas arrivée
    D=personnage('decembre','DÉCEMBRE','#c23a3a','#e0605a',5,(.77,.02,0),rad(-13),w=.74,h=1.02,z=.29,yeux=((.32,.655,.128),(.685,.668,.115)),regard=(-.85,.10),paupiere=.30,pupille=.46,sourcils=((.30,.83,-14),(.70,.835,14)),bouche=None,penche=-.05,fac=dict(lignes=['Abonnement','Consommation','Taxes et contributions','Rien de plus, promis'],montants=['••,•• €']*3+['0,00 €'],total='30,00 €'))
    grimace(D.cadre(.5,.505,.008),D.M['noir'],D.M['blanc'],.25,.080,D.g,sourire=.045); D.M['blanc']=papier('moufle_rouge',None,'#d22f36',froisse=.25,trans=.10); bonnet(D.cadre(.52,.999,0.,rad(-7))@Matrix.Translation((0,.035,0)),.36,.225,D.g)
    bras(D,.045,.47,[(-.45,-.12,.44),(-.42,-.30,.34),(-.41,-.42,.40)],'index',(90,-70,0),k=1.05,larg=.095,pas=.034,miroir=True); bras(D,.955,.47,[(.46,-.05,.44),(.54,-.10,.34),(.36,-.20,.36)],'moufle',(90,60,0),k=.90,larg=.095,pas=.034)
    b,h=scan(); b.location.z=.86; b.data.energy=150; h.data.energy=11; L.rotation_euler=(0,rad(-5),0); zoome(.03); return .10
G_=random.Random(5)
def jeton(x,y,z=.011,rx=0.,ry=0.,k=1.,rz=None,parent=None): o=lien(bpy.data.objects.new('jeton',bpy.data.meshes[bpy.data.objects['bocal']['or']]),parent); o.location=(x,y,z); o.rotation_euler=(rx,ry,G_.random()*6 if rz is None else rz); o.scale=(k,)*3; return o
def decor_minuit(nuit=None,espion=(-.86,3.78,2.05,.50),heures=('00:00',)):
    """la cuisine du réveillon, sans personne. Renvoie ce qui bouge : Fakto, les horloges, les lumières du feu d'artifice"""
    neuf(); ciel('lebombo',.10,'#8f86d8'); cuisine(nuit=nuit or feu_artifice()); bocal((.60,.22,0),'vacances',rad(-6)); T=teintes()
    confettis(230,-2.4,2.1,-3.4,1.2,T,graine=3); serpentin([(1.2,-.9,.05),(.75,-1.15,.05),(.35,-.95,.05),(-.05,-1.25,.05)],T[0],.050,7,.040); serpentin([(-1.7,-.6,.05),(-1.35,-1.0,.05),(-1.5,-1.5,.05)],T[3],.050,5,.040)
    for x,y in((-1.02,-.78),(.14,-.62)): jeton(x,y)
    fanions('BONNE',-.12,2.38,3.78,5.10,graine=1); fanions('ANNÉE',-.02,2.48,3.74,4.16,graine=3)
    guirlande_led([(-3.0,3.72,6.0),(-1.6,3.60,5.2),(-.3,3.60,5.9),(.9,3.62,5.0),(2.2,3.60,5.7),(3.2,3.6,5.1)],24,'#ffc46b',26.,.6)
    # le secret du décor : « personne n'a rien vu »… sauf lui, à la fenêtre
    x,y,z,k=espion; f=fakto((x,y,z),k,rad(-16),'enquete',lampe=0,force=.55,regard=(.5,-.5)); importe('potted_plant_04',(-1.86,3.72,2.05),0,.9); importe('brass_pot_02',(-2.45,2.75,0),rad(20),.95); h=[horloge((1.32,3.72,1.98),q,rz=rad(-3),k=1.55,force=7.) for q in heures]
    soleil((-4.6,9.2,8.2),(-.2,0,.2),5.5,'#c9b0ff',.8); feu=[aire((-1.45,3.7,4.6),(-.2,-1,.6),250,'#ff8fc4',1.9,3.0),aire((-.6,3.7,3.4),(.4,-1,.4),150,'#ffc06a',1.5,1.5)]; aire((2.9,3.2,3.4),(2.2,3.6,0),42,'#ffab5e',.5,.2); aire((2.9,2.6,3.6),(.6,.2,.5),62,'#ffb878',.6); aire((-2.4,-2.6,2.9),(-.3,0,1),95,'#b9b4ff',.8); aire((.9,-4.2,1.6),(.1,0,.9),34,'#ffd9b0',.9).visible_glossy=False
    return dict(T=T,fakto=f,horloges=h,feu=feu)
def minuit():
    """la cuisine, à minuit pile : tout le monde regarde le feu d'artifice, sauf elle"""
    T=decor_minuit()['T']
    F=personnage('janvier','JANVIER',VIOLET['accent'],VIOLET['clair'],3,(-.44,.0,0),rad(9),penche=.16,pupille=.44,**POSES[os.environ.get('POSE','minuit')],sourcils=((.31,.835,18),(.70,.84,-16)),fac={k:JANVIER[k] for k in('lignes','montants','total','barre')}); F.M['blanc']=papier('gant_jaune',None,GANT,froisse=.25,trans=.12)
    m=bras(F,.955,.50,[(.60,-.03,1.02),(.85,.02,1.13),(.99,.08,1.02),(1.03,.10,.74)],'moufle',(90,192,0)); jeton(-.005,.115,.022,k=1.05,rz=.3,parent=m); jeton(.045,.125,.040,k=1.05,rz=1.1,rx=.3,parent=m); p=decoupe('pouce',[(.035,.03,.0,.115,.024)],F.M['blanc'],.014,m,pas=.004); p.location.z=.050
    bras(F,.045,.50,[(-.62,-.10,.52),(-.52,-.32,.38),(-.08,-.42,.42)],'index',(90,0,0),k=1.15,miroir=True); chapeau(F.cadre(.77,.975,0.,rad(-15)),.32,.135,F.g,T); colle(F,7,T,6)
    serpentin([F.P(.015,.93,.03)+V(q) for q in((.03,-.05,.08),(-.08,-.06,.0),(-.10,-.08,-.20),(-.05,-.09,-.40))],T[1],.045,5,.032,F.g)
    camera((.12,-6.4,1.95),(.14,0,1.24),41,(-.20,-.20,1.1),.030); return .35
if __name__=='__main__':
    e={'1':aveu,'2':minuit,'3':denonce}[os.environ.get('SCENE','1')](); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=e,zone=tuple(map(float,Z.split(','))) if Z else None)
