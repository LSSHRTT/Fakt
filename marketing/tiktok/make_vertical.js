// Génère les visuels verticaux 1080×1920 (TikTok photo, stories Instagram/TikTok)
// et deux vidéos diaporama MP4 sans musique (le son se choisit dans TikTok).
// Usage : node marketing/tiktok/make_vertical.js   (depuis la racine du dépôt)
// Zones sûres : rien d'important dans les 250 px du haut, les 470 px du bas
// (légende, barre de réponse) ni les 170 px de droite (boutons TikTok).
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
const os = require('os');
const { execFileSync } = require('child_process');
const { CSS, f, shot, fakto, phone } = require('../instagram/make_posts.js');

const OUT = path.join(__dirname, 'visuels');
fs.mkdirSync(OUT, { recursive: true });

const V = `
.pad { padding: 260px 170px 470px 84px; }
h1 { font-size: 112px; }
.brand { bottom: 480px; }
.swipe { position: absolute; left: 84px; bottom: 560px; font-size: 36px; font-weight: 800; color: #19FF8C; }
.sticker { position: absolute; left: 84px; right: 170px; height: 300px; border-radius: 36px; }
`;
const brandV = `<div class="brand" style="bottom:auto;top:150px"><img src="${f('landing/logo-mark.png')}">MyFakt</div>`;

const slides = [
  // ---- Carrousel photo TikTok « comment ça marche » ----
  ['T1_accroche', `
    ${brandV}<div class="pad"><div class="pill">👀 Le test en 20 secondes</div>
      <h1>Tu paies<br>tes factures<br><em>trop cher ?</em></h1>
      <p class="sub">Une app te le dit,<br>chiffres officiels à l'appui.</p></div>
    <img src="${fakto('searching')}" style="position:absolute;left:340px;top:960px;width:520px">
    <div class="swipe" style="bottom:400px">Fais défiler →</div>`],
  ['T2_scanne', `
    ${brandV}<div class="pad"><div class="pill">1 · Une photo suffit</div>
      <h1>Scanne<br>ta <em>facture.</em></h1>
      <p class="sub">Ou importe le PDF.</p></div>
    ${phone(2, { left: 230, top: 880, width: 600, from: 0.30 })}`],
  ['T3_compare', `
    ${brandV}<div class="pad"><div class="pill">2 · Ton prix face au marché</div>
      <h1>Comparée aux<br>prix <em>officiels.</em></h1>
      <p class="sub">CRE pour l'énergie,<br>INSEE pour le reste.</p></div>
    ${phone(3, { left: 230, top: 960, width: 600, from: 0.30 })}`],
  ['T4_economise', `
    ${brandV}<div class="pad"><div class="pill">3 · Le verdict</div>
      <h1>Tu vois ce que<br>tu peux <em>économiser.</em></h1>
      <p class="sub">Et des offres moins chères.</p></div>
    ${phone(4, { left: 230, top: 960, width: 600, from: 0.30 })}`],
  ['T5_cta', `
    ${brandV}<div class="pad"><div class="pill">Gratuit sur iPhone</div>
      <h1>MyFakt.<br><em>Lien en bio.</em></h1>
      <p class="sub">3 analyses offertes chaque mois,<br>sans carte bancaire.</p></div>
    <img src="${fakto('celebrate')}" style="position:absolute;left:220px;top:900px;width:560px">`],
  // ---- Stories ----
  ['S1_J-2_compte_a_rebours', `
    ${brandV}<div class="pad"><div class="pill">J-2</div>
      <h1>Fakto se<br>réveille dans<br><em>2 jours.</em></h1>
      <p class="sub">Ajoute le rappel 👇</p></div>
    <img src="${fakto('sleepy')}" style="position:absolute;left:300px;top:1000px;width:460px">`],
  ['S2_sondage', `
    ${brandV}<div class="pad"><div class="pill">Question du jour</div>
      <h1>Tu sais si tu<br>paies ton élec<br><em>trop cher ?</em></h1></div>
    <img src="${fakto('searching')}" style="position:absolute;right:170px;top:1250px;width:300px">`],
  ['S3_sources', `
    ${brandV}<div class="pad"><div class="pill">Comparé à quoi ?</div>
      <h1>Des chiffres<br><em>publics.</em></h1>
      <div style="display:flex;flex-direction:column;gap:22px;margin-top:56px">
        <div class="card"><div class="dot">⚡</div><div>Électricité et gaz<small>Tarifs de la CRE</small></div></div>
        <div class="card"><div class="dot">📱</div><div>Mobile, box, assurances<small>Indices de prix de l'INSEE</small></div></div>
        <div class="card"><div class="dot">💧</div><div>Eau<small>Observatoire SISPEA</small></div></div>
        <div class="card"><div class="dot">↻</div><div>Mis à jour chaque semaine</div></div>
      </div></div>`],
  ['S4_donnees', `
    ${brandV}<div class="pad"><div class="pill">🔒 Tes factures restent à toi</div>
      <h1>Et mes<br><em>données ?</em></h1>
      <div style="display:flex;flex-direction:column;gap:22px;margin-top:56px">
        <div class="card"><div class="dot">✓</div>Jamais vendues</div>
        <div class="card"><div class="dot">✓</div><div>Jamais utilisées pour entraîner une IA</div></div>
        <div class="card"><div class="dot">✓</div><div>Supprimables en un geste</div></div>
      </div></div>
    <img src="${fakto('ok')}" style="position:absolute;right:170px;top:1180px;width:280px">`],
  ['S5_humeurs_fakto', `
    ${brandV}<div class="pad"><div class="pill">Enchanté</div>
      <h1>Voici <em>Fakto.</em></h1>
      <p class="sub">Il lit tes factures à ta place.<br>Tu préfères quelle humeur ?</p></div>
    <div style="position:absolute;left:84px;right:170px;top:820px;display:grid;grid-template-columns:1fr 1fr;gap:20px;justify-items:center">
      ${['happy', 'celebrate', 'sleepy', 'sad'].map(m => `<img src="${fakto(m)}" style="width:300px">`).join('')}</div>`],
  ['S6_jour_J', `
    ${brandV}<div class="pad"><div class="pill">C'est sorti 🎉</div>
      <h1>MyFakt est<br>sur l'<em>App Store.</em></h1>
      <p class="sub">Scanne ta facture.<br>Vois si tu paies trop cher.<br>En 20 secondes.</p></div>
    <img src="${fakto('celebrate')}" style="position:absolute;left:240px;top:1000px;width:420px">`],
];

(async () => {
  const browser = await chromium.launch();
  for (const [name, html] of slides) {
    const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
    const tmp = path.join(os.tmpdir(), `myfakt_v_${name}.html`);
    fs.writeFileSync(tmp, `<html><head><meta charset="utf-8"><style>${CSS.replace('W', '1080px').replace('H', '1920px')}${V}</style></head><body>${html}</body></html>`);
    await page.goto('file://' + tmp);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT, name + '.png') });
    await page.close();
    fs.unlinkSync(tmp);
  }
  await browser.close();

  // Diaporamas MP4 : léger zoom sur chaque image + fondu enchaîné, sans son.
  const video = (name, imgs, sec = 3) => {
    const fade = 0.4, fps = 30, n = imgs.length;
    const args = ['-y'];
    imgs.forEach(i => args.push('-i', path.join(OUT, i + '.png')));
    let fc = imgs.map((_, k) =>
      `[${k}:v]scale=1188:2112,zoompan=z='min(1+0.0015*on,1.08)':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d=${sec * fps}:s=1080x1920:fps=${fps},setsar=1[v${k}]`).join(';');
    let last = 'v0';
    for (let k = 1; k < n; k++) {
      fc += `;[${last}][v${k}]xfade=transition=fade:duration=${fade}:offset=${(k * (sec - fade)).toFixed(2)}[x${k}]`;
      last = `x${k}`;
    }
    args.push('-filter_complex', fc, '-map', `[${last}]`, '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-r', String(fps), '-movflags', '+faststart', path.join(OUT, name + '.mp4'));
    execFileSync('ffmpeg', args, { stdio: 'ignore' });
  };
  video('VIDEO_comment_ca_marche', ['T1_accroche', 'T2_scanne', 'T3_compare', 'T4_economise', 'T5_cta']);
  video('VIDEO_sources_et_donnees', ['S2_sondage', 'S3_sources', 'S4_donnees', 'T5_cta']);
  console.log('OK', fs.readdirSync(OUT).join(', '));
})();
