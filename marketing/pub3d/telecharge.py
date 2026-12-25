"""python3 telecharge.py : récupère les décors et objets libres de droits (CC0) de polyhaven.com dans objets/ (non versionné)."""
import json,os,sys,urllib.request,concurrent.futures as cf
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'objets'); UA={'User-Agent':'Mozilla/5.0'}
MODELES=['brass_candleholders','brass_goblets','dining_chair_02','fir_sapling_medium','wine_bottles_01','croissant','tea_set_01','wooden_candlestick',
         'modern_wooden_cabinet','potted_plant_02','potted_plant_04','ceramic_vase_01','book_encyclopedia_set_01','standing_picture_frame_02','wicker_basket_01',
         'vintage_wooden_drawer_01','desk_lamp_arm_01','alarm_clock_01','mantel_clock_01','round_spectacles','stationery_supplies','fancy_picture_frame_01',
         'street_lamp_01','painted_wooden_bench','fire_hydrant','planter_box_01',
         'drawer_cabinet','rubber_duck_toy','medical_tape','painted_wooden_chair_01',
         'food_apple_01','wooden_bowl_01','wooden_crate_01','wooden_stool_01']
TEXTURES={'wood_table_001':'2k','rough_linen':'1k','dark_wood':'2k','cobblestone_floor_08':'2k','clay_roof_tiles_02':'1k','laminate_floor_02':'2k','rubber_tiles':'1k','herringbone_parquet':'2k'}
BLENDER=['painted_plaster_wall','plywood','terry_cloth','rubberized_track'] # matières de blender_rendu.py (1k)
HDRIS={'christmas_photo_studio_01':'4k','christmas_photo_studio_05':'4k','christmas_photo_studio_07':'4k','photo_studio_loft_hall':'4k','reading_room':'4k','venice_sunrise':'4k'}
def lit(u): return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
def prend(u,p):
    if os.path.exists(p): return 0
    os.makedirs(os.path.dirname(p),exist_ok=True); b=lit(u); open(p,'wb').write(b); return len(b)
def info(n): return json.loads(lit(f'https://api.polyhaven.com/files/{n}'))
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
    s=sum(ex.map(lambda a:prend(*a),T)); print(len(T),'fichiers',round(s/1e6),'Mo')
