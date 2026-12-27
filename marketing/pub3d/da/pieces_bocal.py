"""python pieces_bocal.py [nombre] : fait tomber de vraies pièces dans le bocal (simulation physique) et garde leur position dans pieces_bocal.json."""
from atelier import *
BOCAL=[(0,0),(.40,0),(.475,.025),(.50,.085),(.50,1.08),(.487,1.17),(.44,1.255),(.395,1.305),(.388,1.33),(.388,1.40),(.408,1.415),(.412,1.445),(.398,1.468),(.375,1.468),(.358,1.45),(.356,1.33),(.366,1.30),(.41,1.245),(.455,1.165),(.467,1.08),(.467,.11),(.445,.075),(.38,.058),(0,.064)]
if __name__=='__main__':
    n=int(sys.argv[1]) if len(sys.argv)>1 else 130; S=neuf(); K=10.; S.gravity=(0,0,-98); bpy.ops.rigidbody.world_add(); W=S.rigidbody_world; W.substeps_per_frame=20; W.solver_iterations=30; S.frame_end=W.point_cache.frame_end=470
    int_=[(r*K,z*K) for r,z in BOCAL if (r,z) in BOCAL[14:]]; vs=int_+[(int_[0][0],160)][::-1]; vs=[(int_[0][0],160.)]+int_; ext=[(0,-2.),(7,-2.),(7,160.)]; o=tour('bocal',ext+vs,None,48); bpy.context.view_layer.objects.active=o; bpy.ops.rigidbody.object_add(type='PASSIVE'); o.rigid_body.collision_shape='MESH'; o.rigid_body.friction=.45; o.rigid_body.collision_margin=.01; o.rigid_body.use_margin=True
    R=random.Random(7); L=[]
    for i in range(n):
        p=piece(None,1.25,.22); p.location=(R.uniform(-1.5,1.5),R.uniform(-1.5,1.5),6+i*.38); p.rotation_euler=(R.uniform(-1,1),R.uniform(-1,1),R.uniform(0,6)); bpy.context.view_layer.objects.active=p; bpy.ops.rigidbody.object_add(type='ACTIVE'); b=p.rigid_body; b.collision_shape='CYLINDER'; b.mass=1; b.friction=.4; b.restitution=.15; b.collision_margin=.004; b.use_margin=True; b.linear_damping=.05; b.angular_damping=.12; L.append(p)
    t=time.time()
    for f in range(1,471): S.frame_set(f)
    d=bpy.context.evaluated_depsgraph_get(); J=[]
    for p in L:
        m=p.evaluated_get(d).matrix_world; q=m.to_quaternion(); l=m.translation/K
        if l.z<1.5 and l.xy.length<.46: J.append([round(v,4) for v in (*l,*q)])
    json.dump(J,open(os.path.join(ICI,'pieces_bocal.json'),'w')); print(len(J),'pièces, haut du tas',round(max(j[2] for j in J),2),f'{time.time()-t:.0f} s')
