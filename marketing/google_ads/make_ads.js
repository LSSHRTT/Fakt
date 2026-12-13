// Images Google Ads (Demand Gen / Performance Max), même charte que les posts Instagram.
// Usage : node marketing/google_ads/make_ads.js   (depuis la racine du dépôt)
// Google préfère peu de texte sur l'image : une phrase courte, l'app et Fakto.
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
const { CSS, f, fakto, brand, phone } = require('../instagram/make_posts');

const OUT = path.join(__dirname, 'images');
fs.mkdirSync(OUT, { recursive: true });
const extra = `
.ad h1 { margin-top: 0 }
.tag { font-size: 30px; color: #9DB8AC; font-weight: 600; margin-top: 22px }
.logo-sq { display:flex; align-items:center; justify-content:center; inset:0; position:absolute }
`;

const ads = [
  // Paysage 1,91:1
  ['paysage_1200x628', 1200, 628, `
    <div class="pad ad" style="padding:70px 64px">
      <h1 style="font-size:76px;letter-spacing:-3px">Tu paies<br><em>trop cher ?</em></h1>
      <p class="tag">Une photo de ta facture,<br>la réponse en 20 secondes.</p></div>
    ${phone(1, { left: 640, top: 70, width: 330, from: 0.36 })}
    <img src="${fakto('happy')}" style="position:absolute;right:20px;bottom:10px;width:220px">
    <div class="brand" style="left:64px;bottom:50px;font-size:30px"><img src="${f('landing/logo-mark.png')}" style="width:52px;height:52px">MyFakt</div>`],
  // Carré 1:1
  ['carre_1200x1200', 1200, 1200, `
    <div class="pad ad" style="padding:96px 90px">
      <h1 style="font-size:100px">Tu paies<br><em>trop cher ?</em></h1>
      <p class="tag" style="font-size:36px">On te le prouve en 20 secondes.</p></div>
    ${phone(1, { left: 560, top: 470, width: 520, from: 0.36 })}
    <img src="${fakto('happy')}" style="position:absolute;left:110px;top:640px;width:380px">
    ${brand}`],
  // Portrait 4:5
  ['portrait_960x1200', 960, 1200, `
    <div class="pad ad" style="padding:86px 72px">
      <h1 style="font-size:92px">Tu paies<br><em>trop cher ?</em></h1>
      <p class="tag" style="font-size:34px">Une photo, la bonne offre.</p></div>
    ${phone(2, { left: 400, top: 500, width: 480, from: 0.36 })}
    <img src="${fakto('searching')}" style="position:absolute;left:40px;top:660px;width:360px">
    ${brand}`],
  // Logo carré
  ['logo_1200x1200', 1200, 1200, `
    <div class="logo-sq"><img src="${f('landing/logo.png')}" style="width:820px;height:820px;border-radius:180px"></div>`],
];

(async () => {
  const browser = await chromium.launch();
  for (const [name, w, h, html] of ads) {
    const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
    const tmp = path.join(require('os').tmpdir(), `myfakt_ad_${name}.html`);
    fs.writeFileSync(tmp, `<html><head><meta charset="utf-8"><style>${CSS.replace('W', w + 'px').replace('H', h + 'px')}${extra}</style></head><body>${html}</body></html>`);
    await page.goto('file://' + tmp);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT, name + '.png') });
    await page.close();
    fs.unlinkSync(tmp);
  }
  await browser.close();
  console.log('OK');
})();
