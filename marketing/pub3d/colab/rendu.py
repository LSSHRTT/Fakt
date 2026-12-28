"""Calcule des images 3D sur Google Colab (carte graphique) et les rapporte ici, au fur et à mesure. Se relance : reprend où ça s'est arrêté.
python3 colab/rendu.py <dossier local> <nombre d'images> [--gpu T4] [--fois 1] -- da/aveux.py --film {S} films/aveux_forfait.jeu.json 1 24
{S} : dossier de sortie sur la machine. Le code doit être poussé sur GitHub avant (la machine prend la branche en cours). Connexion : skill calcul-colab."""
import json,os,subprocess,sys,tarfile,time
A=sys.argv[1:]; k=A.index('--'); O,CMD=A[:k],A[k+1:]; LOC,NB=os.path.abspath(O[0]),int(O[1]); opt=lambda n,d:type(d)(O[O.index('--'+n)+1]) if '--'+n in O else d
GPU,FOIS,NOM=opt('gpu','T4'),opt('fois',1),opt('nom','pub3d'); ICI=os.path.dirname(os.path.abspath(__file__)); os.makedirs(LOC,exist_ok=True)
ENV={**os.environ,'PYTHON_KEYRING_BACKEND':'keyrings.alt.file.PlaintextKeyring'}; T0=time.time()
def dit(*a): print(f'[{(time.time()-T0)/60:5.1f} min]',*a,flush=True)
def colab(*c,entree=None,direct=False,verif=True):
    r=subprocess.run(['colab',*c],input=entree,text=True,env=ENV,stdout=None if direct else subprocess.PIPE,stderr=None if direct else subprocess.STDOUT)
    if verif and r.returncode: raise SystemExit(f"colab {c[0]} a échoué ({r.returncode}) : {(r.stdout or '')[-900:]}")
    return r.stdout or ''
def la_bas(code,**k): return colab('exec','-s',NOM,'--timeout','600',entree=code,**k)
faites=lambda:{f[:-4] for f in os.listdir(LOC) if f.endswith('.png') and f.count('.')==1 and os.path.getsize(f'{LOC}/{f}')>0}
br,loc,dist=(subprocess.run(['git',*c],capture_output=True,text=True,cwd=ICI).stdout.strip() for c in(['branch','--show-current'],['rev-parse','HEAD'],['rev-parse','@{u}']))
if loc!=dist: raise SystemExit('Des changements ne sont pas poussés sur GitHub : la machine Colab calculerait une ancienne version.')
if NOM not in colab('sessions'): dit('demande une machine',GPU); colab('new','-s',NOM,'--gpu',GPU)
try:
    dit('prépare la machine'); colab('exec','-s',NOM,'--timeout','900','--env',f'BRANCHE={br}','-f',f'{ICI}/machine.py',direct=True)
    S='/content/sortie'; deja=sorted(faites()); cmd=[c.replace('{S}',S) for c in CMD]; dit(len(deja),'images déjà là, sur',NB)
    la_bas(f'''import os,subprocess
S={S!r}; os.makedirs(S,exist_ok=True); os.makedirs('/content/envoi',exist_ok=True)
for n in {deja!r}: open(f'{{S}}/{{n}}.png','a').close() # déjà rapportées : la machine les saute
P=[]
for i in range({FOIS}):
    e=dict(os.environ,GPU='1',DEB=str(i),PAS='{FOIS}',DA_TMP=f'/content/tmp{{i}}')
    P.append(subprocess.Popen(['/content/v/bin/python',*{cmd!r}],cwd='/content/Fakt/marketing/pub3d',env=e,stdout=open(f'/content/calcul{{i}}.log','w'),stderr=subprocess.STDOUT,start_new_session=True).pid)
open('/content/calculs.txt','w').write(' '.join(map(str,P)))
''')
    lot=vide=0
    while len(faites())<NB:
        time.sleep(15); eu=sorted(faites())
        r=la_bas(f'''import os,json,tarfile,subprocess
S={S!r}; eu=set({eu!r}); L=[f for f in sorted(os.listdir(S)) if f.endswith('.png') and f.count('.')==1 and f[:-4] not in eu and os.path.getsize(f'{{S}}/{{f}}')>0][:8]
if L:
    with tarfile.open('/content/envoi/lot{lot}.tar','w') as t: [t.add(f'{{S}}/{{f}}',f) for f in L]
v=any(os.path.exists(f'/proc/{{p}}/stat') and open(f'/proc/{{p}}/stat').read().rsplit(')',1)[1].split()[0] not in 'ZX' for p in open('/content/calculs.txt').read().split()); j=open('/content/calcul0.log').read()[-600:]
print('ETAT'+json.dumps(dict(prets=len(L),vivant=v,journal=j)))''')
        e=json.loads(next(l for l in r.splitlines() if l.startswith('ETAT'))[4:])
        if e['prets']:
            p=f'{LOC}/lot.tar'; colab('download','-s',NOM,f'/content/envoi/lot{lot}.tar',p)
            with tarfile.open(p) as t: t.extractall(LOC,filter='data')
            os.remove(p); la_bas(f"import os; os.remove('/content/envoi/lot{lot}.tar')"); lot+=1; vide=0; dit(len(faites()),'/',NB,'images')
        elif not e['vivant']:
            vide+=1
            if vide>1: raise SystemExit('Le calcul s’est arrêté là-bas :\n'+e['journal'])
    dit('fini :',len(faites()),'images')
finally:
    if '--garde' not in O: dit('rend la machine'); print(colab('stop','-s',NOM,verif=False).strip())
