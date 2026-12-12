// Diagnostic (lecture seule) des dernières factures d'une ou plusieurs catégories :
// ce que l'IA a lu, la référence de marché utilisée et le résultat de la comparaison
// (même calcul que compare-bill). N'affiche ni nom, ni adresse, ni numéro de contrat.
// Usage : CATEGORIES=assurance_sante,electricite NB=8 node --experimental-strip-types diagnostic_bills.ts
import { computeComparison, metricFor, regionFrom, type BillLike } from "../functions/_shared/comparison.ts";

const REF = process.env.PROJECT_REF!;
const TOKEN = process.env.SUPABASE_ACCESS_TOKEN!;
const cats = (process.env.CATEGORIES || "telecom_mobile,telecom_internet").split(",").map((c) => c.trim()).filter((c) => /^[a-z_]+$/.test(c));
const nb = Math.min(50, Number(process.env.NB || 8));

async function q(sql: string): Promise<any[]> {
  const r = await fetch(`https://api.supabase.com/v1/projects/${REF}/database/query`, {
    method: "POST",
    headers: { authorization: `Bearer ${TOKEN}`, "content-type": "application/json", "user-agent": "fakt-diagnostic" },
    body: JSON.stringify({ query: sql }),
  });
  if (!r.ok) throw new Error(`${r.status} ${await r.text()}`);
  return r.json();
}

const list = cats.map((c) => `'${c}'`).join(",");
const bills = await q(`select b.*, p.postal_code from bills b left join profiles p on p.id = b.user_id
  where b.category in (${list}) order by b.created_at desc limit ${nb}`);
console.log(`${bills.length} facture(s) : ${cats.join(", ")}`);

for (const b of bills) {
  const lines = await q(`select label, amount from bill_line_items where bill_id = '${b.id}'`);
  const metric = metricFor(b.category);
  const region = regionFrom(b.postal_code);
  let ref: any = null;
  for (const r of [region, "FR"]) {
    const rows = await q(`select region_code, avg_value, p25_value, valid_from, source from market_prices
      where category='${b.category}' and metric='${metric}' and region_code='${r}' order by valid_from desc limit 1`);
    if (rows.length) { ref = rows[0]; break; }
  }
  const num = (v: unknown) => (v == null ? null : Number(v));
  const like: BillLike = {
    category: b.category, total_amount_incl_tax: num(b.total_amount_incl_tax), subscription_monthly: num(b.subscription_monthly),
    energy_kwh: num(b.energy_kwh), unit_price_kwh: num(b.unit_price_kwh), water_m3: num(b.water_m3),
    period_start: b.period_start, period_end: b.period_end,
  } as BillLike;
  const res = computeComparison(like, ref ? { avg_value: Number(ref.avg_value), p25_value: num(ref.p25_value) } : null);
  console.log("=".repeat(100));
  const show: Record<string, unknown> = {
    le: String(b.created_at).slice(0, 10), categorie: b.category, document: b.raw_extraction?.document_type,
    fournisseur: b.provider_raw_name, offre: b.plan_name, option: b.option_type,
    total_ttc: b.total_amount_incl_tax, abonnement_mensuel: b.subscription_monthly,
    periode: `${b.period_start ?? "?"} → ${b.period_end ?? "?"}`, kwh: b.energy_kwh, prix_kwh: b.unit_price_kwh,
    confiance: b.confidence_overall, notes: b.extraction_notes, region,
  };
  for (const [k, v] of Object.entries(show)) console.log(`${k.padStart(20)} : ${v ?? ""}`);
  console.log(`${"conso (brut)".padStart(20)} : ${JSON.stringify(b.raw_extraction?.consumption ?? null)}`);
  console.log(`${"contrat (brut)".padStart(20)} : ${JSON.stringify(b.raw_extraction?.contract ?? null)}`);
  for (const l of lines) console.log(`${"".padStart(20)}   · ${l.label} : ${l.amount}`);
  console.log(`${"référence".padStart(20)} : ${ref ? `${metric} ${ref.region_code} moy=${ref.avg_value} p25=${ref.p25_value ?? "-"} (${ref.valid_from}, ${ref.source ?? "?"})` : "AUCUNE"}`);
  console.log(`${"comparaison".padStart(20)} : ${JSON.stringify(res)}`);
}
