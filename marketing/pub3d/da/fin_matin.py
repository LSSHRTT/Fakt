"""python fin_matin.py <sortie.png> [échelle] [échantillons] : la carte de fin de la série. La nuit est finie, tout le monde fait semblant de dormir."""
from ep2_planque import *
if __name__=='__main__':
    CAM=(.0,-6.4,1.95); neuf(); ciel('lebombo',.55,None,tourne=rad(120)); mur=4.0
    bois=photo('plan','kitchen_wood',.36,.55,.02,(.28,.62),vernis=.25,val=1.05); bloc('plan',(-12,-9,-.4),(12,mur,0),bois,.03); ce=email('email','#efe8d8',.14); bloc('joint',(-6,mur-.035,0),(6,mur+.3,9),matiere('joint','#a59f93',.9),0); carreaux(-5,5,0,7.5,mur-.06,ce,.5)
    plaque_emaillee((.18,mur-.135,4.12),3.0,1.66)
    bocal((-.98,.62,0),'vacances',rad(10)); liege((-.98,.62,1.36),r=.35,h=.20,rot=(0,0,1))
    # le téléphone, posé contre le bocal
    t=iphone(ecran_logo(),.80,1.15); t.rotation_euler=(rad(76),0,rad(7)); H=t['H']; t.location=(-.10,.12,H/2*math.sin(rad(76))+.012)
    fakto((.98,-.30,0),.80,rad(-14),'content',lampe=5.,force=1.0)
    # la facture de gaz, redevenue toute plate… mais un oeil s'ouvre
    G0=groupe('innocente',(-.86,-1.42,.02),rad(15)); F=Feuille('gaz',I.facture('gaz','GAZ','#e8782a',1,cafe=True),1.,1.4,1,parent=G0,froisse=.018,courbe=.16,angles=(.05,-.07,.06)); F.o.rotation_euler=(rad(-88),0,0); E=yeux_mats('#f08a3c'); oeil(F.cadre(.33,.672,.004),.172,(.8,.25),.30,E,F.o,pupille=.46); oeil(F.cadre(.68,.686,.004),.152,(.8,.25),.97,E,F.o,pupille=.46); nr=matiere('encre','#141216',.8); decoupe('bouche',[(-.075+.15*i/7,.018*(2*i/7-1)**2,-.075+.15*(i+1)/7,.018*(2*(i+1)/7-1)**2,.013) for i in range(7)],nr,.012,F.o,fond=.006,pas=.003).matrix_local=F.cadre(.5,.505,.008)
    me=bpy.data.meshes[bpy.data.objects['bocal']['or']]; G=random.Random(8)
    for x,y in((.62,-1.35),(1.28,-1.02)): o=lien(bpy.data.objects.new('jeton',me)); o.location=(x,y,.011); o.rotation_euler=(0,0,G.random()*6)
    importe('potted_plant_04',(1.95,2.35,0),rad(50),1.25); importe('lemon',(1.28,1.55,0),rad(30),.52); importe('croissant',(.62,1.25,0),rad(30),None); miettes(60,.1,1.4,.2,1.4,matiere('mie','#c98f4e',.9),graine=4)
    # soleil du matin à travers une fenêtre hors champ
    s0=V((-9.5,-4.2,7.4)); v0=V((.3,mur,2.6)); soleil(s0,v0,5.2,'#ffd6a0',.55); d=(v0-s0).normalized(); c=s0+d*4.5; q=d.to_track_quat('-Z','Y'); M=q.to_matrix().to_4x4(); M.translation=c; vs,fs=[],[]
    def rc(x0,x1,y0,y1): i=len(vs); vs.extend([(x0,y0,0),(x1,y0,0),(x1,y1,0),(x0,y1,0)]); fs.append((i,i+1,i+2,i+3))
    lx,ly,b=2.2,3.6,.10; rc(-40,-lx,-40,40); rc(lx,40,-40,40); rc(-lx,lx,ly,40); rc(-lx,lx,-40,-ly); rc(-b,b,-ly,ly); rc(-lx,lx,-.1,.1)
    o=maille('fenetre',vs,fs,matiere('noir','#000000',1.),doux=False); o.matrix_world=M; [setattr(o,a,False) for a in('visible_camera','visible_glossy','visible_diffuse','visible_transmission','visible_volume_scatter')]
    aire((-3.6,-3.0,4.2),(0,0,1),110,'#ffe9cf',2.0); aire((3.6,-1.6,3.0),(0,0,1),60,'#cfe2ff',1.8)
    camera(CAM,(.04,0,1.86),41,(.1,-.1,.9),.026); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=.0,halo=.18,vign=.22,zone=tuple(map(float,Z.split(','))) if Z else None)
