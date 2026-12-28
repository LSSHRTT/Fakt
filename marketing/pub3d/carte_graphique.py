"""Carte graphique : avec GPU=1 (sur Google Colab), Cycles calcule dessus ; sinon, processeur comme avant."""
import os,bpy
def carte(S=None):
    """règle Cycles et renvoie 'OPTIX', 'CUDA' ou 'CPU' ; GPU=1 sans carte utilisable : on s'arrête, plutôt que de calculer des heures au ralenti"""
    S=S or bpy.context.scene
    if os.environ.get('GPU')!='1': S.cycles.device='CPU'; return 'CPU'
    p=bpy.context.preferences.addons['cycles'].preferences
    for t in ('OPTIX','CUDA'):
        try: p.compute_device_type=t; p.refresh_devices()
        except Exception as e: print(t,'indisponible :',e,flush=True); continue
        if any(d.type==t for d in p.devices):
            for d in p.devices: d.use=d.type==t
            S.cycles.device='GPU'; S.cycles.denoising_use_gpu=True; return t
    raise SystemExit('GPU=1 demandé, mais aucune carte graphique utilisable')
