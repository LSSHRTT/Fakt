// Génère les visuels Instagram (1080×1350 + 1 story 1080×1920) aux couleurs MyFakt.
// Usage : node marketing/instagram/make_posts.js   (depuis la racine du dépôt)
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

const ROOT = path.resolve(__dirname, '../..');
const OUT = path.join(__dirname, 'posts');
fs.mkdirSync(OUT, { recursive: true });
const f = (p) => 'file://' + path.join(ROOT, p);
const shot = (i) => f(`store/screenshots/MyFakt_AppStore_${i}.png`);
const fakto = (m) => f(`app/assets/mascot/fakto${m ? '_' + m : ''}.png`);

const CSS = `
@font-face { font-family: Sora; src: url('${f('landing/fonts/Sora.ttf')}'); font-weight: 100 900; }
* { margin: 0; box-sizing: border-box; }
body { width: W; height: H; font-family: Sora; color: #F2FFF8; overflow: hidden;
  background: radial-gradient(120% 70% at 20% 0%, #0d3b26 0%, #031a10 38%, #000302 72%); position: relative; }
body::after { content: ''; position: absolute; inset: 0; pointer-events: none;
  background-image: linear-gradient(rgba(255,255,255,.025) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,.025) 1px, transparent 1px);
  background-size: 6px 6px; }
.pad { position: absolute; inset: 0; padding: 92px 84px; display: flex; flex-direction: column; }
.pill { align-self: flex-start; background: #19FF8C; color: #000302; font-weight: 800; font-size: 30px;
  padding: 14px 28px; border-radius: 40px; box-shadow: 0 0 40px rgba(25,255,140,.45); }
h1 { font-size: 104px; line-height: 1.0; font-weight: 800; letter-spacing: -4px; margin-top: 36px; }
h1 em, .g { font-style: normal; color: #19FF8C; }
p.sub { font-size: 36px; line-height: 1.35; color: #9DB8AC; margin-top: 28px; font-weight: 500; }
.brand { position: absolute; left: 84px; bottom: 70px; display: flex; align-items: center; gap: 18px; font-weight: 800; font-size: 36px; }
.brand img { width: 64px; height: 64px; border-radius: 16px; }
.store { position: absolute; right: 84px; bottom: 74px; font-size: 26px; font-weight: 700; color: #9DB8AC; }
.phone { position: absolute; border-radius: 48px; overflow: hidden; box-shadow: 0 40px 120px rgba(0,0,0,.6), 0 0 80px rgba(25,255,140,.12); }
.phone img { display: block; width: 100%; }
.card { background: rgba(255,255,255,.06); border: 1.5px solid rgba(255,255,255,.12); border-radius: 32px; padding: 34px 38px;
  display: flex; align-items: center; gap: 28px; font-size: 38px; font-weight: 700; }
.card .dot { flex: none; width: 64px; height: 64px; border-radius: 50%; background: #19FF8C; color: #000302;
  display: flex; align-items: center; justify-content: center; font-size: 34px; font-weight: 900; }
.card small { display: block; font-size: 27px; color: #9DB8AC; font-weight: 500; margin-top: 6px; }
.num { position: absolute; right: 84px; top: 92px; font-size: 28px; color: #9DB8AC; font-weight: 700; }
`;
const brand = `<div class="brand"><img src="${f('landing/logo-mark.png')}">MyFakt</div>`;
// Recadre une capture App Store sur le téléphone (bas de l'image).
const phone = (i, { left, top, width, from = 0.36 }) =>
  `<div class="phone" style="left:${left}px;top:${top}px;width:${width}px;height:${width * 2868 / 1320 * (1 - from)}px">
     <img src="${shot(i)}" style="margin-top:-${width * 2868 / 1320 * from}px"></div>`;

const posts = [
  ['01_teaser_J-2', `
    <div class="pad"><div class="pill">J-2</div>
      <h1>Fakto arrive<br>sur ton <em>iPhone.</em></h1>
      <p class="sub">Il lit tes factures et te dit<br>si tu paies trop cher.</p></div>
    <img src="${fakto('searching')}" style="position:absolute;right:40px;bottom:120px;width:640px">
    ${brand}<div class="store">Bientôt sur l'App Store</div>`],
  ['02_trop_cher', `
    <div class="pad"><div class="pill">⚡ Résultat en 20 secondes</div>
      <h1>Tu paies<br><em>trop cher ?</em><br>On te le prouve.</h1></div>
    ${phone(1, { left: 440, top: 610, width: 560, from: 0.38 })}
    <img src="${fakto('happy')}" style="position:absolute;left:90px;top:760px;width:340px">
    ${brand}`],
  ['03_carrousel_1_scanne', `
    <div class="pad"><div class="pill">1 / 3 · Une photo suffit</div>
      <h1>Scanne<br>ta <em>facture.</em></h1>
      <p class="sub">Électricité, gaz, box, mobile,<br>assurance, mutuelle.</p></div>
    ${phone(2, { left: 470, top: 560, width: 540, from: 0.36 })}
    <div class="num">→</div>${brand}`],
  ['04_carrousel_2_compare', `
    <div class="pad"><div class="pill">2 / 3 · Ton prix face au marché</div>
      <h1>On compare<br>aux prix <em>officiels.</em></h1>
      <p class="sub">CRE pour l'énergie,<br>INSEE pour le reste.</p></div>
    ${phone(3, { left: 470, top: 600, width: 540, from: 0.36 })}
    <div class="num">→</div>${brand}`],
  ['05_carrousel_3_economise', `
    <div class="pad"><div class="pill">3 / 3 · Tout au même endroit</div>
      <h1>Tu vois ce que<br>tu peux <em>économiser.</em></h1>
      <p class="sub">Et des offres moins chères<br>pour changer.</p></div>
    ${phone(4, { left: 470, top: 620, width: 540, from: 0.36 })}
    ${brand}<div class="store">Gratuit · App Store</div>`],
  ['06_sources_officielles', `
    <div class="pad"><div class="pill">Pas un avis : des chiffres publics</div>
      <h1>Comparé<br>à <em>quoi ?</em></h1>
      <div style="display:flex;flex-direction:column;gap:22px;margin-top:56px">
        <div class="card"><div class="dot">⚡</div><div>Électricité et gaz<small>Tarifs de la CRE</small></div></div>
        <div class="card"><div class="dot">📱</div><div>Mobile, box, assurances<small>Indices de prix de l'INSEE</small></div></div>
        <div class="card"><div class="dot">💧</div><div>Eau<small>Observatoire SISPEA, par département</small></div></div>
        <div class="card"><div class="dot">↻</div><div>Mis à jour chaque semaine</div></div>
      </div></div>${brand}`],
  ['07_confidentialite', `
    <div class="pad"><div class="pill">🔒 Tes factures restent à toi</div>
      <h1>Et mes<br><em>données ?</em></h1>
      <div style="display:flex;flex-direction:column;gap:22px;margin-top:56px;width:640px">
        <div class="card"><div class="dot">✓</div>Jamais vendues</div>
        <div class="card"><div class="dot">✓</div><div>Jamais utilisées pour entraîner une IA</div></div>
        <div class="card"><div class="dot">✓</div><div>Supprimables en un geste</div></div>
      </div></div>
    <img src="${fakto('ok')}" style="position:absolute;right:30px;bottom:150px;width:380px">${brand}`],
  ['08_voici_fakto', `
    <div class="pad"><div class="pill">Enchanté</div>
      <h1>Voici <em>Fakto.</em></h1>
      <p class="sub">Il lit tes factures à ta place.<br>Et il a des humeurs.</p></div>
    <img src="${fakto('happy')}" style="position:absolute;left:300px;top:470px;width:520px">
    <div style="position:absolute;left:60px;right:60px;bottom:170px;display:flex;justify-content:space-between">
      ${['sleepy', 'searching', 'celebrate', 'sad'].map(m => `<img src="${fakto(m)}" style="width:200px">`).join('')}</div>
    ${brand}`],
  ['09_disponible', `
    <div class="pad"><div class="pill">C'est sorti 🎉</div>
      <h1>MyFakt est<br>sur l'<em>App Store.</em></h1>
      <div style="display:flex;flex-direction:column;gap:20px;margin-top:52px;width:620px">
        <div class="card"><div class="dot">✓</div>3 analyses offertes chaque mois</div>
        <div class="card"><div class="dot">✓</div>Sans carte bancaire</div>
        <div class="card"><div class="dot">✓</div>Premium sans engagement</div>
      </div></div>
    <img src="${fakto('celebrate')}" style="position:absolute;right:20px;bottom:160px;width:440px">
    ${brand}<div class="store">Lien en bio</div>`],
];

module.exports = { CSS, f, shot, fakto, brand, phone };
if (require.main === module) (async () => {
  const browser = await chromium.launch();
  const render = async (name, html, W, H) => {
    const page = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 1 });
    // Fichier HTML réel : une page file:// peut charger les images et la police locales.
    const tmp = path.join(require('os').tmpdir(), `myfakt_${name}.html`);
    fs.writeFileSync(tmp, `<html><head><meta charset="utf-8"><style>${CSS.replace('W', W + 'px').replace('H', H + 'px')}</style></head><body>${html}</body></html>`);
    await page.goto('file://' + tmp);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT, name + '.png') });
    await page.close();
    fs.unlinkSync(tmp);
  };
  for (const [name, html] of posts) await render(name, html, 1080, 1350);
  // Story du jour J (1080×1920).
  await render('10_story_disponible', `
    <div class="pad" style="padding-top:220px"><div class="pill">C'est sorti 🎉</div>
      <h1 style="font-size:120px">MyFakt est<br>sur l'<em>App Store.</em></h1>
      <p class="sub">Scanne ta facture.<br>Vois si tu paies trop cher.<br>En 20 secondes.</p></div>
    <img src="${fakto('celebrate')}" style="position:absolute;left:240px;top:900px;width:600px">
    <div style="position:absolute;left:84px;right:84px;bottom:300px;text-align:center;font-size:40px;font-weight:800;color:#19FF8C">↑ Lien dans la story</div>
    ${brand}`, 1080, 1920);
  await browser.close();
  console.log('OK', fs.readdirSync(OUT).join(', '));
})();
