"""python blender_rendu.py <dossier> [--ech 1] [--n 14] : calcule les images préparées par vers_blender.mjs → <dossier>/f/00442.png.
Rendu réaliste (Blender Cycles, processeur seul). Travaille en continu : prend l'image suivante, l'efface de la réserve, s'arrête quand l'export a fini."""
import bpy,sys,json,math,time,os,glob,colorsys
import numpy as np
from PIL import Image,ImageFilter
from mathutils import Vector,Matrix,Quaternion
from carte_graphique import carte
A=sys.argv[1:]; opt=lambda k,d:type(d)(A[A.index('--'+k)+1]) if '--'+k in A else d
ici=os.path.dirname(os.path.abspath(__file__)); DOS=A[0]; B=lambda p:Vector((p[0],-p[2],p[1]))
def calcule(glb,J,out):
    t0=time.time(); PLA=J.get('plateau'); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; bpy.context.preferences.edit.keyframe_new_interpolation_type='LINEAR'; bpy.ops.import_scene.gltf(filepath=glb)
    for o in list(bpy.data.objects):
        if o.type in('LIGHT','CAMERA'): bpy.data.objects.remove(o)
    # --- mouvement pendant la pose : deux positions, de part et d'autre de l'image 1 ---
    S.frame_set(1)
    for n,(a,b) in J['bouge'].items():
        o=bpy.data.objects.get(n)
        if not o: continue
        o.rotation_mode='QUATERNION'; q0=None
        for f,m in ((.5,a),(1.5,b)):
            q=Quaternion((m[6],m[3],-m[5],m[4]))
            if q0 and q0.dot(q)<0: q=-q
            q0=q; o.location=(m[0],-m[2],m[1]); o.rotation_quaternion=q; o.scale=(m[7],m[9],m[8]); [o.keyframe_insert(c,frame=f) for c in ('location','rotation_quaternion','scale')]
    # --- caméra : même place, vraie mise au point ---
    c=bpy.data.cameras.new('c'); c.sensor_fit='VERTICAL'; C=bpy.data.objects.new('c',c); S.collection.objects.link(C); S.camera=C; P,L=B(J['p']),B(J['l']); C.rotation_mode='QUATERNION'
    for f,k in ((.5,J['pose'][0]),(1.5,J['pose'][1])): p_,l_=B(k['p']),B(k['l']); C.location=p_; C.rotation_quaternion=(l_-p_).to_track_quat('-Z','Y'); C.keyframe_insert('location',frame=f); C.keyframe_insert('rotation_quaternion',frame=f); c.angle=math.radians(k['fov']); c.keyframe_insert('lens',frame=f)
    c.angle=math.radians(J['fov']); c.dof.use_dof=True; c.dof.focus_distance=opt('net',(L-P).length); c.dof.aperture_fstop=(c.lens/1000)/(2*J['ap']*opt('flou',1.0)); c.dof.aperture_blades=7
    # --- lumière : photo de studio + soleil à travers une vraie fenêtre + grande lampe douce ---
    W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; N,K=W.node_tree.nodes,W.node_tree.links; N.clear(); co,mp,im,bg,ou=[N.new(x) for x in('ShaderNodeTexCoord','ShaderNodeMapping','ShaderNodeTexEnvironment','ShaderNodeBackground','ShaderNodeOutputWorld')]
    im.image=bpy.data.images.load(f'{ici}/objets/{opt("ciel","photo_studio_loft_hall")}/1k.hdr'); mp.inputs['Rotation'].default_value[2]=J['angle']+opt('tour',0.0); bg.inputs[1].default_value=PLA['env'] if PLA else opt('env',.5); K.new(co.outputs['Generated'],mp.inputs[0]); K.new(mp.outputs[0],im.inputs[0]); K.new(im.outputs[0],bg.inputs[0]); K.new(bg.outputs[0],ou.inputs[0])
    def lampe(t,p,v,e,coul,**k):
        l=bpy.data.lights.new('l',t); o=bpy.data.objects.new('l',l); S.collection.objects.link(o); o.location=B(p); o.rotation_euler=(B(v)-B(p)).to_track_quat('-Z','Y').to_euler(); l.energy=e; l.color=coul; [setattr(l,a,b) for a,b in k.items()]; return o
    def rayon(k,x): # cône de lumière : plus vif près du projecteur et vu de face, transparent ailleurs
        p,v=B(x['p']),B(x['v']); d=v-p; bpy.ops.mesh.primitive_cone_add(vertices=64,radius1=x['r'],radius2=.12,depth=d.length,end_fill_type='NOTHING',location=(p+v)/2,rotation=(-d).to_track_quat('Z','Y').to_euler()); o=bpy.context.object; bpy.ops.object.shade_smooth(); o.visible_shadow=False; o.visible_diffuse=False; o.visible_glossy=False
        m=bpy.data.materials.new('rayon'); m.use_nodes=True; T=m.node_tree; T.nodes.clear(); N_=T.nodes.new; e=N_('ShaderNodeEmission'); e.inputs[0].default_value=(*x['c'],1); tr=N_('ShaderNodeBsdfTransparent'); ad=N_('ShaderNodeAddShader'); lw=N_('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.5; mi=N_('ShaderNodeMath'); mi.operation='SUBTRACT'; mi.inputs[0].default_value=1; pw=N_('ShaderNodeMath'); pw.operation='POWER'; pw.inputs[1].default_value=2.4; tc=N_('ShaderNodeTexCoord'); sx=N_('ShaderNodeSeparateXYZ'); mr=N_('ShaderNodeMapRange'); mr.inputs[1].default_value=-d.length/2; mr.inputs[2].default_value=d.length/2; p2=N_('ShaderNodeMath'); p2.operation='POWER'; p2.inputs[1].default_value=1.6; mu=N_('ShaderNodeMath'); mu.operation='MULTIPLY'; m2=N_('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=x['f']; ou_=N_('ShaderNodeOutputMaterial'); K_=T.links.new
        K_(lw.outputs['Facing'],mi.inputs[1]); K_(mi.outputs[0],pw.inputs[0]); K_(tc.outputs['Object'],sx.inputs[0]); K_(sx.outputs[2],mr.inputs[0]); K_(mr.outputs[0],p2.inputs[0]); K_(pw.outputs[0],mu.inputs[0]); K_(p2.outputs[0],mu.inputs[1]); K_(mu.outputs[0],m2.inputs[0]); K_(m2.outputs[0],e.inputs[1]); K_(e.outputs[0],ad.inputs[0]); K_(tr.outputs[0],ad.inputs[1]); K_(ad.outputs[0],ou_.inputs[0]); m.cycles.emission_sampling='NONE'; o.data.materials.append(m)
    if PLA: # un film peut donner sa propre lumière (projecteurs d'un plateau, rayons visibles)
        for l in PLA['lampes']:
            if l['e']<1: continue
            if l['t']=='SPOT': lampe('SPOT',l['p'],l['v'],l['e'],l['c'],spot_size=math.radians(l['angle']),spot_blend=.35,shadow_soft_size=l['size'])
            else: lampe(l['t'],l['p'],l['v'],l['e'],l['c'],shape='DISK',size=l['size'])
        for k,x in enumerate(PLA['rayons']): rayon(k,x)
    else:
        sol=Vector((-15,13,17)); vise=Vector((opt('vx',.6),opt('vy',2.7),-1.2)); d=(vise-sol).normalized(); lampe('SUN',sol,vise,opt('soleil',7.0),(1,.80,.55),angle=math.radians(1.1))
        lampe('AREA',(-7,9,11),(0,2,0),opt('cle',700.0),(1,.88,.74),shape='DISK',size=5.5); lampe('AREA',(8,5,7),(0,2,0),opt('deb',150.0),(.72,.86,1),shape='DISK',size=6); lampe('AREA',(4.5,8.5,-3.2),(0,2.6,0),opt('contre',420.0),(1,.78,.5),shape='DISK',size=2.2)
        if opt('fenetre',1): # un cadre percé de carreaux entre le soleil et la pièce : le soleil dessine la fenêtre sur le mur
            def mat(n,coul): m=bpy.data.materials.new(n); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*coul,1); return m
            q=(B(vise)-B(sol)).to_track_quat('-Z','Y'); o0=B(sol)+(B(vise)-B(sol))*.42; M=q.to_matrix().to_4x4(); M.translation=o0; vs,fs=[],[]
            def r(x0,x1,y0,y1): i=len(vs); vs.extend([(x0,y0,0),(x1,y0,0),(x1,y1,0),(x0,y1,0)]); fs.append((i,i+1,i+2,i+3))
            lx,ly,b=3.1,5.0,.13; r(-40,-lx,-40,40); r(lx,40,-40,40); r(-lx,lx,ly,40); r(-lx,lx,-40,-ly)
            for x in(-lx/3,lx/3): r(x-b,x+b,-ly,ly)
            for y in(-ly*.5,0,ly*.5): r(-lx,lx,y-b,y+b)
            me=bpy.data.meshes.new('f'); me.from_pydata(vs,[],fs); fo=bpy.data.objects.new('f',me); fo.matrix_world=M; S.collection.objects.link(fo); me.materials.append(mat('noir',(0,0,0)))
            for a in('visible_camera','visible_glossy','visible_diffuse','visible_transmission','visible_volume_scatter'): setattr(fo,a,False)
    # --- matières ---
    def pr(m): return next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None) if m and m.node_tree else None
    hx=lambda h:tuple((lambda v:v/12.92 if v<=.04045 else((v+.055)/1.055)**2.4)(int(h[i:i+2],16)/255) for i in(1,3,5))
    proche=lambda a,h,s=.03:sum((x-y)**2 for x,y in zip(a[:3],hx(h)))<s*s
    MAT={} # nom d'objet (ou de groupe) → matières qu'il porte
    for o in bpy.data.objects:
        if o.type!='MESH': continue
        q=o; noms=set()
        while q: noms.add(q.name.split('~')[0].split('.')[0]); q=q.parent
        for sl in o.material_slots: MAT.setdefault(sl.material,set()).update(noms)
    def photo(m,n,ech,relief=.3,couleur=0.0,rugo=None): # vraie matière (Poly Haven, CC0) projetée sur l'objet
        p=pr(m); T=m.node_tree; N,K=T.nodes,T.links; tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(ech,)*3; K.new(tc.outputs['Object'],mp.inputs[0])
        def im(f,cs): t=N.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{ici}/objets/{n}/{f}.jpg',check_existing=True); t.image.colorspace_settings.name=cs; t.projection='BOX'; t.projection_blend=.25; K.new(mp.outputs[0],t.inputs[0]); return t
        b=N.new('ShaderNodeBump'); b.inputs['Strength'].default_value=relief; b.inputs['Distance'].default_value=.03; K.new(im('disp','Non-Color').outputs[0],b.inputs['Height']); K.new(b.outputs[0],p.inputs['Normal'])
        if rugo is not None: r=N.new('ShaderNodeMapRange'); r.inputs[3].default_value,r.inputs[4].default_value=rugo; K.new(im('rough','Non-Color').outputs[0],r.inputs[0]); K.new(r.outputs[0],p.inputs['Roughness'])
        if couleur: # garde la teinte de l'objet, prend les veines de la photo
            x=N.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=couleur; g=N.new('ShaderNodeBrightContrast'); g.inputs[1].default_value=.35; g.inputs[2].default_value=.5; K.new(im('diff','sRGB').outputs[0],g.inputs[0]); e=p.inputs['Base Color']
            if e.is_linked: K.new(e.links[0].from_socket,x.inputs[6])
            else: x.inputs[6].default_value=e.default_value
            K.new(g.outputs[0],x.inputs[7]); K.new(x.outputs[2],e)
    for m,noms in MAT.items():
        p=pr(m)
        if not p: continue
        I=p.inputs
        if noms&{'cochon','coach','salade','ballon'} and not I['Base Color'].is_linked: h_,s_,v_=colorsys.rgb_to_hsv(*I['Base Color'].default_value[:3]); I['Base Color'].default_value=(*colorsys.hsv_to_rgb(h_,min(1,s_*(1.0 if 'cochon' in noms else 1.12)),v_),1)
        ro,co,me=I['Roughness'].default_value,I['Coat Weight'].default_value,I['Metallic'].default_value; lie=I['Base Color'].is_linked
        if 'mur' in noms: photo(m,'painted_plaster_wall',.22,.55,0,(.55,.95))
        elif 'tapis' in noms: photo(m,'rubberized_track',.55,.6,0,(.6,.95))
        elif 'caisse' in noms and not lie: photo(m,'plywood',.5,.25,.85,(.45,.8))
        elif 'tableau' in noms and lie: I['Roughness'].default_value=.42; I['Coat Weight'].default_value=.12; K_=m.node_tree.links; K_.new(I['Base Color'].links[0].from_socket,I['Emission Color']); I['Emission Strength'].default_value=opt('tab',.45)
        elif noms&{'cochon','coach'} and co>.4 and me<.3 and not lie: I['Subsurface Weight'].default_value=.3; I['Subsurface Radius'].default_value=(1,.42,.32); I['Subsurface Scale'].default_value=.16; I['Coat Roughness'].default_value=.04; I['Roughness'].default_value=max(ro,.32)
        elif 'mot' in noms and not lie:
            q=I['Base Color'].default_value; h_,s_,v_=colorsys.rgb_to_hsv(*q[:3]); q[:3]=colorsys.hsv_to_rgb(h_,min(1,s_*1.1),v_*.82); I['Emission Strength'].default_value*=.3; I['Coat Weight'].default_value=min(co,.5); I['Coat Roughness'].default_value=.12
        elif 'ampoule' in noms: q=I['Emission Color'].default_value; fort=I['Emission Strength'].default_value>1; q[:3]=(1,.62,.22) if fort else (1,.35,.08); I['Emission Strength'].default_value=9 if fort else 1.2; I['Base Color'].default_value=(1,.8,.5,1); m.cycles.emission_sampling='NONE'
        elif 'led' in noms: I['Coat Weight'].default_value=0; I['Specular IOR Level'].default_value=.2; I['Emission Strength'].default_value*=1.5; m.cycles.emission_sampling='NONE'
        elif 'rideau' in noms or 'velours' in noms: I['Sheen Weight'].default_value=.9; I['Sheen Roughness'].default_value=.35; I['Roughness'].default_value=.85; photo(m,'terry_cloth',.9 if 'velours' in noms else .5,.22,0)
        elif 'sol' in noms: I['Roughness'].default_value=.14; I['Coat Weight'].default_value=.6
        elif 'podium' in noms: I['Roughness'].default_value=.22; I['Coat Weight'].default_value=.8; I['Coat Roughness'].default_value=.05
        elif 'duvet' in noms: I['Sheen Weight'].default_value=1; I['Subsurface Weight'].default_value=.3; I['Subsurface Scale'].default_value=.1
        elif 'minuteur' in noms and co>.6 and me<.3 and not lie: I['Coat Roughness'].default_value=.04; I['Roughness'].default_value=max(ro,.28)
        elif 'ballon' in noms: I['Subsurface Weight'].default_value=.15; I['Subsurface Radius'].default_value=(1,.4,.2); I['Subsurface Scale'].default_value=.2
        elif 'salade' in noms and lie is False and co<.6: I['Transmission Weight'].default_value=0; I['Subsurface Weight'].default_value=.35; I['Subsurface Radius'].default_value=(.4,1,.2); I['Subsurface Scale'].default_value=.08
    # --- vrais poils sur le tissu éponge ---
    if opt('poils',1):
        for o in [o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('pelage')]:
            aire=sum(f.area for f in o.data.polygons); md=o.modifiers.new('p','PARTICLE_SYSTEM'); md.particle_system.seed=7; st=md.particle_system.settings; st.type='HAIR'; st.count=int(min(70000,max(1500,aire*9000))); st.hair_length=.034; st.hair_step=2; st.render_step=1; st.display_step=1; st.root_radius=.016; st.tip_radius=.011; st.radius_scale=1; st.use_advanced_hair=True; st.length_random=.35; st.factor_random=.006; st.brownian_factor=.012
            if PLA: # sous les projecteurs, les poils courts se font de l'ombre : on les réveille un peu
                for sl in o.material_slots: p=pr(sl.material); p.inputs['Emission Color'].default_value=p.inputs['Base Color'].default_value; p.inputs['Emission Strength'].default_value=.3; sl.material.cycles.emission_sampling='NONE'
        for o in [o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('fourrure')]: # longs poils souples, en touffes
            aire=sum(f.area for f in o.data.polygons); md=o.modifiers.new('p','PARTICLE_SYSTEM'); md.particle_system.seed=3; st=md.particle_system.settings; st.type='HAIR'; st.count=int(min(9000,max(500,aire*420))); st.hair_length=.2; st.hair_step=4; st.render_step=3; st.display_step=2; st.child_type='SIMPLE'; st.rendered_child_count=opt('touffe',14); st.child_radius=.075; st.child_roundness=.6; st.clump_factor=.55; st.clump_shape=.2; st.roughness_1=.012; st.roughness_1_size=.4; st.roughness_endpoint=.03; st.child_length=.95; st.root_radius=.011; st.tip_radius=.003; st.radius_scale=1; st.use_advanced_hair=True; st.length_random=.3; st.brownian_factor=.02; st.normal_factor=.02; st.object_align_factor[2]=-.012
            for sl in o.material_slots: # couleur : racines sombres, pointes claires, reflet doux
                m=sl.material
                if m.get('poil'): continue
                m['poil']=1; p=pr(m); T=m.node_tree; hi=T.nodes.new('ShaderNodeHairInfo'); mx=T.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; c0=p.inputs['Base Color'].default_value[:3]; h_,s_,v_=colorsys.rgb_to_hsv(*c0); mx.inputs[6].default_value=(*colorsys.hsv_to_rgb(h_,min(1,s_*1.05),min(1,v_*1.05)),1); mx.inputs[7].default_value=(*colorsys.hsv_to_rgb((h_-.02)%1,s_*.86,1.0),1); T.links.new(hi.outputs['Intercept'],mx.inputs[0]); T.links.new(mx.outputs[2],p.inputs['Base Color']); T.links.new(mx.outputs[2],p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value=.16; m.cycles.emission_sampling='NONE'; p.inputs['Roughness'].default_value=.5; p.inputs['Specular IOR Level'].default_value=.35
    if opt('brume',0.0): # poussière dans la lumière : les rayons du soleil se voient
        bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; o.scale=(26,20,15); o.location=B((0,7,4)); m=bpy.data.materials.new('brume'); m.use_nodes=True; T=m.node_tree; T.nodes.clear(); v=T.nodes.new('ShaderNodeVolumeScatter'); v.inputs['Density'].default_value=opt('brume',0.0); v.inputs['Anisotropy'].default_value=.45; v.inputs['Color'].default_value=(1,.93,.82,1); T.links.new(v.outputs[0],T.nodes.new('ShaderNodeOutputMaterial').inputs['Volume']); o.data.materials.append(m)
    # --- laser vert, lampes du film ---
    for o in bpy.data.objects:
        if o.name.startswith('laser') and o.type=='MESH':
            m=bpy.data.materials.new('laser'); m.use_nodes=True; T=m.node_tree; T.nodes.clear(); e=T.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(.02,1,.3,1); e.inputs[1].default_value=14; T.links.new(e.outputs[0],T.nodes.new('ShaderNodeOutputMaterial').inputs[0]); o.data.materials.clear(); o.data.materials.append(m)
    for l in J['lampes']:
        if l['type']=='PointLight' and l['i']>.05: lampe('POINT',l['p'],(l['p'][0],0,l['p'][2]),l['i']*9,l['c'],shadow_soft_size=.4)
    S.render.engine='CYCLES'; Y=S.cycles; carte(S); Y.samples=opt('n',14); Y.seed=J['i']; Y.use_adaptive_sampling=True; Y.adaptive_threshold=opt('seuil',.03); Y.use_denoising=True; Y.denoiser='OPENIMAGEDENOISE'; Y.max_bounces=5; Y.diffuse_bounces=2; Y.glossy_bounces=3; Y.transmission_bounces=4; Y.transparent_max_bounces=6; Y.caustics_reflective=Y.caustics_refractive=False; Y.sample_clamp_indirect=4
    if opt('gi',1): Y.use_fast_gi=True; Y.fast_gi_method='REPLACE'; Y.ao_bounces_render=1; W.light_settings.distance=4
    S.render.use_motion_blur=True; S.render.motion_blur_shutter=1.0; S.render.threads_mode='FIXED'; S.render.threads=4; S.render.resolution_x,S.render.resolution_y=1080,1920; S.render.resolution_percentage=int(opt('ech',1.0)*100)
    S.view_settings.view_transform='Khronos PBR Neutral'; S.view_settings.look='None'; S.view_settings.exposure=opt('expo',0.0); S.render.image_settings.file_format='PNG'; S.render.image_settings.compression=15; S.render.filepath=out+'.tmp.png'
    t1=time.time(); bpy.ops.render.render(write_still=True); etalonne(out+'.tmp.png',out); os.remove(out+'.tmp.png'); return t1-t0,time.time()-t1
def etalonne(src,out): # couleurs, halo doux des hautes lumières, bords assombris
    im=Image.open(src).convert('RGB'); s0=np.asarray(im,np.float32)/255; l=(s0@np.array([.2126,.7152,.0722],np.float32))[...,None]; a=l+(s0-l)*opt('sat',1.05); h,w=a.shape[:2]
    hl=np.clip((s0-.80)/.2,0,1); g=np.asarray(Image.fromarray((hl*255).astype('uint8')).filter(ImageFilter.GaussianBlur(w/42)),np.float32)/255; a=1-(1-np.clip(a,0,1))*(1-g*.22)
    y,x=np.mgrid[0:h,0:w]; v=((x/w-.5)**2*.9+(y/h-.5)**2); a*=(1-.42*v)[...,None]; a=np.clip(a,0,1); a=a+(a*a*(3-2*a)-a)*opt('ctr',.22); Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(out,compress_level=2)
# --- boucle : l'image la plus ancienne de la réserve ---
os.makedirs(DOS+'/f',exist_ok=True); faits=0; T0=time.time()
while True:
    L=sorted(glob.glob(DOS+'/p_*.json'))
    if not L:
        if os.path.exists(DOS+'/fini'): break
        time.sleep(1); continue
    js=L[0]; n=os.path.basename(js)[2:-5]; J=json.load(open(js)); a,b=calcule(js[:-5]+'.glb',J,f'{DOS}/f/{n}.png'); os.remove(js[:-5]+'.glb'); os.remove(js); faits+=1
    print(f'image {n} : préparation {a:.0f} s, rendu {b:.0f} s ({(time.time()-T0)/faits:.0f} s/image)',flush=True)
