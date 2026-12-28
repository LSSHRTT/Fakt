"""python film_janvier.py --film <dossier> <jeu.json> [échelle] [échantillons] : épisode « La hausse de janvier », image par image (reprend là où il s'est arrêté).
DEB=40 PAS=3 : une image sur trois à partir de la 40e.   LIEU=salle|cuisine : un seul décor.   jeu.json vient de jeu_janvier.py"""
from ep_janvier import *
def suis(o,M,a=0.):
    """accroche un objet gardé d'une image à l'autre (chapeau) à un repère du papier, sans l'étirer avec lui"""
    p,q,_=M.decompose(); o.rotation_mode='QUATERNION'; o.matrix_world=Matrix.Translation(p)@q.to_matrix().to_4x4()@Matrix.Rotation(rad(-90+a),4,'X')
def rideau(F,mat,x0,pts,flotte,larg,tours,r):
    """serpentin accroché à l'oreille : il traîne un peu derrière les mouvements"""
    b=F.P(.015,.93,.03); return serpentin([b+V((q[0]+flotte*(i/3)**1.6,q[1],q[2])) for i,q in enumerate(pts)],mat,r,tours,larg,F.o)
class Suspecte(Fetarde):
    """la facture de janvier dans la salle d'interrogatoire, avec son sifflet au coin des lèvres"""
    def __init__(s): super().__init__(); s.H=chapeau(Matrix(),.40,.172,None,s.F); s.S={}
    def pose(s,sif=None,coin=0.,tombe=None,chap=0.,flotte=0.,dx=0.,**k):
        F=Suspect.pose(s,**k); s.G.location.x+=dx; bpy.context.view_layer.update(); W=F.o.matrix_world; suis(s.H,W@F.cadre(.83,.965,0.,rad(-24+chap))); colle(F,9,s.F,4); rideau(F,s.F[1],0,((.03,-.05,.10),(-.09,-.06,.02),(-.12,-.09,-.22),(-.07,-.10,-.46),(-.14,-.12,-.66)),flotte,.038,6,.055)
        if sif is not None:
            R=lambda y,z,x:Euler((0,rad(y),0)).to_matrix().to_4x4()@Matrix.Rotation(rad(z),4,'Z')@Matrix.Rotation(rad(x),4,'X'); M=F.cadre(.5+.115*coin,.492-.012*coin,.02)@R(-40+8*coin,13-34*coin,-38+20*coin)
            if tombe is None: sifflet(M,sif,parent=F.o,mats=s.S)
            else: # il lui échappe : chute, puis il reste sur la table
                M=W@F.cadre(.53,.470,.05)@R(-40,-10-430*min(tombe,.26),-20); z=M.translation.z; sol=.045; tc=math.sqrt(max(.01,(z-sol)/9.)); M.translation.z=max(sol,z-9.*tombe**2) if tombe<tc else sol+.10*max(0.,math.sin(math.pi*min(1.,(tombe-tc)/.16))); M.translation.y=min(M.translation.y,.10)-.55*min(tombe,tc+.1); sifflet(M,sif,parent=s.G and None,mats=s.S).name='sifflet_seul'
        return F
    def nettoie(s):
        for o in [o for o in bpy.data.objects if o.name.startswith('sifflet_seul')]: efface(o)
class Decembre:
    """la facture de décembre : fabriquée une fois, on la déplace et on change ses pièces"""
    def __init__(s):
        D=s.D=personnage('decembre','DÉCEMBRE','#c23a3a','#e0605a',5,(.77,.02,0),rad(-13),w=.74,h=1.02,z=.29,yeux=((.32,.655,.128),(.685,.668,.115)),regard=(-.85,.10),paupiere=.30,pupille=.46,sourcils=((.30,.83,-14),(.70,.835,14)),bouche=None,penche=-.05,fac=dict(lignes=['Abonnement','Consommation','Taxes et contributions','Rien de plus, promis'],montants=['••,•• €']*3+['0,00 €'],total='30,00 €'))
        N,B,R=D.M['noir'],D.M['blanc'],D.M['rouge']; s.V={}; m=D.cadre(.5,.505,.008)
        def note(n,f): a=set(bpy.data.objects); f(); s.V[n]=[o for o in bpy.data.objects if o not in a]
        note('sourire',lambda:grimace(m,N,B,.25,.080,D.g,sourire=.045)); note('rire',lambda:grimace(m,N,B,.27,.105,D.g,sourire=.060)); D.M['blanc']=papier('moufle_rouge',None,'#d22f36',froisse=.25,trans=.10); bonnet(D.cadre(.52,.999,0.,rad(-7))@Matrix.Translation((0,.035,0)),.36,.225,D.g)
        note('doigt0',lambda:bras(D,.045,.47,[(-.45,-.12,.44),(-.42,-.30,.34),(-.41,-.42,.40)],'index',(90,-70,0),k=1.05,larg=.095,pas=.034,miroir=True)); note('doigt1',lambda:bras(D,.045,.47,[(-.46,-.12,.46),(-.52,-.30,.42),(-.55,-.44,.46)],'index',(90,-82,0),k=1.10,larg=.095,pas=.034,miroir=True)); bras(D,.955,.47,[(.46,-.05,.44),(.54,-.10,.34),(.36,-.20,.36)],'moufle',(90,60,0),k=.90,larg=.095,pas=.034)
    def pose(s,x=9.,z=0.,rz=-13.,roulis=0.,ecrase=0.,doigt=0,rire=0):
        G=s.D.G; G.location=(x,.02,z); G.rotation_euler=(0,rad(roulis),rad(rz)); G.scale=(1+.5*ecrase,1+.5*ecrase,1-ecrase)
        for n,o in s.V.items(): [setattr(q,'hide_render',n not in(f'doigt{doigt}','rire' if rire else 'sourire')) for q in o]
class Voleuse:
    """la même facture, en pied, dans la cuisine : corps, jambes, bras, yeux et bouche reposés à chaque image"""
    #        chemin du bras (repère du papier), rotation de la main, forme
    DROIT=dict(bocal=([(.60,-.03,1.02),(.85,.02,1.13),(.99,.08,1.02),(1.03,.10,.74)],(90,192,0),'moufle'),sort=([(.60,-.05,.98),(.78,-.02,1.24),(.93,.02,1.36),(1.03,.04,1.26)],(90,188,0),'moufle'),montre=([(.60,-.12,.60),(.80,-.30,.66),(.86,-.46,.86),(.80,-.52,1.00)],(84,-6,6),'moufle'),
        cache=([(.62,.04,.58),(.76,.14,.44),(.66,.30,.36),(.40,.34,.40)],(90,70,0),'moufle'),rase=([(.60,-.10,.82),(.74,-.20,.96),(.84,-.32,.94),(.88,-.40,.80)],(90,176,0),'moufle'),haut=([(.62,-.08,.72),(.80,-.14,.90),(.88,-.20,1.12),(.86,-.24,1.30)],(90,-6,0),'ouverte'))
    GAUCHE=dict(chut=([(-.62,-.10,.52),(-.60,-.24,.40),(-.38,-.40,.36),(-.08,-.42,.42)],(90,0,0),'index'),pointe=([(-.60,-.14,.62),(-.70,-.34,.62),(-.62,-.60,.72),(-.42,-.86,.84)],(58,-20,-12),'index'),rase=([(-.60,-.10,.82),(-.74,-.20,.96),(-.84,-.32,.94),(-.88,-.40,.80)],(90,-176,0),'moufle'),
        haut=([(-.62,-.08,.72),(-.80,-.14,.90),(-.88,-.20,1.12),(-.86,-.24,1.30)],(90,6,0),'ouverte'),joue=([(-.62,-.10,.50),(-.72,-.26,.48),(-.62,-.38,.60),(-.47,-.36,.72)],(90,-16,0),'ouverte'),murmure=([(-.62,-.12,.52),(-.66,-.32,.50),(-.52,-.46,.62),(-.34,-.44,.70)],(90,-34,0),'moufle'))
    def __init__(s):
        im=I.facture('cal','JANVIER',VIOLET['accent'],3,**{k:JANVIER[k] for k in('lignes','montants','total','barre')}); s.mats=[papier('corps_j',im),papier('tranche_j',None,'#fbf8f0',froisse=.1)]; s.E=yeux_mats(VIOLET['clair']); s.T=teintes(); s.H=chapeau(Matrix(),.32,.135,None,s.T); s.G=None
        s.M=dict(accent=papier('accent_j',None,VIOLET['clair'],froisse=.25),blanc=papier('gant_j',None,GANT,froisse=.25,trans=.12),noir=matiere('encre','#141216',.8),rouge=papier('langue',None,'#cf4244',froisse=.1),dents=papier('dents_j',None,'#ebe6da',froisse=.25,trans=.12),laiton=matiere('laiton','#d9a441',.22,1.),acier=matiere('acier','#c9ccd2',.18,1.),tole=matiere('tole_j','#17181c',.28,Coat_Weight=.8,Coat_Roughness=.08))
    def _bras(s,P,b,brise=(0,0,0)):
        """b : nom d'une pose, ou [pose, pose suivante, avancement]"""
        a,c,t=b if isinstance(b,(list,tuple)) else (b,b,0.); (p,r,f),(q,w,g)=P[a],P[c]; p,q=chemin(p,8)[0],chemin(q,8)[0]; u=np.linspace(0,1,8)[:,None]; m=p+(q-p)*t+np.array((0,-.16,.06))*math.sin(math.pi*t)*u+np.array(brise)*u*u; return [tuple(x) for x in m[1:]],[x+(y-x)*t for x,y in zip(r,w)],g if t>.5 else f
    def pose(s,x=-.44,haut=0.,tourne=9.,roulis=0.,penche=.16,incline=0.,ecrase=0.,regard=(0,0),paup=0.,pupille=.44,grand=1.,sourcils=(18,-16,0.),bouche='o',droit='bocal',gauche='chut',pieds=((-.26,0,0),(.26,0,0)),pieces=0,brise=(0,0,0),chap=0.,flotte=0.,eventail=0.,**_):
        if s.G: efface(s.G)
        G=s.G=groupe('janvier',(x,0,0),rad(tourne)); F=Feuille('corps_j',None,1.,1.4,3,parent=G,penche=penche,mats=s.mats); F.o.location=(0,0,.44+haut); F.o.rotation_euler=(rad(incline),rad(roulis),0); F.o.scale=(1+.5*ecrase,1,1-ecrase); F.G,F.g,F.M=G,F.o,s.M; g=F.o; p=paup if isinstance(paup,(list,tuple)) else (paup,paup); N,B,R=s.M['noir'],s.M['dents'],s.M['rouge']
        for (u,v,r),q in zip(((.33,.672,.172),(.68,.686,.152)),p): oeil(F.cadre(u,v,.004),r*grand,regard,q,s.E,g,pupille=pupille/grand)
        a,b,dz=sourcils; sourcil(F.cadre(.31,.835+dz,.012,rad(a)),N,.25,parent=g); sourcil(F.cadre(.70,.84+dz,.012,rad(b)),N,.22,parent=g); m=F.cadre(.5,.505,.008); f=bouche
        if f=='dents': grimace(m,N,B,.32,.12,g)
        elif f=='rire': grimace(m,N,B,.36,.115,g,sourire=.055)
        elif f=='e': grimace(m,N,B,.27,.086,g,sourire=.022)
        elif f in('o','a','cri','u'): r,h={'o':(.062,1.3),'a':(.094,1.45),'cri':(.110,1.7),'u':(.042,1.1)}[f]; bouche_o(m,N,R,r,g,h)
        elif f in('m','triste'): l=.18; k=.017*(1 if f=='m' else -1); decoupe('trait',[(-l/2+l*i/7,-k*(1-(2*i/7-1)**2),-l/2+l*(i+1)/7,-k*(1-(2*(i+1)/7-1)**2),.013) for i in range(7)],N,.012,g,fond=.006,pas=.003).matrix_local=m
        bpy.context.view_layer.update(); h=.44+haut; T_=math.sin(rad(roulis))
        for i,(hx,(px,py,pz)) in enumerate(zip((-.24,.24),pieds)): z=h+.07-hx*T_; accordeon('jambe',[(hx,.02,z),((hx+px)/2+.03*(-1)**i,py/2-.02,pz*.5+z*.60),(px,-.02+py,.14+pz)],s.M['accent'],larg=.13,parent=G); pince((px,-.02+py,pz),s.M['tole'],s.M['acier'],G,rz=rad((14,-14)[i]),rx=rad(-55*pz/.2))
        q,r,f=s._bras(s.DROIT,droit,brise); D=bras(F,.955,.50,q,f,r)
        if pieces: # deux pièces en éventail entre le pouce et la moufle
            for i in range(pieces): o=jeton((-.030,.052)[i],(.105,.120)[i],(.024,.046)[i],k=1.05,rz=.3+.8*i,parent=D); o.rotation_euler=(rad(-4),rad((-9,9)[i]*eventail),.3+.8*i); o.location.x+=(-.035,.045)[i]*eventail; o.location.y+=.035*eventail
            c=decoupe('pouce',[(.035,.03,.0,.115,.024)],s.M['blanc'],.014,D,pas=.004); c.location.z=.066
        q,r,f=s._bras(s.GAUCHE,gauche); bras(F,.045,.50,q,f,r,k=1.15,miroir=True); bpy.context.view_layer.update(); suis(s.H,F.o.matrix_world@F.cadre(.77,.975,0.,rad(-15+chap))); colle(F,7,s.T,6); rideau(F,s.T[1],0,((.03,-.05,.08),(-.08,-.06,.0),(-.10,-.08,-.20),(-.05,-.09,-.40)),flotte,.032,5,.045); return F
def vise(C,p,v,net):
    """caméra : place, point visé, point net"""
    C.location=p; d=V(v)-V(p); C.rotation_mode='QUATERNION'; C.rotation_quaternion=d.to_track_quat('-Z','Y'); C.data.dof.focus_distance=(V(net)-V(p)).dot(d.normalized())
def film(D,jeu,e,q,lieu,liste):
    if lieu=='salle':
        L=salle(); S=Suspecte(); X=Decembre(); cadrage(); C=bpy.context.scene.camera; c0,v0=V(CAM),V(VISE); b,h=scan(); lum=[(l,l.data.energy) for l in bpy.data.objects if l.type=='LIGHT' and l not in(b,h)]
    else:
        A=decor_minuit(ciel_de_fete(0.),(-.95,4.55,0.,.60),('23:59','00:00')); S=Voleuse(); P=Pluie(150,A['T']); C=camera((0,-6,2),(0,0,1),41,(0,0,1),.030); nuit=next(n for n in bpy.data.materials['nuit'].node_tree.nodes if n.type=='TEX_IMAGE'); feu=[(l,l.data.energy,tuple(l.data.color)) for l in A['feu']]; or_=aire((1.25,-3.3,3.1),(.36,-.46,1.5),1,'#ffe3b0',1.5)
    for i in liste:
        k=dict(jeu[i]); o=f'{D}/{i:04d}.png'
        if os.path.exists(o): continue
        if lieu=='salle':
            S.nettoie(); X.pose(**k.pop('decembre',{})); S.pose(**{('goutte_' if a=='goutte' else a):x for a,x in k.items()}); a=k.get('lampe',0); L.rotation_euler=(rad(a*.30),rad(a),0); z=k.get('zoom',0.); dv=V((0,0,.04*z)); vise(C,c0.lerp(v0,z)+dv*2,v0+dv,(0,.30,1.05)); f=k.get('noirceur',0.); y=k.get('scan'); b.hide_render=h.hide_render=y is None
            for l,w in lum: l.data.energy=w*(1-f)
            if y is not None: b.location.z=1.62-1.75*y; b.data.energy=150*k.get('force_scan',1.); h.data.energy=17*k.get('halo_scan',1.)
            x=.10
        else:
            S.pose(**k); t=k['t']; v=nuit.image; n=f'{TMP}/nuit{os.getpid()}.png'; ciel_de_fete(t).save(n); nuit.image=bpy.data.images.load(n,check_existing=False); nuit.image.pack(); v.users==0 and bpy.data.images.remove(v); f,c=eclat(t)
            for l,w,c0 in feu: l.data.energy=w*(.30+1.15*f); l.data.color=[.45*a+.55*b for a,b in zip(c0,c)]
            for j,g in enumerate(A['horloges']): [setattr(o_,'hide_render',j!=k['heure']) for o_ in g.children]
            or_.data.energy=k.get('eclat_or',0.)+.001; P.pose(k['pluie']); fx,fz,fr=k['espion']; A['fakto'].location=(fx,4.55,fz); A['fakto'].rotation_euler=(0,rad(fr),rad(-16)); vise(C,*k['cam']); x=.35
        rend(o+'.t.png',q,e,expo=x,graine=i); os.remove(o+'.t.png.brut.png'); os.replace(o+'.t.png',o)
if __name__=='__main__':
    D,J=sys.argv[2:4]; e=float(sys.argv[4]) if len(sys.argv)>4 else .5; q=int(sys.argv[5]) if len(sys.argv)>5 else 20; os.makedirs(D,exist_ok=True); jeu=json.load(open(J))['images']; R=range(int(os.environ.get('DEB','0')),len(jeu),int(os.environ.get('PAS','1')))
    if os.environ.get('IMAGES'): R=[int(x) for x in os.environ['IMAGES'].split(',')]
    for l in('salle','cuisine'):
        N=[i for i in R if jeu[i]['lieu']==l and not os.path.exists(f'{D}/{i:04d}.png')]
        if N and os.environ.get('LIEU',l)==l: film(D,jeu,e,q,l,N)
