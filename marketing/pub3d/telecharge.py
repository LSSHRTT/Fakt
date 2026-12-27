"""python3 telecharge.py : récupère les décors et objets libres de droits (CC0) de polyhaven.com et ambientcg.com dans objets/ (non versionné)."""
import io,json,os,sys,urllib.request,zipfile,concurrent.futures as cf
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'objets'); UA={'User-Agent':'Mozilla/5.0'}
MODELES=['brass_candleholders','brass_goblets','dining_chair_02','fir_sapling_medium','wine_bottles_01','croissant','tea_set_01','wooden_candlestick',
         'modern_wooden_cabinet','potted_plant_02','potted_plant_04','ceramic_vase_01','book_encyclopedia_set_01','standing_picture_frame_02','wicker_basket_01',
         'vintage_wooden_drawer_01','desk_lamp_arm_01','alarm_clock_01','mantel_clock_01','round_spectacles','stationery_supplies','fancy_picture_frame_01',
         'street_lamp_01','painted_wooden_bench','fire_hydrant','planter_box_01',
         'drawer_cabinet','rubber_duck_toy','medical_tape','painted_wooden_chair_01',
         'food_apple_01','wooden_bowl_01','wooden_crate_01','wooden_stool_01',
         # atelier « La vie secrète de tes factures » (da/)
         'brass_pan_01','brass_pot_02','wooden_spoon','wooden_cutting_board','lemon','yellow_onion','vintage_electric_kettle','pot_enamel_01','magnifying_glass_01',
         'long_life_food','hanging_industrial_lamp','jug_01','wall_clock','food_lime_01','security_camera_01','mousetrap','vintage_stapler','postcard_set_01','chess_set']
TEXTURES={'wood_table_001':'2k','rough_linen':'1k','dark_wood':'2k','cobblestone_floor_08':'2k','clay_roof_tiles_02':'1k','laminate_floor_02':'2k','rubber_tiles':'1k','herringbone_parquet':'2k'}
BLENDER=['painted_plaster_wall','plywood','terry_cloth','rubberized_track'] # matières de blender_rendu.py (1k)
ATELIER={'kitchen_wood':'2k','oak_veneer_01':'2k','macro_flour':'1k','interior_tiles':'2k','dirty_carpet':'2k','hessian_230':'1k','beige_wall_001':'1k'} # matières de da/
LUMIERES=['lebombo','kiara_interior','small_empty_room_2','warm_bar'] # ambiances de da/ (1k)
AMBIENTCG=['Paper001','Paper003','Paper005','Cardboard004','Tiles107','Tiles132A','Tiles036','Wood049'] # papiers, carton, carrelages (2k)
HDRIS={'christmas_photo_studio_01':'4k','christmas_photo_studio_05':'4k','christmas_photo_studio_07':'4k','photo_studio_loft_hall':'4k','reading_room':'4k','venice_sunrise':'4k'}
def lit(u): return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
def prend(u,p):
    if os.path.exists(p): return 0
    os.makedirs(os.path.dirname(p),exist_ok=True); b=lit(u); open(p,'wb').write(b); return len(b)
def info(n): return json.loads(lit(f'https://api.polyhaven.com/files/{n}'))
def zippe(n): # une matière d'ambientCG : une archive, quatre images utiles
    d=f'{D}/{n}'
    if os.path.exists(d): return 0
    b=lit(f'https://ambientcg.com/get?file={n}_2K-JPG.zip'); Z=zipfile.ZipFile(io.BytesIO(b)); os.makedirs(d)
    for x in Z.namelist():
        for k,o in (('_Color.jpg','diff'),('_NormalGL.jpg','nor'),('_Roughness.jpg','rough'),('_Displacement.jpg','disp')):
            if x.endswith(k): open(f'{d}/{o}.jpg','wb').write(Z.read(x))
    return len(b)
T=[]
with cf.ThreadPoolExecutor(8) as ex:
    I=dict(zip([*MODELES,*TEXTURES,*HDRIS],ex.map(info,[*MODELES,*TEXTURES,*HDRIS])))
    for m in MODELES:
        g=I[m]['gltf']['1k']['gltf']; T.append((g['url'],f'{D}/{m}/{m}.gltf')); T+=[(v['url'],f'{D}/{m}/{k}') for k,v in g['include'].items()]
    for t,r in TEXTURES.items():
        for c,n in (('Diffuse','couleur'),('nor_gl','normale'),('Rough','rugosite')): T.append((I[t][c][r]['jpg']['url'],f'{D}/{t}/{n}.jpg'))
    for h,r in HDRIS.items():
        T.append((I[h]['hdri'][r]['hdr']['url'],f'{D}/{h}/{r}.hdr')); T.append((I[h]['hdri']['1k']['hdr']['url'],f'{D}/{h}/1k.hdr'))
    for t,f in zip(BLENDER,ex.map(info,BLENDER)):
        for c,n in (('Diffuse','diff'),('nor_gl','nor'),('Rough','rough'),('Displacement','disp')): T.append((f[c]['1k']['jpg']['url'],f'{D}/{t}/{n}.jpg'))
    for t,f in zip(ATELIER,ex.map(info,ATELIER)):
        for c,n in (('Diffuse','diff'),('nor_gl','nor'),('Rough','rough'),('Displacement','disp')):
            if c in f: T.append((f[c][ATELIER[t]]['jpg']['url'],f'{D}/{t}/{n}.jpg'))
    for h,f in zip(LUMIERES,ex.map(info,LUMIERES)): T.append((f['hdri']['1k']['hdr']['url'],f'{D}/{h}/1k.hdr'))
    s=sum(ex.map(lambda a:prend(*a),T))+sum(ex.map(zippe,AMBIENTCG)); print(len(T),'fichiers',round(s/1e6),'Mo')
