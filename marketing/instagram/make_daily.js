// Posts Instagram quotidiens (1080×1350), même charte que make_posts.js.
// Usage : node marketing/instagram/make_daily.js [nom ...]   (depuis la racine du dépôt)
// Pas d'emoji dans les visuels (rendu gris sans police couleur) : icônes SVG ou glyphes.
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
const { CSS, f, shot, fakto, brand, phone } = require('./make_posts');

const OUT = path.join(__dirname, 'posts');
const svg = (d, s = 40) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="#000302">${d}</svg>`;
const I = {
  wifi: svg('<path d="M12 18.5a1.8 1.8 0 1 0 0 3.6 1.8 1.8 0 0 0 0-3.6zM5.6 13.4l1.8 1.8a6.5 6.5 0 0 1 9.2 0l1.8-1.8a9 9 0 0 0-12.8 0zM1.8 9.6l1.8 1.8a12 12 0 0 1 16.8 0l1.8-1.8a14.6 14.6 0 0 0-20.4 0z"/>'),
  mob: svg('<rect x="6" y="2" width="12" height="20" rx="3" fill="none" stroke="#000302" stroke-width="2.4"/><circle cx="12" cy="18" r="1.3"/>'),
  shield: svg('<path d="M12 2 4 5v6c0 5 3.4 9.4 8 11 4.6-1.6 8-6 8-11V5z"/>'),
  bolt: svg('<path d="M13 2 4 14h7l-1 8 9-12h-7z"/>'),
  heart: svg('<path d="M12 21s-8-5.2-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 10c0 5.8-8 11-8 11z"/>'),
  house: svg('<path d="M12 3 2 11h3v9h5v-6h4v6h5v-9h3z"/>'),
};
const card = (ico, title, sub) =>
  `<div class="card"><div class="dot">${ico}</div><div>${title}${sub ? `<small>${sub}</small>` : ''}</div></div>`;
const extra = `
.big-vf { display:flex; gap:24px; margin-top:44px }
.vf { flex:1; border-radius:36px; padding:34px; font-size:44px; font-weight:800; text-align:center }
.vf.on { background:#19FF8C; color:#000302; box-shadow:0 0 60px rgba(25,255,140,.45) }
.vf.off { background:rgba(255,255,255,.06); border:1.5px solid rgba(255,255,255,.14); color:#6f8a7e; text-decoration:line-through }
.bar { display:flex; align-items:center; gap:22px; margin-top:26px }
.bar .lab { width:350px; font-size:36px; font-weight:800 }
.bar .bx { flex:1; height:96px; border-radius:24px; display:flex; align-items:center; padding:0 26px; font-size:30px; line-height:1.15; font-weight:800; color:#000302 }
`;

const posts = [
  ['11_trois_factures', `
    <div class="pad"><div class="pill">À vérifier avant 2027</div>
      <h1>3 factures que<br>tu ne vérifies<br><em>jamais.</em></h1>
      <div style="display:flex;flex-direction:column;gap:22px;margin-top:50px;width:700px">
        ${card(I.wifi, 'Ta box internet', 'Son prix a peut-être bougé depuis')}
        ${card(I.mob, 'Ton forfait mobile', 'Comparé au prix moyen du marché')}
        ${card(I.shield, 'Ton assurance', 'Habitation ou auto')}
      </div></div>
    <img src="${fakto('searching')}" style="position:absolute;right:20px;bottom:150px;width:330px">${brand}`],
  ['12_vrai_faux_elec', `
    <div class="pad"><div class="pill">Vrai ou faux ?</div>
      <h1 style="font-size:84px">« Changer de<br>fournisseur d'électricité,<br>ça coupe le <em>courant.</em> »</h1>
      <div class="big-vf"><div class="vf off">Vrai</div><div class="vf on">Faux</div></div>
      <p class="sub">Même compteur, même réseau : le changement<br>se fait sans coupure ni intervention.</p></div>
    <img src="${fakto('happy')}" style="position:absolute;left:360px;bottom:110px;width:350px">
    ${brand}<div class="store">Glisse ta réponse en commentaire</div>`],
  ['13_pov_facture', `
    <div class="pad"><div class="pill">POV</div>
      <h1>Tu ouvres<br>ta facture et…<br><em>tu ne comprends rien.</em></h1></div>
    <img src="${fakto('sad')}" style="position:absolute;left:70px;top:720px;width:360px">
    ${phone(3, { left: 470, top: 620, width: 520, from: 0.36 })}
    <div style="position:absolute;left:84px;top:1110px;font-size:34px;font-weight:700;color:#9DB8AC">Fakto la lit pour toi.</div>
    ${brand}`],
  ['14_detail_facture_elec', `
    <div class="pad"><div class="pill">Facture d'électricité</div>
      <h1>Ce que tu paies<br><em>vraiment.</em></h1>
      <div style="margin-top:56px;width:910px">
        <div class="bar"><div class="lab">La fourniture</div><div class="bx" style="background:#19FF8C">énergie consommée<br>+ abonnement</div></div>
        <div class="bar"><div class="lab">L'acheminement</div><div class="bx" style="background:#7dffbd">le réseau (TURPE)</div></div>
        <div class="bar"><div class="lab">Les taxes</div><div class="bx" style="background:#c9ffe3">taxes et TVA</div></div>
      </div>
      <p class="sub" style="margin-top:44px">Seule la fourniture change<br>d'un fournisseur à l'autre.</p></div>
    <img src="${fakto('searching')}" style="position:absolute;right:40px;bottom:140px;width:320px">
    ${brand}`],
  ['15_checklist_janvier', `
    <div class="pad"><div class="pill">Avant janvier</div>
      <h1>Ta checklist<br><em>anti-hausses.</em></h1>
      <div style="display:flex;flex-direction:column;gap:18px;margin-top:46px;width:720px">
        ${card(I.bolt, 'Électricité et gaz')}
        ${card(I.wifi, 'Box internet')}
        ${card(I.mob, 'Forfait mobile')}
        ${card(I.house, 'Assurance habitation')}
        ${card(I.heart, 'Mutuelle')}
      </div></div>
    <img src="${fakto('ok')}" style="position:absolute;right:10px;bottom:150px;width:300px">
    ${brand}<div class="store">Une photo par facture</div>`],
  ['16_vrai_faux_resiliation', `
    <div class="pad"><div class="pill">Vrai ou faux ?</div>
      <h1 style="font-size:84px">« Après 1 an, je peux<br>résilier mon assurance<br>quand je <em>veux.</em> »</h1>
      <div class="big-vf"><div class="vf on">Vrai</div><div class="vf off">Faux</div></div>
      <p class="sub">Assurance auto, habitation et mutuelle :<br>résiliables à tout moment après un an.</p></div>
    <img src="${fakto('celebrate')}" style="position:absolute;left:330px;bottom:150px;width:420px">
    ${brand}<div class="store">Lien en bio</div>`],
];

module.exports = { posts };
if (require.main === module) (async () => {
  const only = process.argv.slice(2);
  const list = only.length ? posts.filter(([n]) => only.includes(n)) : posts;
  const browser = await chromium.launch();
  for (const [name, html] of list) {
    const page = await browser.newPage({ viewport: { width: 1080, height: 1350 }, deviceScaleFactor: 1 });
    const tmp = path.join(require('os').tmpdir(), `myfakt_${name}.html`);
    fs.writeFileSync(tmp, `<html><head><meta charset="utf-8"><style>${CSS.replace('W', '1080px').replace('H', '1350px')}${extra}</style></head><body>${html}</body></html>`);
    await page.goto('file://' + tmp);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT, name + '.png') });
    await page.close();
    fs.unlinkSync(tmp);
  }
  await browser.close();
  console.log('OK', list.map(([n]) => n).join(', '));
})();
