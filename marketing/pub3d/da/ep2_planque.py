"""python ep2_planque.py <sortie.png> [échelle] [échantillons] : image clé de l'épisode 2, « La planque » (sous le canapé vit l'Option oubliée)."""
from ep1_bocal import *
def imprime_option():
    """un petit coupon jaune, tout seul, oublié"""
    W,H=1100,1380; im=Image.new('RGB',(W,H),(255,226,120)); d=ImageDraw.Draw(im); c=(190,30,96); d.rectangle([0,0,W,int(H*.02)],fill=c); d.text((W/2,H*.085),'OPTION',font=I.pol('noir',W*.17),fill=c,anchor='mm'); d.text((W/2,H*.155),'ajoutée un jour, jamais utilisée',font=I.pol('moyen',W*.040),fill=(120,84,40),anchor='mm')
    y=H*.63; d.line([W*.08,y,W*.92,y],fill=c,width=5)
    for i,l in enumerate(('Essai gratuit','Puis chaque mois')): d.text((W*.08,y+H*(.022+.062*i)),l,font=I.pol('moyen',W*.050),fill=(70,48,30)); d.text((W*.92,y+H*(.022+.062*i)),'0 €' if not i else '•,•• €',font=I.pol('gras',W*.050),fill=(70,48,30),anchor='ra')
    d.text((W*.08,H*.80),'Exemple. Pour l’arrêter, il faut déjà savoir qu’elle existe.',font=I.pol('fin',W*.026),fill=(150,112,60))
    for i in range(38): d.line([W*(.08+.022*i),H*.955,W*(.089+.022*i),H*.955],fill=(170,120,50),width=5)
    return I._vieillir(im,8,plis=(.5,),jauni=.25)
if __name__=='__main__':
    CAM=(.02,-3.55,.62); neuf(); ciel('lebombo',.035,'#5f86d8')
    par=photo('parquet','herringbone_parquet',.26,.55,.02,(.34,.72),vernis=.16,val=1.15); bloc('sol',(-14,-9,-.3),(14,26,0),par,0)
    # le dessous du canapé : toile détendue, traverses en bois, agrafes, pied tourné
    sangles(-4.44,4.44,-5.9,2.35,1.62)
    bv=photo('bois_canape','dark_wood',.5,.4,.015,(.4,.8),val=.8); bloc('dessus',(-9,-9,1.95),(9,2.45,2.1),matiere('mousse','#3a2f26',.95),0); bloc('traverse',(-5,2.45,1.40),(5,2.75,2.3),bv,.02); bloc('jupe',(-5,2.75,1.30),(5,2.95,3.2),photo('velours','rough_linen',.9,.5,.01,(.8,1.),teinte=lin('#2c3f63')),.05); [bloc('latte',(x-.16,-6,1.72),(x+.16,2.5,1.86),bv,.012) for x in(-2.0,1.9)]
    lait=matiere('laiton','#c9973c',.25,1.); [(tour('pied',[(0,1.6),(.22,1.6),(.23,1.45),(.17,1.36),(.20,1.28),(.205,1.10),(.12,.30),(.115,.16),(.13,.15),(.13,.0),(0,0)],bv,64).__setattr__('location',(x,2.45,0)),tour('sabot',[(.0,.165),(.136,.165),(.140,.15),(.138,.004),(0,.004)],lait,64).__setattr__('location',(x,2.45,0))) for x in(-1.52,)]
    G=random.Random(3)
    for i in range(26): a=fil('agrafe',[(-.03,0,0),(-.03,0,.0),(.03,0,.0)],.006,matiere('agr','#9aa0a8',.3,1.) if i<1 else bpy.data.materials['agr'],res=1,doux=False); a.location=(-3+i*.24+G.uniform(-.03,.03),2.442,1.46+G.uniform(-.02,.02)); a.rotation_euler=(0,G.uniform(-.3,.3),0)
    # elle vit ici : une pièce d'échecs perdue, une bougie à pile, ses économies en petites piles
    importe('chess_set',(1.36,.62,0),0,None,garde=lambda q:q.startswith('piece_king_black')); telecommande((.20,.02,.0),(rad(-9),0,rad(8)),.98)
    F=personnage('option','OPTION','#be1e60','#e2558c',4,(.62,-.72,0),rad(-10),w=.70,h=.88,z=.27,image=imprime_option(),yeux=((.31,.665,.135),(.69,.675,.120)),regard=(-.95,.30),pupille=.42,sourcils=((.29,.855,16),(.71,.86,-16)),bouche='dents',penche=.05,plis=(.5,),angles=(.12,-.12),corne=.13)
    hm=bras(F,.95,.46,[(.46,-.08,.32),(.48,-.20,.20),(.28,-.27,.17)],'moufle',(90,62,0),k=.78,larg=.085,pas=.032); bras(F,.05,.46,[(-.42,.02,.44),(-.56,.10,.50),(-.60,.22,.56)],'ouverte',(90,-10,-10),True,.78,.085,.032)
    P=mouton((-.06,-1.02,0),.19,560,2); yx=yeux_mats('#8d8a86'); [oeil(Matrix.Translation((x,-.165,.045))@Euler((rad(82),0,rad(a))).to_matrix().to_4x4(),t,(-.7,.5),0,yx,P,pupille=.48) for x,a,t in((-.062,-14,.066),(.066,12,.058))]
    for i,(x,y,t) in enumerate(((-1.05,.9,.12),(1.5,1.2,.17),(-1.5,-.4,.09),(1.05,-1.55,.10),(-.55,1.9,.10))): mouton((x,y,0),t,260,10+i)
    bougie_led((1.00,-1.20,0),1.0,force=30.); guirlande_led([(-2.6,-.9,1.50),(-1.5,-.55,1.22),(-.55,-.35,1.46),(.35,-.25,1.30),(1.05,-.30,1.47),(1.75,-.35,1.16),(2.6,-.3,1.42)],19,watts=.75)
    m=[metal_piece('or','#e2ab42',I.relief_piece()),metal_piece('cuivre','#c46a38',I.relief_piece(graine=4))]; me=[]
    for q in m: p=piece(q); me.append(p.data); bpy.data.objects.remove(p)
    def jeton(x,y,z=.011,rx=0,ry=0,k=0): o=lien(bpy.data.objects.new('jeton',me[k])); o.location=(x,y,z); o.rotation_euler=(rx,ry,G.random()*6)
    for x,y,h,k in((1.13,-.42,6,0),(1.30,-.12,12,1),(1.02,-.08,9,0),(1.42,-.45,3,1)): [jeton(x+G.uniform(-.014,.014),y+G.uniform(-.014,.014),.011+.022*i,k=k) for i in range(h)]
    jeton(-.42,-1.25); jeton(-.95,.35,k=1); jeton(-.20,.55); o=lien(bpy.data.objects.new('jeton',me[0]),hm); o.location=(.01,.105,.020); o.scale=(.9,)*3
    for i,(x,y) in enumerate(((-.72,-.95),(-1.12,-.70),(-.30,.95),(.22,1.55),(-.62,-1.72))): pop_corn((x,y,0),.085,20+i)
    c=importe('stationery_supplies',(-1.02,.22,0),rad(-32),None,garde=lambda q:q.endswith('pencil_used'));
    miettes(420,-2.2,2.2,-2.9,3.4,matiere('pouss','#9b948a',1.),(.004,.013),5)
    # dehors : la nuit du salon, et Fakto qui se penche
    f=fakto((-.62,3.05,0),.78,rad(4),'enquete',bras=[[(-.36,-.06,.50),(-.40,-.32,.45),(-.25,-.51,.42),(-.085,-.56,.42)],[(.36,-.06,.50),(.41,-.32,.45),(.27,-.51,.42),(.06,-.56,.40)]],lampe=0,force=2.3,regard=(.3,-.1)); loupe_devant(f,CAM,dist=.26,r=.165,incline=24)
    im=Image.new('RGB',(64,256)); [im.paste(tuple(int(v) for v in(8+20*(i/255),18+46*(i/255),44+100*(i/255))),(0,255-i,64,256-i)) for i in range(256)]; mm,A=neuve('salon'); A.fin(A('Emission',Color=A.image(im,Vector=A('TexCoord').outputs['UV']).outputs[0],Strength=1.0)); maille('fond',[(-16,22,0),(16,22,0),(-16,22,9),(16,22,9)],[(0,1,3,2)],mm,uv=[(0,0),(1,0),(0,1),(1,1)])
    s=spot((-.62,2.55,.80),(-.10,-2.4,.0),620,'#5dffb0',50,.45,.05); l=point((-.62,2.35,.40),5,'#22ff88',.25); l.visible_camera=False; rayon_lumiere((-.60,2.75,.80),(-.10,-3.0,.10),.06,1.25,'#4dffa6',.085,1.6); poussieres(300,(-1.5,-1.9,.05),(1.3,2.6,1.35),matiere('grain','#e9fff4',.8,Emission_Color='#8dffc8',Emission_Strength=.5),graine=2)
    aire((2.2,7.5,3.4),(0,2,0),160,'#6f9dff',2.4); aire((-1.3,-3.0,1.30),(.5,-.7,.55),7.,'#a9c0ff',.5)
    camera(CAM,(.10,0,.66),24.5,(.60,-.80,.7),.020); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=.75,vign=.24,zone=tuple(map(float,Z.split(','))) if Z else None)
