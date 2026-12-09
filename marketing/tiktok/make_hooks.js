// Variantes d'accroche TikTok : 1 image d'accroche + T2..T5 → une vidéo par accroche.
// Usage : node marketing/tiktok/make_hooks.js   (après make_vertical.js)
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
const os = require('os');
const { execFileSync } = require('child_process');
const { CSS, f, fakto } = require('../instagram/make_posts.js');

const OUT = path.join(__dirname, 'visuels');
const V = `.pad { padding: 260px 170px 470px 84px; } h1 { font-size: 112px; }`;
const brandV = `<div class="brand" style="bottom:auto;top:150px"><img src="${f('landing/logo-mark.png')}">MyFakt</div>`;
const hook = (pill, title, sub, mood) => `${brandV}<div class="pad"><div class="pill">${pill}</div>
  <h1>${title}</h1><p class="sub">${sub}</p></div>
  <img src="${fakto(mood)}" style="position:absolute;left:300px;top:1000px;width:520px">`;

const hooks = [
  ['H1_mobile', hook('📱 Test express', 'Ton forfait<br>mobile est-il<br><em>trop cher ?</em>', 'Réponse en 20 secondes.', 'searching')],
  ['H2_assurance', hook('🚗 Chaque année ça monte', 'Ton assurance<br>a encore<br><em>augmenté ?</em>', 'Compare-la au marché.', 'sad')],
  ['H3_createur', hook('Histoire vraie', 'J\'ai créé une app<br>qui lit tes<br><em>factures.</em>', 'Et te dit si tu paies trop.', 'happy')],
  ['H4_tout', hook('⚡ 📱 🏠 🚗', 'Élec, gaz, box,<br>mobile : le<br><em>bon prix ?</em>', 'Une photo suffit.', 'ok')],
  ['H5_box', hook('📶 Box internet', 'Arrête de payer<br>ta box<br><em>trop cher.</em>', 'Vérifie en 20 secondes.', 'searching')],
  ['H6_elec', hook('⚡ Facture d\'élec', 'Comparée au<br>tarif <em>officiel</em><br>de la CRE.', 'En une photo.', 'celebrate')],
  ['H8_mutuelle', hook('🩺 Mutuelle', 'Ta mutuelle,<br>tu l\'as comparée<br><em>récemment ?</em>', 'Une photo et c\'est fait.', 'ok')],
  ['H9_gaz', hook('🔥 Facture de gaz', 'Ton gaz,<br>au prix du<br><em>marché ?</em>', 'Comparé au repère de la CRE.', 'searching')],
  ['H10_eau', hook('💧 Facture d\'eau', 'Ta facture<br>d\'eau, trop<br><em>chère ?</em>', 'Comparée à ton département.', 'ok')],
  ['H11_habitation', hook('🏠 Assurance habitation', 'Ton assurance<br>habitation,<br><em>trop chère ?</em>', 'Vérifie en 20 secondes.', 'sad')],
  ['H12_quiz', hook('Vrai ou faux ?', 'Comparer ses<br>factures prend<br><em>des heures.</em>', 'Faux : 20 secondes.', 'celebrate')],
  ['H13_findannee', hook('🎄 Avant janvier', 'Fais le point<br>sur tes factures<br><em>avant 2027.</em>', 'Une photo par facture.', 'happy')],
  ['H14_sortie', hook('C\'est sorti 🎉', 'MyFakt est<br>sur l\'<em>App Store.</em>', 'Scanne ta facture en 20 secondes.', 'celebrate')],
  ['H7_fakto', hook('Fakto a une question', 'Tu as vérifié<br>tes factures<br><em>ce mois-ci ?</em>', 'Lui, il les lit pour toi.', 'sleepy')],
];

(async () => {
  const only = process.argv.slice(2);
  const list = only.length ? hooks.filter(([n]) => only.includes(n)) : hooks;
  const browser = await chromium.launch();
  for (const [name, html] of list) {
    const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
    const tmp = path.join(os.tmpdir(), `myfakt_h_${name}.html`);
    fs.writeFileSync(tmp, `<html><head><meta charset="utf-8"><style>${CSS.replace('W', '1080px').replace('H', '1920px')}${V}</style></head><body>${html}</body></html>`);
    await page.goto('file://' + tmp);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT, name + '.png') });
    await page.close(); fs.unlinkSync(tmp);
  }
  await browser.close();
  const sec = 3, fade = 0.4, fps = 30;
  for (const [name] of list) {
    const imgs = [name, 'T2_scanne', 'T3_compare', 'T4_economise', 'T5_cta'];
    const args = ['-y'];
    imgs.forEach(i => args.push('-i', path.join(OUT, i + '.png')));
    let fc = imgs.map((_, k) => `[${k}:v]scale=1188:2112,zoompan=z='min(1+0.0015*on,1.08)':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d=${sec * fps}:s=1080x1920:fps=${fps},setsar=1[v${k}]`).join(';');
    let last = 'v0';
    for (let k = 1; k < imgs.length; k++) { fc += `;[${last}][v${k}]xfade=transition=fade:duration=${fade}:offset=${(k * (sec - fade)).toFixed(2)}[x${k}]`; last = `x${k}`; }
    args.push('-filter_complex', fc, '-map', `[${last}]`, '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-r', String(fps), '-movflags', '+faststart', path.join(OUT, 'VIDEO_' + name + '.mp4'));
    execFileSync('ffmpeg', args, { stdio: 'ignore' });
  }
  console.log('OK');
})();
