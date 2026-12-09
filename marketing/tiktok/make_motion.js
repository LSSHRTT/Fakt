// Vidéo animée « Comparé à quoi ? » (1080×1920, 30 i/s), rendue image par image.
// Usage : node marketing/tiktok/make_motion.js   (depuis la racine du dépôt)
// Chaque image est calculée à un instant t précis (render(t)) : animation fluide et reproductible.
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');

const ROOT = path.resolve(__dirname, '../..');
const OUT = path.join(__dirname, 'visuels');
const f = (p) => 'file://' + path.join(ROOT, p);
const FPS = 30, DUR = 13.5, W = 1080, H = 1920;
const TMP = fs.mkdtempSync(path.join(process.env.TMPDIR || '/tmp', 'motion-'));

const html = `<!doctype html><html><head><meta charset="utf-8"><style>
@font-face { font-family: Sora; src: url('${f('landing/fonts/Sora.ttf')}'); font-weight: 100 900; }
* { margin:0; box-sizing:border-box; }
body { width:${W}px; height:${H}px; overflow:hidden; font-family:Sora; color:#F2FFF8; background:#000302; position:relative; }
#bg { position:absolute; inset:-200px; }
.blob { position:absolute; border-radius:50%; filter:blur(120px); }
#grain { position:absolute; inset:0; background-image:linear-gradient(rgba(255,255,255,.03) 1px,transparent 1px),linear-gradient(90deg,rgba(255,255,255,.03) 1px,transparent 1px); background-size:6px 6px; }
.a { position:absolute; opacity:0; will-change:transform,opacity; }
.kicker { font-size:34px; font-weight:700; color:#19FF8C; letter-spacing:6px; text-transform:uppercase; }
.big { font-size:178px; font-weight:800; letter-spacing:-8px; line-height:.92; }
.big em { font-style:normal; color:#19FF8C; text-shadow:0 0 80px rgba(25,255,140,.55); }
.h2 { font-size:84px; font-weight:800; letter-spacing:-3px; line-height:1; }
.h2 em { font-style:normal; color:#19FF8C; }
.card { width:830px; display:flex; align-items:center; gap:34px; padding:44px 40px; border-radius:40px;
  background:linear-gradient(135deg,rgba(255,255,255,.10),rgba(255,255,255,.03)); border:1.5px solid rgba(255,255,255,.14);
  box-shadow:0 30px 80px rgba(0,0,0,.5), inset 0 1px 0 rgba(255,255,255,.12); backdrop-filter:blur(20px); }
.ico { flex:none; width:118px; height:118px; border-radius:32px; display:flex; align-items:center; justify-content:center; font-size:60px;
  background:radial-gradient(circle at 30% 25%,#5dffb4,#0fbf68); box-shadow:0 0 50px rgba(25,255,140,.35); }
.card b { display:block; font-size:54px; font-weight:800; letter-spacing:-1.5px; }
.card span { display:block; font-size:30px; color:#a9c4b8; font-weight:500; margin-top:6px; }
.check { margin-left:auto; flex:none; width:62px; height:62px; border-radius:50%; background:#19FF8C; color:#000302;
  display:flex; align-items:center; justify-content:center; font-size:38px; font-weight:900; }
.chip { display:flex; align-items:center; gap:20px; padding:22px 36px; border-radius:60px; background:#19FF8C; color:#000302;
  font-size:38px; font-weight:800; box-shadow:0 0 70px rgba(25,255,140,.5); }
.chip i { font-style:normal; display:inline-block; font-size:42px; }
.phone { width:660px; height:${660 * 2868 / 1320 * 0.62}px; border-radius:64px; overflow:hidden; border:10px solid #0b1410;
  box-shadow:0 60px 140px rgba(0,0,0,.7), 0 0 120px rgba(25,255,140,.18); }
.phone img { display:block; width:100%; margin-top:-${660 * 2868 / 1320 * 0.36}px; }
.brand { display:flex; align-items:center; gap:22px; font-size:64px; font-weight:800; letter-spacing:-2px; }
.brand img { width:104px; height:104px; border-radius:26px; box-shadow:0 0 60px rgba(25,255,140,.4); }
.sub { font-size:40px; color:#a9c4b8; font-weight:600; }
.lock { display:flex; align-items:center; gap:22px; font-size:40px; font-weight:700; padding:24px 38px; border-radius:30px;
  background:rgba(255,255,255,.07); border:1.5px solid rgba(255,255,255,.14); }
#flash { position:absolute; inset:0; background:#19FF8C; opacity:0; mix-blend-mode:screen; }
</style></head><body>
<div id="bg">
  <div class="blob" id="b1" style="width:900px;height:900px;background:#0f7a47"></div>
  <div class="blob" id="b2" style="width:700px;height:700px;background:#0a4d2e"></div>
  <div class="blob" id="b3" style="width:600px;height:600px;background:#19FF8C;opacity:.18"></div>
</div>
<div id="grain"></div>

<!-- Scène 1 : la question -->
<div class="a kicker" id="k1" style="left:90px;top:520px">On nous demande souvent</div>
<div class="a big" id="w1" style="left:84px;top:600px">Comparé</div>
<div class="a big" id="w2" style="left:84px;top:770px"><em>à quoi ?</em></div>
<img class="a" id="fq" src="${f('app/assets/mascot/fakto_searching.png')}" style="left:420px;top:980px;width:540px">

<!-- Scène 2 : les sources -->
<div class="a h2" id="t2" style="left:90px;top:330px">Aux chiffres<br><em>officiels.</em></div>
<div class="a card" id="c1" style="left:90px;top:600px"><div class="ico"><svg width="64" height="64" viewBox="0 0 24 24" fill="#000302"><path d="M13 2 4 14h7l-1 8 9-12h-7z"/></svg></div><div><b>CRE</b><span>Électricité et gaz</span></div><div class="check">✓</div></div>
<div class="a card" id="c2" style="left:90px;top:840px"><div class="ico"><svg width="64" height="64" viewBox="0 0 24 24" fill="#000302"><rect x="6" y="2" width="12" height="20" rx="3" fill="none" stroke="#000302" stroke-width="2.4"/><circle cx="12" cy="18" r="1.3"/></svg></div><div><b>INSEE</b><span>Mobile, box, assurances, mutuelle</span></div><div class="check">✓</div></div>
<div class="a card" id="c3" style="left:90px;top:1080px"><div class="ico"><svg width="64" height="64" viewBox="0 0 24 24" fill="#000302"><path d="M12 2.5S5 10.5 5 15a7 7 0 0 0 14 0c0-4.5-7-12.5-7-12.5z"/></svg></div><div><b>SISPEA</b><span>Eau, par département</span></div><div class="check">✓</div></div>
<div class="a chip" id="up" style="left:90px;top:1340px"><i id="spin">↻</i>Mis à jour chaque semaine</div>

<!-- Scène 3 : l'app -->
<div class="a h2" id="t3" style="left:90px;top:320px">Ta facture,<br>face au <em>marché.</em></div>
<div class="a sub" id="s3" style="left:90px;top:520px">Résultat en 20 secondes.</div>
<div class="a phone" id="ph" style="left:210px;top:640px"><img src="${f('store/screenshots/MyFakt_AppStore_3.png')}"></div>

<!-- Scène 4 : fin -->
<div id="flash"></div>
<img class="a" id="fh" src="${f('app/assets/mascot/fakto_celebrate.png')}" style="left:240px;top:300px;width:600px">
<div class="a brand" id="br" style="left:0;width:1080px;justify-content:center;top:960px"><img src="${f('landing/logo-mark.png')}">MyFakt</div>
<div class="a lock" id="lk" style="left:150px;top:1120px"><svg width="40" height="40" viewBox="0 0 24 24" fill="#19FF8C"><rect x="4" y="10" width="16" height="12" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3" fill="none" stroke="#19FF8C" stroke-width="2.4"/></svg> Tes factures ne sont jamais vendues</div>
<div class="a sub" id="cta" style="left:0;width:1080px;text-align:center;top:1270px;color:#19FF8C;font-weight:800">Lien en bio →</div>

<script>
const cl = (x) => Math.max(0, Math.min(1, x));
const outCubic = (x) => 1 - Math.pow(1 - x, 3);
const outBack = (x) => { const c = 1.9; return 1 + (c + 1) * Math.pow(x - 1, 3) + c * Math.pow(x - 1, 2); };
const inCubic = (x) => x * x * x;
// el, entrée [début, durée, effet], sortie [début, durée]
const S = (id, a, d, fx, o, od = .35) => ({ el: document.getElementById(id), a, d, fx, o, od });
const items = [
  S('k1', .15, .5, 'up', 2.55), S('w1', .3, .55, 'slam', 2.6), S('w2', .65, .6, 'pop', 2.65), S('fq', 1.0, .7, 'rise', 2.5),
  S('t2', 2.9, .6, 'up', 7.9), S('c1', 3.4, .6, 'left', 7.95), S('c2', 4.1, .6, 'left', 8.0), S('c3', 4.8, .6, 'left', 8.05),
  S('up', 5.7, .6, 'pop', 8.1),
  S('t3', 8.4, .6, 'up', 11.0), S('s3', 8.7, .5, 'up', 11.0), S('ph', 8.6, .9, 'phone', 11.05),
  S('fh', 11.35, .7, 'pop', 99), S('br', 11.6, .5, 'up', 99), S('lk', 11.9, .5, 'up', 99), S('cta', 12.2, .5, 'up', 99),
];
const checks = [['c1', 3.9], ['c2', 4.6], ['c3', 5.3]];
window.render = (t) => {
  // fond qui respire
  const b = (id, x, y) => document.getElementById(id).style.transform = 'translate(' + x + 'px,' + y + 'px)';
  b('b1', 200 + Math.sin(t * .5) * 160, 100 + Math.cos(t * .4) * 120);
  b('b2', 500 + Math.cos(t * .35) * 200, 1200 + Math.sin(t * .45) * 160);
  b('b3', 300 + Math.sin(t * .7 + 1) * 260, 700 + Math.cos(t * .6) * 300);
  for (const it of items) {
    const p = cl((t - it.a) / it.d), q = cl((t - it.o) / it.od);
    let o = outCubic(p) * (1 - inCubic(q)), tr = '';
    const e = 1 - outCubic(p), ex = inCubic(q);
    switch (it.fx) {
      case 'up': tr = 'translateY(' + (e * 70 - ex * 60) + 'px)'; break;
      case 'left': tr = 'translateX(' + (e * -260 + ex * 120) + 'px)'; break;
      case 'slam': tr = 'scale(' + (1 + e * 0.6 - ex * .1) + ')'; it.el.style.filter = 'blur(' + (e * 18) + 'px)'; break;
      case 'pop': tr = 'scale(' + (p < 1 ? .4 + .6 * outBack(p) : 1) * (1 - ex * .2) + ')'; break;
      case 'rise': tr = 'translateY(' + (e * 400 + Math.sin(t * 2.2) * 14 + ex * 200) + 'px) rotate(' + Math.sin(t * 1.6) * 4 + 'deg)'; break;
      case 'phone': tr = 'translateY(' + (e * 900 + ex * 300) + 'px) rotate(' + (e * 8 - 2 + Math.sin(t * 1.3) * 1.2) + 'deg)'; break;
    }
    if (it.el.id === 'fh') tr += ' translateY(' + Math.sin(t * 2.4) * 16 + 'px)';
    it.el.style.transformOrigin = it.el.style.width==='1080px' ? 'center' : 'left center';
    if (it.fx === 'pop' || it.el.tagName === 'IMG') it.el.style.transformOrigin = 'center';
    it.el.style.opacity = o; it.el.style.transform = tr;
  }
  for (const [id, at] of checks) {
    const c = document.querySelector('#' + id + ' .check'), p = cl((t - at) / .35);
    c.style.transform = 'scale(' + (p < 1 ? outBack(p) : 1) + ')'; c.style.opacity = p > 0 ? 1 : 0;
  }
  document.getElementById('spin').style.transform = 'rotate(' + (t * 260) + 'deg)';
  document.getElementById('flash').style.opacity = Math.max(0, .35 - Math.abs(t - 11.3) * 1.4);
};
</script></body></html>`;

(async () => {
  const file = path.join(TMP, 'motion.html');
  fs.writeFileSync(file, html);
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: W, height: H } });
  await page.goto('file://' + file);
  await page.waitForTimeout(800);
  const n = Math.round(FPS * DUR);
  for (let i = 0; i < n; i++) {
    await page.evaluate((t) => window.render(t), i / FPS);
    await page.screenshot({ path: path.join(TMP, `f${String(i).padStart(4, '0')}.jpg`), type: 'jpeg', quality: 92 });
  }
  await browser.close();
  const out = path.join(OUT, 'VIDEO_sources_motion.mp4');
  execFileSync('ffmpeg', ['-loglevel', 'error', '-y', '-framerate', String(FPS), '-i', path.join(TMP, 'f%04d.jpg'),
    '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '18', '-preset', 'slow', path.join(TMP, 'silent.mp4')]);
  // Musique originale + bruitages calés sur l'animation (voir make_music.py)
  const wav = path.join(TMP, 'music.wav');
  execFileSync('python3', [path.join(__dirname, 'make_music.py'), wav, String(DUR), '--whoosh', '2.9,8.5',
    '--pop', '0.3,0.65,3.4,3.9,4.1,4.6,4.8,5.3,5.7,11.6,11.9,12.2', '--impact', '11.3']);
  execFileSync('ffmpeg', ['-loglevel', 'error', '-y', '-i', path.join(TMP, 'silent.mp4'), '-i', wav, '-map', '0:v', '-map', '1:a',
    '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-af', 'loudnorm=I=-13:TP=-1', '-shortest', '-movflags', '+faststart', out]);
  console.log(out, n, 'images');
})();
