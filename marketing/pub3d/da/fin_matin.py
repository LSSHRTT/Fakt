"""python fin_matin.py <sortie.png> [échelle] [échantillons] : la carte de fin de la série. La nuit est finie, tout le monde fait semblant de dormir."""
import os
QUI=os.environ.get('QUI','forfait') # forfait | janvier | box
if QUI=='janvier': from ep_janvier import *
elif QUI=='box': from ep_box import *
else: from ep2_planque import *
if __name__=='__main__':
    CAM=(.0,-6.4,1.95); neuf(); ciel('lebombo',.55,None,tourne=rad(120)); mur=4.0
    bois=photo('plan','kitchen_wood',.36,.55,.02,(.28,.62),vernis=.25,val=1.05); bloc('plan',(-12,-9,-.4),(12,mur,0),bois,.03); ce=email('email','#efe8d8',.14); bloc('joint',(-6,mur-.035,0),(6,mur+.3,9),matiere('joint','#a59f93',.9),0); carreaux(-5,5,0,7.5,mur-.06,ce,.5)
    plaque_emaillee((0,mur-.135,4.30),3.05,1.62)
    bocal((-1.00,.62,0),'vacances',rad(10)); liege((-1.00,.62,1.36),r=.35,h=.20,rot=(0,0,1))
    # le téléphone, posé contre le bocal
    t=iphone(ecran_logo(),.80,1.15); t.rotation_euler=(rad(76),0,rad(7)); H=t['H']; t.location=(-.12,.12,H/2*math.sin(rad(76))+.012)
    fakto((.90,-.35,0),.80,rad(-12),'content',lampe=5.,force=1.0)
    # la suspecte du jour, redevenue simple papier : épinglée au mur, tamponnée, endormie… puis un oeil s'ouvre (OEIL=1)
    R_=os.environ.get('OEIL')=='1'; G0=groupe('classee',(1.05,mur-.150,1.90),0); G0.rotation_euler=(0,rad(4),0); JA,BX=QUI=='janvier',QUI=='box'; F=Feuille('classee',I.facture('box','BOX',ROSE['accent'],4,lignes=BOX['lignes'],montants=BOX['montants'],total='40,00 €',barre='30,00 €',tampon='AFFAIRE CLASSÉE') if BX else I.facture('cal','JANVIER',VIOLET['accent'],3,lignes=JANVIER['lignes'],montants=JANVIER['montants'],total='32,00 €',barre='30,00 €',tampon='AFFAIRE CLASSÉE') if JA else I.facture('mobile','MOBILE','#2f7de0',3,lignes=['Forfait 100 Go','Appels illimités','SMS illimités','Option « musique »'],total='20,00 €',tampon='AFFAIRE CLASSÉE'),1.12,1.52,3,parent=G0,froisse=.02,courbe=.12,angles=(.03,-.05,.04)); E=yeux_mats(VIOLET['clair'] if JA else ROSE['clair'] if BX else '#6ea6ee')
    if JA: T=teintes(); chapeau(F.cadre(.80,.975,.02,rad(-22)),.34,.145,F.o,T); confettis(90,-1.7,1.7,-2.6,1.6,T,graine=4); serpentin([(-1.5,-1.0,.05),(-1.1,-1.35,.05),(-.65,-1.15,.05),(-.25,-1.5,.05)],T[1],.045,6,.036)
    if BX: T=teintes(); [antenne(F,u,a,p,.30) for u,a,p in((.24,-30,-95),(.76,-8,-6) if R_ else (.76,30,95))]; confettis(60,-1.7,1.7,-2.6,1.6,T,graine=4); ballon((-1.18,-1.20,.20),.33,'#ffcf3a',1.,(rad(78),0,rad(150))); fil('ficelle_b',[(-1.18,-1.20,.20),(-.98,-1.36,.02),(-.62,-1.22,.012),(-.40,-1.50,.012),(-.10,-1.38,.012)],.0065,matiere('ficelle_b','#f3ead6',.8))
    oeil(F.cadre(.32,.672,.004),.196,(-.25,-.45),.0 if R_ else .97,E,F.o,pupille=.46); oeil(F.cadre(.68,.686,.004),.174,(-.25,-.45),.97,E,F.o,pupille=.46); nr=matiere('encre','#141216',.8); decoupe('bouche',[(-.075+.15*i/7,.018*(2*i/7-1)**2,-.075+.15*(i+1)/7,.018*(2*(i+1)/7-1)**2,.013) for i in range(7)],nr,.012,F.o,fond=.006,pas=.003).matrix_local=F.cadre(.5,.505,.008)
    st=papier('scotch',None,'#e7d9a8',trans=.55,froisse=.5); t_=maille('scotch',[(-.27,-.10,1.43),(.27,-.10,1.47),(.26,-.085,1.61),(-.28,-.085,1.57)],[(0,1,2,3)],st,G0,doux=False); modif(t_,'SOLIDIFY',thickness=.004)
    me=bpy.data.meshes[bpy.data.objects['bocal']['or']]; G=random.Random(8)
    for x,y in((-.55,-1.30),(.42,-1.42)): o=lien(bpy.data.objects.new('jeton',me)); o.location=(x,y,.011); o.rotation_euler=(0,0,G.random()*6)
    importe('potted_plant_04',(1.95,2.35,0),rad(50),1.25); importe('lemon',(1.28,1.55,0),rad(30),.52); importe('croissant',(.62,1.25,0),rad(30),None); miettes(60,.1,1.4,.2,1.4,matiere('mie','#c98f4e',.9),graine=4)
    # soleil du matin à travers une fenêtre hors champ
    s0=V((-9.5,-4.2,7.4)); v0=V((.3,mur,2.6)); soleil(s0,v0,6.6,'#ffdcae',.55); d=(v0-s0).normalized(); c=s0+d*4.5; q=d.to_track_quat('-Z','Y'); M=q.to_matrix().to_4x4(); M.translation=c; vs,fs=[],[]
    def rc(x0,x1,y0,y1): i=len(vs); vs.extend([(x0,y0,0),(x1,y0,0),(x1,y1,0),(x0,y1,0)]); fs.append((i,i+1,i+2,i+3))
    lx,ly,b=2.2,3.6,.10; rc(-40,-lx,-40,40); rc(lx,40,-40,40); rc(-lx,lx,ly,40); rc(-lx,lx,-40,-ly); rc(.94-b,.94+b,-ly,ly); rc(-lx,lx,-.1,.1)
    o=maille('fenetre',vs,fs,matiere('noir','#000000',1.),doux=False); o.matrix_world=M; [setattr(o,a,False) for a in('visible_camera','visible_glossy','visible_diffuse','visible_transmission','visible_volume_scatter')]
    aire((-3.6,-3.0,4.2),(0,0,1),215,'#fff0dc',2.0); aire((3.6,-1.6,3.0),(0,0,1),120,'#d6e6ff',1.8)
    camera(CAM,(0,0,1.86),41,(.1,-.1,.9),.024); Z=os.environ.get('ZONE'); rend(SORTIE,NB,ECH,expo=.0,halo=.18,vign=.22,zone=tuple(map(float,Z.split(','))) if Z else None)
