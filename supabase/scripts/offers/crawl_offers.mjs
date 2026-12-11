// Lit les pages d'offres (vrai navigateur : beaucoup de sites affichent leurs prix en JavaScript)
// et les dépose dans offer_pages via l'API Supabase ; ingest-offers les traite ensuite.
// Usage : node crawl_offers.mjs [--dry-run]   (variables : SUPABASE_ACCESS_TOKEN, PROJECT_REF)
import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)("playwright");
import { readFileSync, writeFileSync } from "node:fs";

const DRY = process.argv.includes("--dry-run");
const REF = process.env.PROJECT_REF ?? "uwdmdgzjbkxhxyrwpjqe";
const sources = JSON.parse(readFileSync(new URL("./sources.json", import.meta.url)));
const proxy = process.env.HTTPS_PROXY ? { server: process.env.HTTPS_PROXY } : undefined;
const browser = await chromium.launch({ proxy });
const ctx = await browser.newContext({
  locale: "fr-FR", viewport: { width: 1366, height: 900 },
  userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36",
});
const pages = [];
for (const [category, list] of Object.entries(sources)) {
  if (!Array.isArray(list)) continue;
  for (const { provider, url, clicks } of list) {
    const p = await ctx.newPage();
    try {
      const r = await p.goto(url, { waitUntil: "domcontentloaded", timeout: 45000 });
      await p.waitForTimeout(5000);
      // fait défiler pour charger les cartes d'offres paresseuses
      for (let y = 0; y < 6; y++) { await p.mouse.wheel(0, 1200); await p.waitForTimeout(400); }
      await dismissCookies(p);
      let text = await p.evaluate(() => document.body.innerText);
      // Configurateurs (RED, B&You…) : un seul prix affiché à la fois. On choisit chaque
      // volume et on note le prix affiché pour ce choix.
      for (const label of clicks ?? []) {
        if (!(await clickLabel(p, label))) { console.log(`  choix introuvable : ${label}`); continue; }
        await p.waitForTimeout(3000);
        const after = await p.evaluate(() => document.body.innerText);
        const lines = after.split("\n").map((l) => l.trim()).filter(Boolean);
        const i = lines.findIndex((l) => /€/.test(l));
        text += `\n=== Volume choisi : ${label} ===\n` + (i >= 0 ? lines.slice(Math.max(0, i - 3), i + 6).join("\n") : "");
      }
      text = text.slice(0, 120000);
      const prices = (text.match(/\d+[,.]\d{2}\s*€|\d+\s*€\s*\d{2}/g) ?? []).length;
      console.log(`${r?.status()} ${provider} ${url} : ${text.length} caractères, ${prices} prix`);
      if (r && r.ok() && prices > 0) pages.push({ category, provider, url, text });
    } catch (e) {
      console.log(`ÉCHEC ${provider} ${url} : ${String(e).slice(0, 120)}`);
    }
    await p.close();
  }
}
await browser.close();

async function dismissCookies(p) {
  for (const name of ["Continuer sans accepter", "Tout refuser", "Refuser", "Tout accepter", "Accepter"]) {
    try { await p.getByRole("button", { name }).first().click({ timeout: 1500 }); return; } catch { /* bouton absent */ }
  }
}

/** Clique le choix dont le texte vaut `label` (espaces ignorés) : son <label>/<input> si possible. */
function clickLabel(p, label) {
  return p.evaluate((label) => {
    const norm = (x) => (x || "").replace(/\s+/g, "").toLowerCase();
    const els = [...document.querySelectorAll("button,label,a,li,span,div")].filter((e) => norm(e.innerText) === norm(label));
    els.sort((a, b) => a.innerText.length - b.innerText.length);
    const el = els.find((e) => e.offsetParent !== null) ?? els[0];
    if (!el) return false;
    const target = el.closest("label") ?? el.querySelector("label,input") ?? el.closest("button,a,[role=radio],[role=button]") ?? el;
    target.click();
    return true;
  }, label);
}
if (DRY) { writeFileSync("offer_pages.json", JSON.stringify(pages, null, 1)); console.log(`${pages.length} pages (essai, rien écrit)`); process.exit(0); }
if (!pages.length) { console.error("Aucune page lue"); process.exit(1); }

const q = (s) => { const tag = "$o" + Math.random().toString(36).slice(2, 8) + "$"; return tag + s + tag; };
const values = pages.map((p) => `(${q(p.category)}, ${q(p.provider)}, ${q(p.url)}, ${q(p.text)})`).join(",\n");
const res = await fetch(`https://api.supabase.com/v1/projects/${REF}/database/query`, {
  method: "POST",
  headers: { Authorization: `Bearer ${process.env.SUPABASE_ACCESS_TOKEN}`, "Content-Type": "application/json" },
  body: JSON.stringify({ query: `insert into offer_pages (category, provider, url, page_text) values ${values};` }),
});
console.log(`Dépôt de ${pages.length} pages : HTTP ${res.status}`);
if (!res.ok) { console.error(await res.text()); process.exit(1); }
