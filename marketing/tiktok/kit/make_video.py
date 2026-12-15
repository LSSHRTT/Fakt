"""Fabrique une vidéo TikTok HyperFrames (1080x1920, 128 BPM) à partir d'un fichier spec JSON.
Usage : python3 kit/make_video.py kit/specs/<nom>.json   (depuis marketing/tiktok)
Spec : {"name","out","scenes":[{"img","dur","cam","mode","lines","fakto","stamp","exit"}...]}  (la scène CTA est ajoutée à la fin)."""
import json, sys, os, shutil, html
B = 0.46875
spec = json.load(open(sys.argv[1]))
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
proj = os.path.join(root, 'hf_' + spec['name'])
shutil.rmtree(proj, ignore_errors=True)
os.makedirs(proj + '/compositions'); os.makedirs(proj + '/assets/img')
src = os.path.join(root, 'hf_sortie2')
for f in ['hyperframes.json', 'package.json']:
    if os.path.exists(os.path.join(src, f)): shutil.copy(os.path.join(src, f), proj)
shutil.copytree(src + '/assets/fonts', proj + '/assets/fonts')
for f in ['fakto_happy.png', 'fakto_searching.png', 'fakto_celebrate.png', 'logo-mark.png', 's7_phone.jpg']:
    shutil.copy(src + '/assets/img/' + f, proj + '/assets/img/')
shutil.copy(src + '/compositions/cta.html', proj + '/compositions/cta.html')
json.dump({"id": "hf_" + spec['name'], "name": "hf_" + spec['name'], "createdAt": "2026-12-15T15:00:00.000Z"}, open(proj + '/meta.json', 'w'))

CAMS = {  # (from, to) pour #cam
    'dive':   ('{ scale: 1.6, rotation: -12, y: -220 }', '{ scale: 1.05, rotation: 0, y: 0 }'),
    'spiral': ('{ scale: 1.7, rotation: -40 }', '{ scale: 1.0, rotation: 0 }'),
    'push':   ('{ scale: 1.0 }', '{ scale: 1.35 }'),
    'orbit':  ('{ scale: 1.25, rotation: -18 }', '{ scale: 1.12, rotation: 18 }'),
    'rise':   ('{ scale: 1.3, y: 300 }', '{ scale: 1.08, y: 0 }'),
}
def size_for(t, mx):
    n = max(len(t), 1)
    return int(min(mx, 720 / (n * 0.56)))

def scene_html(i, sc, prev_exit, t0):
    sid = f's{i}'; d = sc['dur']
    img = sc['img']; base = os.path.basename(img).rsplit('.', 1)[0] + '.jpg'
    from PIL import Image
    Image.open(img).convert('RGB').save(proj + '/assets/img/' + base, quality=90)
    lines = sc.get('lines', []); mode = sc.get('mode', 'stack')
    css, els, js = [], [], []
    cf, ct = CAMS[sc.get('cam', 'dive')]
    ti = 3
    # lignes
    y = 340
    for k, ln in enumerate(lines):
        green = ln.startswith('!'); txt = ln.lstrip('!')
        mx = sc.get('maxsize', 170)
        fs = size_for(txt, mx if mode == 'stack' else min(mx + 20, 190))
        top = y if mode == 'stack' else sc.get('replace_top', 420)
        col = '#19FF8C; text-shadow: 0 0 80px rgba(25,255,140,.6)' if green else '#F2FFF8'
        css.append(f'#{sid}w{k} {{ top: {top}px; font-size: {fs}px; color: {col}; }}')
        els.append(f'<div id="{sid}w{k}" class="w clip" data-start="0" data-duration="{d}" data-track-index="{ti}" data-layout-allow-overlap>{html.escape(txt)}</div>')
        ti += 1
        if mode == 'stack': y += int(fs * 1.08)
        at = sc.get('t_words', 0.12) + k * sc.get('step', B)
        if mode == 'stack':
            js.append(f'tl.fromTo("#{sid}w{k}", {{ scale: 2.6, opacity: 0, filter: "blur(14px)" }}, {{ scale: 1, opacity: 1, filter: "blur(0px)", duration: 0.26, ease: "expo.out" }}, {at:.3f});')
        else:
            js.append(f'tl.fromTo("#{sid}w{k}", {{ x: 1000, scale: 1.5, rotation: 10, opacity: 1 }}, {{ x: 0, scale: 1, rotation: 0, opacity: 1, duration: 0.24, ease: "expo.out" }}, {at:.3f});')
            if k < len(lines) - 1:
                nxt = sc.get('t_words', 0.12) + (k + 1) * sc.get('step', B)
                js.append(f'tl.to("#{sid}w{k}", {{ x: -1100, rotation: -14, duration: 0.2, ease: "power3.in" }}, {nxt - 0.04:.3f});')
    # tampon (FAUX / VRAI / check)
    st = sc.get('stamp')
    if st:
        col = '#F87171' if st.get('color') == 'red' else '#19FF8C'
        css.append(f'#{sid}st {{ position: absolute; left: 240px; width: 600px; top: {st.get("top", 820)}px; display: flex; justify-content: center; }}'
                   f'#{sid}st div {{ border: 14px solid {col}; color: {col}; border-radius: 30px; padding: 10px 40px; font-size: {st.get("size", 170)}px; font-weight: 800; letter-spacing: -4px; box-shadow: 0 0 80px {col}66; background: rgba(0,3,2,.75); }}')
        els.append(f'<div id="{sid}st" class="clip" data-start="0" data-duration="{d}" data-track-index="{ti}"><div id="{sid}sti">{html.escape(st["text"])}</div></div>'); ti += 1
        js.append(f'tl.fromTo("#{sid}sti", {{ scale: 3.2, rotation: -24, opacity: 0 }}, {{ scale: 1, rotation: -8, opacity: 1, duration: 0.3, ease: "back.out(2.4)" }}, {st["t"]:.3f});')
        js.append(f'tl.fromTo("#{sid}shk", {{ x: 0 }}, {{ x: 26, duration: 0.05, ease: "none", yoyo: true, repeat: 5 }}, {st["t"] + 0.06:.3f});')
    # Fakto
    fk = sc.get('fakto')
    if fk:
        css.append(f'#{sid}fk {{ position: absolute; left: {fk.get("left", 420)}px; top: {fk.get("top", 1060)}px; width: {fk.get("w", 240)}px; }}')
        els.append(f'<img id="{sid}fk" class="clip" data-start="0" data-duration="{d}" data-track-index="{ti}" src="assets/img/fakto_{fk["v"]}.png" alt="Fakto" />'); ti += 1
        ft = fk.get('t', 0.9)
        js.append(f'tl.fromTo("#{sid}fk", {{ scale: 0, y: 220, rotation: -20, opacity: 1 }}, {{ scale: 1, y: 0, rotation: 0, opacity: 1, duration: 0.42, ease: "back.out(2.2)" }}, {ft:.3f});')
        js.append(f'tl.to("#{sid}fk", {{ y: -36, duration: {B/2:.4f}, ease: "sine.inOut", yoyo: true, repeat: 3 }}, {ft + 0.45:.3f});')
    # entrée
    pre = []
    if prev_exit == 'zoom':
        pre.append(f'tl.fromTo("#{sid}fl", {{ opacity: 1 }}, {{ opacity: 0, duration: 0.3, ease: "power2.out" }}, 0);')
    elif prev_exit == 'wipe':
        pre.append(f'tl.fromTo("#{sid}shk", {{ clipPath: "inset(0px 0px 1920px 0px)" }}, {{ clipPath: "inset(0px 0px 0px 0px)", duration: 0.36, ease: "power2.inOut" }}, 0);')
    # sortie
    ex = sc.get('exit', 'zoom'); post = []
    allw = ', '.join(f'"#{sid}w{k}"' for k in range(len(lines))) + (f', "#{sid}fk"' if fk else '') + (f', "#{sid}st"' if st else '')
    if ex == 'zoom':
        post.append(f'tl.to("#{sid}cam", {{ scale: 4.2, duration: 0.42, ease: "expo.in" }}, {d - 0.45:.3f});')
        post.append(f'tl.to([{allw}], {{ scale: 2.6, opacity: 0, filter: "blur(12px)", duration: 0.28, ease: "power2.in" }}, {d - 0.45:.3f});')
        post.append(f'tl.fromTo("#{sid}fl", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.18, ease: "power2.in", immediateRender: false }}, {d - 0.19:.3f});')
    elif ex == 'iris':
        css.append(f'#{sid}ir {{ position: absolute; left: 490px; top: 910px; width: 100px; height: 100px; border-radius: 50%; background: #000302; }}')
        els.append(f'<div id="{sid}ir" class="clip" data-start="0" data-duration="{d}" data-track-index="{ti}" data-layout-allow-overflow></div>'); ti += 1
        post.append(f'tl.to([{allw}], {{ y: -80, opacity: 0, duration: 0.25, ease: "power2.in" }}, {d - 0.5:.3f});')
        post.append(f'tl.fromTo("#{sid}ir", {{ scale: 0 }}, {{ scale: 26, duration: 0.42, ease: "expo.in" }}, {d - 0.43:.3f});')
    elif ex == 'tear':
        post.append(f'tl.to([{allw}], {{ scale: 1.6, opacity: 0, filter: "blur(12px)", duration: 0.25, ease: "power2.in" }}, {d - 0.6:.3f});')
        post.append(f'tl.to("#{sid}L", {{ x: -760, rotation: -14, duration: 0.42, ease: "expo.in" }}, {d - 0.43:.3f});')
        post.append(f'tl.to("#{sid}R", {{ x: 760, rotation: 14, duration: 0.42, ease: "expo.in" }}, {d - 0.43:.3f});')
    elif ex == 'wipe':
        css.append(f'#{sid}gl {{ position: absolute; left: 0; top: 0; width: 1080px; height: 16px; background: #19FF8C; box-shadow: 0 0 50px 12px rgba(25,255,140,.8); }}')
        els.append(f'<div id="{sid}gl" class="clip" data-start="0" data-duration="{d}" data-track-index="{ti}" data-layout-ignore></div>'); ti += 1
        post.append(f'tl.fromTo("#{sid}gl", {{ y: -40, opacity: 1 }}, {{ y: 1940, opacity: 1, duration: 0.36, ease: "power2.inOut" }}, {d - 0.36:.3f});')
        post.append(f'tl.to([{allw}], {{ opacity: 0, duration: 0.2 }}, {d - 0.3:.3f});')
    if ex == 'tear':
        art = (f'<div id="{sid}L" class="half" style="clip-path: polygon(0 0, 56% 0, 46% 100%, 0 100%)"><img src="assets/img/{base}" alt="" /></div>'
               f'<div id="{sid}R" class="half" style="clip-path: polygon(56% 0, 100% 0, 100% 100%, 46% 100%)"><img src="assets/img/{base}" alt="" /></div>')
    else:
        art = f'<div class="half"><img src="assets/img/{base}" alt="" /></div>'
    out = f'''<template>
  <style>
    @font-face {{ font-family: Sora; src: url("assets/fonts/Sora.ttf"); font-weight: 100 900; }}
    #root {{ position: absolute; inset: 0; font-family: Sora; color: #F2FFF8; overflow: hidden; background: #000302; }}
    #{sid}shk {{ position: absolute; inset: 0; overflow: hidden; }}
    #{sid}cam {{ position: absolute; inset: 0; }}
    .half {{ position: absolute; inset: 0; overflow: hidden; }}
    .half img {{ position: absolute; inset: 0; width: 1080px; height: 1920px; object-fit: cover; }}
    #{sid}sh {{ position: absolute; inset: 0; background: linear-gradient(180deg, rgba(0,3,2,.9) 0%, rgba(0,3,2,.45) 34%, rgba(0,3,2,.1) 55%, rgba(0,3,2,.75) 100%); }}
    .w {{ position: absolute; left: 180px; width: 720px; text-align: center; font-weight: 800; letter-spacing: -4px; line-height: 1; white-space: nowrap; }}
    #{sid}fl {{ position: absolute; inset: 0; background: #F2FFF8; }}
    {chr(10).join(css)}
  </style>
  <div id="root" data-composition-id="{sid}" data-width="1080" data-height="1920">
    <div id="{sid}shk" class="clip" data-start="0" data-duration="{d}" data-track-index="1" data-layout-ignore>
      <div id="{sid}cam">{art}</div><div id="{sid}sh"></div>
    </div>
    {chr(10).join('    ' + e for e in els)}
    <div id="{sid}fl" class="clip" data-start="0" data-duration="{d}" data-track-index="{ti}" data-layout-ignore style="opacity:0"></div>
  </div>
  <script>
    const tl = gsap.timeline({{ paused: true }});
    tl.fromTo("#{sid}cam", {cf}, {ct.replace("}", ", duration: " + str(round(d * 0.75, 3)) + ', ease: "power2.out" }')}, 0);
    {chr(10).join('    ' + l for l in pre + js + post)}
    window.__timelines["{sid}"] = tl;
  </script>
</template>
'''
    open(f'{proj}/compositions/{sid}.html', 'w').write(out)

hosts, t, prev = [], 0.0, None
events = []  # pour le son
for i, sc in enumerate(spec['scenes']):
    scene_html(i, sc, prev, t)
    hosts.append((f's{i}', t, sc['dur']))
    ln = sc.get('lines', [])
    for k in range(len(ln)):
        events.append(('slam' if k == 0 else 'stamp', t + sc.get('t_words', 0.12) + k * sc.get('step', B)))
    if sc.get('stamp'): events.append(('stamp_big', t + sc['stamp']['t']))
    if sc.get('fakto'): events.append(('pop', t + sc['fakto'].get('t', 0.9)))
    events.append(('exit_' + sc.get('exit', 'zoom'), t + sc['dur']))
    prev = sc.get('exit', 'zoom'); t = round(t + sc['dur'], 3)
hosts.append(('cta', t, 2.5)); total = round(t + 2.5, 3)
events.append(('cta', t))
hh = ''.join(f'''      <div id="{n}" data-composition-id="{n}" data-composition-src="compositions/{n}.html" data-start="{s}" data-duration="{d}" data-track-index="1" data-track-kind="graphics" data-width="1080" data-height="1920" style="z-index:2"></div>\n''' for n, s, d in hosts)
idx = f'''<!doctype html>
<html lang="fr">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=1080, height=1920" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
    <style>
      * {{ margin: 0; padding: 0; box-sizing: border-box; }}
      html, body {{ width: 1080px; height: 1920px; overflow: hidden; background: #000302; }}
      #root {{ width: 100%; height: 100%; position: relative; }}
      #grain {{ position: absolute; inset: 0; z-index: 9; pointer-events: none;
        background-image: linear-gradient(rgba(255,255,255,.022) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,.022) 1px, transparent 1px); background-size: 6px 6px; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{total}" data-width="1080" data-height="1920" data-motion-blur="on">
{hh}      <audio id="mix" src="assets/mix.wav" data-start="0" data-duration="{total}" data-track-index="8"></audio>
      <div id="grain" data-layout-ignore></div>
    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      window.__timelines["main"] = tl;
    </script>
  </body>
</html>
'''
open(proj + '/index.html', 'w').write(idx)

# --- son ---
import numpy as np, soundfile as sf, soxr
SR = 48000
def load(p):
    x, sr = sf.read(p, always_2d=True)
    if sr != SR: x = soxr.resample(x, sr, SR)
    if x.shape[1] == 1: x = np.repeat(x, 2, 1)
    return x[:, :2]
outw = np.zeros((int(total * SR), 2))
m = load(root + '/sound/music/free_edm_song_seg.flac')[:len(outw)]
n = len(m); fade = int(1.2 * SR); env = np.ones(n); env[-fade:] = np.linspace(1, 0, fade)
outw[:n] += m * env[:, None] * 0.5
def add(name, tt, g=1.0, peak=0):
    x = load(f'{root}/sound/sfx/{name}.wav'); i = int(max(0, tt - peak) * SR); j = min(len(outw), i + len(x))
    if j > i: outw[i:j] += x[:j - i] * g
for kind, tt in events:
    if kind == 'slam': add('slam', tt, 0.55, 0.18)
    elif kind == 'stamp': add('impact', tt, 0.4, 0.13)
    elif kind == 'stamp_big': add('stamp', tt, 0.8, 0.2); add('impact', tt, 0.6, 0.13)
    elif kind == 'pop': add('pop', tt, 0.55)
    elif kind == 'exit_zoom': add('whoosh_deep', tt - 0.2, 0.55, 0.53); add('flash', tt, 0.5, 0.07)
    elif kind == 'exit_iris': add('whoosh_deep', tt - 0.15, 0.55, 0.53)
    elif kind == 'exit_tear': add('flip', tt - 0.35, 0.7); add('whoosh', tt - 0.2, 0.4, 0.05)
    elif kind == 'exit_wipe': add('whoosh', tt - 0.3, 0.5, 0.05)
    elif kind == 'cta': add('pop', tt + 0.12, 0.5); add('stamp', tt + 0.25, 0.55, 0.2); add('pop', tt + 0.5, 0.5); add('pop', tt + 1.2, 0.45)
pk = np.max(np.abs(outw)); outw = np.tanh(outw / max(pk, 1e-9) * 1.2) * 0.9
sf.write(proj + '/assets/mix.wav', outw, SR)
print(proj, total)
