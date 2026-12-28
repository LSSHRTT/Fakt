"""À exécuter SUR la machine Colab : installe Blender, le code public du dépôt et les objets libres de droits. Se relance sans danger.
colab exec -s <nom> --timeout 0 --env BRANCHE=<branche> -f colab/machine.py"""
import io,json,os,shutil,subprocess,tarfile,time,urllib.request
BASE=os.environ.get('BASE','/content'); BRANCHE=os.environ.get('BRANCHE','main'); R=f'{BASE}/Fakt'; P=f'{R}/marketing/pub3d'; V=f'{BASE}/v'; T0=time.time()
def dit(*a): print(f'[{time.time()-T0:4.0f} s]',*a,flush=True)
def va(*c,**k): subprocess.run(c,check=True,**k)
if shutil.which('nvidia-smi'): dit('carte graphique :',subprocess.run(['nvidia-smi','--query-gpu=name,driver_version,memory.total','--format=csv,noheader'],capture_output=True,text=True).stdout.strip())
if not os.path.isdir(R): va('git','clone','-q','--depth','1','--filter=blob:none','--sparse','-b',BRANCHE,'https://github.com/LSSHRTT/Fakt',R); va('git','-C',R,'sparse-checkout','set','marketing/pub3d','app/assets')
else: va('git','-C',R,'fetch','-q','--depth','1','origin',BRANCHE); va('git','-C',R,'checkout','-q','--detach','FETCH_HEAD')
dit('code :',subprocess.run(['git','-C',R,'log','-1','--format=%h %s'],capture_output=True,text=True).stdout.strip())
if not shutil.which('uv'): va('pip','install','-q','uv')
if not os.path.exists(f'{V}/bin/python'): va('uv','venv','-q','-p','3.13',V)
va('uv','pip','install','-q','-p',f'{V}/bin/python','bpy==5.3.1','pillow==13.0.0','scipy==1.18.1','scikit-image==0.26.0'); dit('Blender installé')
for n in (n for n in json.load(open(f'{P}/package.json'))['dependencies'] if n.startswith('@expo-google-fonts/')): # polices libres, prises directement sur npm
    d=f'{P}/node_modules/{n}'
    if os.path.isdir(d): continue
    u=json.load(urllib.request.urlopen(f'https://registry.npmjs.org/{n}/latest',timeout=60))['dist']['tarball']
    with tarfile.open(fileobj=io.BytesIO(urllib.request.urlopen(u,timeout=120).read())) as t: t.extractall(d+'.t',filter='data')
    os.replace(d+'.t/package',d); os.rmdir(d+'.t')
dit('polices prêtes'); va(f'{V}/bin/python',f'{P}/telecharge.py'); dit('objets prêts : la machine peut calculer')
