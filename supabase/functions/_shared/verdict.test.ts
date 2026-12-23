import { test } from "node:test";
import assert from "node:assert/strict";
import { readFacts } from "./facts.ts";
import type { GasOffer, MarketOffer } from "./offers.ts";
import type { EnergyOfferRow } from "./search.ts";
import { buildVerdict, countable, powerFor, type Sources } from "./verdict.ts";

const now = Date.parse("2026-12-23T18:00:00Z");
const none: Sources = { data: null, persons: null, market: [], energy: [], gas: [], gasFixed: null, reference: null, insurers: [] };
const run = (bill: Record<string, unknown>, facts: object = {}, src: Partial<Sources> = {}) =>
  buildVerdict(bill as Parameters<typeof buildVerdict>[0], readFacts(facts), { ...none, ...src }, now);
const near = (value: number | undefined, expected: number) => assert.ok(Math.abs((value ?? NaN) - expected) < 0.02, `${value} au lieu de ${expected}`);

const offer = (provider: string, name: string, price: number, o: Partial<MarketOffer> = {}): MarketOffer => ({
  provider, name, monthly_price: price, promo_months: null, price_after_promo: null, data_go: 100, network: "5G",
  commitment_months: 0, url: "https://example.org/offre", checked_at: "2026-12-23", ...o,
});
const box = (provider: string, name: string, price: number, o: Partial<MarketOffer> = {}) =>
  offer(provider, name, price, { data_go: null, network: null, tech: "fibre", tv: false, speed_mbps: 1000, setup_fee: null, ...o });

// ───────────── Mobile ─────────────

const mobile = { category: "telecom_mobile", provider_raw_name: "SFR", plan_name: "Forfait 50 Go", subscription_monthly: 20, raw_extraction: {} };

test("mobile : tu paies trop, avec une seule offre, le plus cher et le nombre d'offres comparées", () => {
  const v = run(mobile, {}, { data: 50, market: [
    offer("A", "Essentiel", 2, { promo_months: 2, price_after_promo: 18 }), offer("B", "Petit", 1, { data_go: 10 }),
    offer("C", "Malin", 10.25, { promo_months: 6, price_after_promo: 10.69 }), offer("D", "Luxe", 30),
  ] });
  assert.equal(v.status, "overpaying");
  assert.equal(v.current, 240);
  assert.equal(v.gap, 114.36);
  assert.equal(v.best?.name, "C");
  assert.equal(v.best?.annual_price, 125.64);
  assert.deepEqual([v.lowest, v.highest, v.count], [125.64, 360, 3]);
  assert.deepEqual(v.known, { price: 20, data: 50 });
  assert.equal(countable(v), true);
});

test("seuil : moins de 36 € d'écart par an, bien placé", () => {
  const at = (fee: number | null) => run(mobile, {}, { data: 50, market: [offer("A", "Essentiel", 17, { setup_fee: fee })] });
  assert.deepEqual([at(0.01).status, at(0.01).gap], ["well_placed", 35.99]);
  assert.equal(at(0.01).best?.name, "A", "l'offre reste visible, discrètement");
  assert.equal(countable(at(0.01)), false);
  assert.deepEqual([at(null).status, at(null).gap], ["overpaying", 36]);
});

test("déjà moins cher que toutes les offres : aucun écart négatif, aucune offre", () => {
  for (const price of [25, 19.95]) {
    const v = run(mobile, {}, { data: 50, market: [offer("A", "Essentiel", price)] });
    assert.deepEqual([v.status, v.gap, v.best, v.count], ["well_placed", 0, undefined, 1]);
    near(v.lowest, price * 12);
    near(v.highest, price * 12);
  }
});

test("une promo pour nouveaux clients n'est pas proposée à un client de la marque", () => {
  const free = { ...mobile, provider_raw_name: "Free Mobile", plan_name: "Forfait Free 5G+" };
  const v = run(free, {}, { data: 100, market: [
    offer("Free Mobile", "Série Free", 5, { promo_months: 12, price_after_promo: 19.99 }),
    offer("Free Mobile", "Forfait Free 5G+ (350 Go)", 6), offer("Free Mobile", "Forfait 100 Go", 9), offer("B", "Autre", 12),
  ] });
  assert.equal(v.best?.detail.plan, "Forfait 100 Go", "un autre forfait de la marque reste possible");
  assert.equal(v.count, 2);
});

test("mobile : ce qui manque devient une question, dans l'ordre", () => {
  assert.deepEqual(run(mobile).questions, ["data_volume"]);
  assert.deepEqual(run({ ...mobile, subscription_monthly: null }).questions, ["monthly_price", "data_volume"]);
  assert.equal(run(mobile).status, "question");
  assert.equal(countable(run(mobile)), false);
});

test("remise temporaire : prix payé aujourd'hui, et le prix d'après est annoncé", () => {
  const promo = { ...mobile, subscription_monthly: 24.99, total_amount_incl_tax: 14.99,
    raw_extraction: { line_items: [{ label: "Forfait 200 Go", amount: 24.99 }, { label: "Remise promo pendant 12 mois", amount: -10 }] } };
  const market = [offer("A", "Essentiel", 9.99)];
  const v = run(promo, {}, { data: 50, market });
  assert.equal(v.current, 179.88);
  assert.deepEqual(v.notes, ["temporary_discount"]);
  assert.deepEqual(v.known, { price: 14.99, price_later: 24.99, data: 50 });
  // Prix saisi par la personne : plus aucune déduction, sinon la question reviendrait sans fin.
  const typed = run({ ...promo, subscription_monthly: 14.99, total_amount_incl_tax: 31 }, { confirmed: ["subscription_monthly"] }, { data: 50, market });
  assert.equal(typed.current, 179.88);
  assert.deepEqual(typed.notes, []);
  assert.deepEqual(run({ ...promo, total_amount_incl_tax: 31 }, {}, { data: 50, market }).questions, ["monthly_price"]);
});

test("lignes d'une facture ancienne, écrites avec d'autres clés : la remise compte quand même", () => {
  const old = { ...mobile, subscription_monthly: 24.99, raw_extraction: { line_items: [
    { libelle: "Forfait 50 Go", montant: "24,99 €" }, { libelle: "Remise fidélité", montant: "-5,00 €" }, null, { libelle: "Total" },
  ] } };
  near(run(old, {}, { data: 50, market: [offer("A", "Essentiel", 10)] }).current, 239.88);
});

test("prix lu supérieur au montant du mois : on demande le vrai prix", () => {
  const b = { ...mobile, period_start: "2026-11-23", period_end: "2026-12-23", total_amount_incl_tax: 8 };
  assert.deepEqual(run(b, {}, { data: 50, market: [offer("A", "Essentiel", 5)] }).questions, ["monthly_price"]);
});

// ───────────── Box ─────────────

const boxes = [box("RED by SFR", "Box 7", 23.99), box("SFR", "SFR Fibre Starter", 27.99, { tv: true, commitment_months: 12 }),
  box("Free", "Freebox Pop", 29.99, { tv: true, promo_months: 12, price_after_promo: 39.99, speed_mbps: 5000 }),
  box("SFR", "SFR Fibre Premium", 45.99, { tv: true }), box("Bouygues Telecom", "4G box", 29.99, { tech: "4g", tv: true })];
const pop = { category: "telecom_internet", provider_raw_name: "Free", plan_name: "Freebox Pop", subscription_monthly: 39.99, raw_extraction: {} };

test("box sans technologie écrite : une seule question, puis un verdict à TV égale", () => {
  const q = run(pop, {}, { market: boxes });
  assert.deepEqual([q.status, q.questions], ["question", ["box_tech"]]);
  assert.equal(q.known.tv, true, "TV trouvée au catalogue");
  const v = run(pop, { box_tech: "fibre" }, { market: boxes });
  assert.equal(v.status, "overpaying");
  assert.equal(v.best?.detail.plan, "SFR Fibre Starter");
  assert.equal(v.gap, 144);
  assert.deepEqual(v.known, { price: 39.99, tech: "fibre", tv: true, speed_mbps: 5000 });
  assert.equal(countable(v), true);
  assert.deepEqual(run(pop, { box_tech: "4g5g" }, { market: boxes }).best?.name, "Bouygues Telecom");
});

test("technologie inconnue de la personne : tout est comparé, la fibre reste à vérifier et rien n'est compté", () => {
  const v = run(pop, { box_tech: "unknown", tv: false }, { market: boxes });
  assert.equal(v.best?.name, "RED by SFR");
  assert.deepEqual(v.notes, ["check_fibre"]);
  assert.equal(v.count, 4, "toutes les technologies, hors promo de sa propre marque");
  assert.equal(countable(v), false);
});

test("TV inconnue : une question, et la réponse change l'offre", () => {
  const old = { ...pop, provider_raw_name: "Orange", plan_name: "Livebox Fibre", subscription_monthly: 42.99 };
  const market = [...boxes, box("Orange", "Livebox Classic", 29.99, { tv: true, promo_months: 12, price_after_promo: 42.99 })];
  assert.deepEqual(run(old, {}, { market }).questions, ["box_tv"]);
  assert.equal(run(old, { tv: true }, { market }).gap, 180);
  assert.equal(run(old, { tv: false }, { market }).gap, 228);
});

test("box et mobile sur la même facture : on demande le prix de la box", () => {
  const both = { ...pop, provider_raw_name: "Orange", plan_name: "Livebox Fibre + mobile 100 Go", subscription_monthly: 59.99 };
  assert.deepEqual(run(both, {}, { market: boxes }).questions, ["box_price", "box_tv"]);
  const v = run(both, { box_monthly: 42.99, tv: true }, { market: boxes });
  assert.equal(v.current, 515.88);
  assert.equal(v.gap, 180);
});

// ───────────── Électricité ─────────────

const row = (provider: string, name: string, sub: number, base: number, o: Partial<EnergyOfferRow> = {}): EnergyOfferRow => ({
  provider, offer: name, kva: 6, option: "base", green: false, green_pct: null, sub_month: sub, kwh_base: base, kwh_hp: null, kwh_hc: null,
  trv_sub_month: 15.65, trv_kwh_base: 0.2001, trv_kwh_hp: null, trv_kwh_hc: null, surveyed_on: "2026-12-01", ...o,
});
const energy = [row("EDF", "ZEN ONLINE", 15.65, 0.193), row("EDF", "TARIF BLEU - RÉGLEMENTÉ (PARTICULIERS)", 15.65, 0.2001),
  row("Ohm Energie", "OHM SÉRÉNITÉ FIXE 1 AN", 17, 0.21), row("Octopus Energy", "DRIVE PACK", 40, 0.3)];
const year = { period_start: "2025-12-01", period_end: "2026-12-01" };
const twoMonths = { period_start: "2026-10-01", period_end: "2026-12-01" };
const elec = { category: "electricite", provider_raw_name: "EDF", plan_name: "Tarif Bleu", total_amount_incl_tax: 1032, energy_kwh: 4200,
  option_type: "base", ...year, raw_extraction: { contract: { power_kva: 6 }, consumption: {} } };

test("électricité, facture annuelle : écart faible, bien placé, offres spéciales hors échelle", () => {
  const v = run(elec, {}, { energy });
  assert.equal(v.status, "well_placed");
  assert.equal(v.current, 1032);
  assert.equal(v.best?.detail.plan, "ZEN ONLINE");
  near(v.gap, 33.6);
  assert.equal(v.count, 2, "ni son propre contrat ni l'offre voiture");
  near(v.highest, 1086);
  assert.deepEqual(v.notes, []);
  assert.deepEqual(v.known, { kva: 6, option: "base", annual_kwh: 4200 });
});

test("électricité, deux mois : ramenés à l'année et annoncés comme une estimation", () => {
  const v = run({ ...elec, ...twoMonths, energy_kwh: 640, total_amount_incl_tax: 158 }, {}, { energy });
  near(v.current, 945.41);
  assert.deepEqual(v.notes, ["estimated_year"]);
  assert.equal(v.known.annual_kwh, 3830);
});

test("électricité : consommation annuelle connue, l'abonnement ne suit pas la saison", () => {
  const winter = { ...elec, ...twoMonths, energy_kwh: 1700, total_amount_incl_tax: 400 };
  const read = { contract: { power_kva: 6 }, consumption: { annual_kwh: 5000 } };
  const v = run({ ...winter, subscription_monthly: 15.65, raw_extraction: read }, {}, { energy });
  near(v.current, 1271.96);
  assert.deepEqual(v.notes, []);
  // Un abonnement de deux mois lu comme mensuel est repris du tarif réglementé.
  near(run({ ...winter, subscription_monthly: 31.3, raw_extraction: read }, {}, { energy }).current, 1271.96);
  near(run({ ...winter, raw_extraction: read }, {}, { energy }).current, 1271.96);
  assert.deepEqual(run(winter, { annual_kwh: 5000 }, { energy }).notes, ["estimated_year"]);
});

test("électricité : puissance et option manquantes, demandées puis estimées si la personne ne sait pas", () => {
  const page1 = { ...elec, option_type: null, raw_extraction: { contract: {}, consumption: {} } };
  assert.deepEqual(run(page1, {}, { energy }).questions, ["power_kva", "option"]);
  assert.deepEqual(run({ ...page1, option_type: "base" }, {}, { energy }).questions, ["power_kva"]);
  const v = run(page1, { power_kva: "unknown", option: "unknown" }, { energy });
  assert.equal(v.status, "well_placed");
  assert.deepEqual(v.notes, ["estimated_power", "estimated_option"]);
  assert.deepEqual(powerFor(page1, readFacts({ power_kva: "unknown", option: "unknown" })), { kva: 6, option: "base", guessed: ["estimated_power", "estimated_option"] });
  assert.deepEqual(powerFor(page1, readFacts({})), { kva: null, option: null, guessed: [] });
  assert.deepEqual(powerFor(elec, readFacts({ power_kva: 9, option: "heures_creuses" })), { kva: 9, option: "hp_hc", guessed: [] }, "la correction prime");
  assert.deepEqual(powerFor({ ...elec, option_type: "autre" }, readFacts({})), { kva: 6, option: "base", guessed: ["estimated_option"] }, "Tempo : comparé en base");
  const split = { contract: { power_kva: 7 }, consumption: { energy_hp_kwh: 10, energy_hc_kwh: 5 } };
  assert.deepEqual(powerFor({ ...elec, option_type: null, raw_extraction: split }, readFacts({})), { kva: 6, option: "hp_hc", guessed: [] });
});

test("heures creuses : répartition lue, sinon 40 % en creuses et on le dit", () => {
  const hc = [row("Alpiq", "Option HC", 15.85, 0, { option: "hp_hc", kwh_base: null, kwh_hp: 0.21, kwh_hc: 0.16 })];
  const b = { ...elec, option_type: "heures_creuses", energy_kwh: 4000, total_amount_incl_tax: 1300 };
  const guess = run(b, {}, { energy: hc });
  near(guess.best?.annual_price, 950.2);
  assert.deepEqual(guess.notes, ["estimated_split"]);
  const read = run({ ...b, raw_extraction: { contract: { power_kva: 6 }, consumption: { energy_hp_kwh: 1000, energy_hc_kwh: 3000 } } }, {}, { energy: hc });
  near(read.best?.annual_price, 880.2);
  assert.deepEqual(read.notes, []);
  assert.equal(countable(guess), false);
  assert.equal(countable(read), true);
});

test("énergie : total, consommation ou période absents, jamais devinés", () => {
  assert.deepEqual(run({ ...elec, total_amount_incl_tax: null }, {}, { energy }).questions, ["total"]);
  assert.deepEqual(run({ ...elec, energy_kwh: null }, {}, { energy }).questions, ["energy_kwh"]);
  for (const period of [{ period_start: null }, { period_start: "2026-12-02" }, { period_start: "2026-11-21" }]) {
    assert.deepEqual(run({ ...elec, ...period }, {}, { energy }).questions, ["period"], JSON.stringify(period));
  }
  const v = run({ ...elec, period_start: null, energy_kwh: 640, total_amount_incl_tax: 158 }, { span: 2 }, { energy });
  near(v.current, 948);
  assert.deepEqual(v.notes, ["estimated_year"]);
});

test("énergie : un index lu comme une consommation est signalé, pas utilisé", () => {
  const index = { ...elec, energy_kwh: 23_456, total_amount_incl_tax: 158 };
  const v = run(index, {}, { energy });
  assert.deepEqual([v.questions, v.doubts], [["confirm"], ["amount_ttc", "energy_kwh"]]);
  assert.notEqual(run(index, { confirmed: ["amount_ttc", "energy_kwh"] }, { energy }).status, "question");
});

test("échéancier d'énergie : il faut une vraie facture", () => {
  const plan = { ...elec, total_amount_incl_tax: 1032, energy_kwh: null, raw_extraction: { document_type: "echeancier" } };
  assert.deepEqual([run(plan).status, run(plan).reason], ["blocked", "schedule"]);
  assert.equal(run({ ...plan, category: "gaz" }).reason, "schedule");
});

// ───────────── Gaz ─────────────

const gas = [["Octopus Energy", 360.84, 0.15961, "fixe"], ["TotalEnergies", 360.84, 0.1644, "indexé"], ["ilek", 438.36, 0.1735, "fixe"]]
  .map(([provider, sub, kwh, type]): GasOffer => ({ provider: provider as string, offer: "Gaz " + provider, min_kwh: 4000, max_kwh: null,
    sub_year: sub as number, kwh_price: kwh as number, price_type: type as string, url: "https://example.org/gaz", checked_at: "2026-12-23" }));
const gasFixed = { cuisson: 125.16, chauffage: 308.04 };
const gasBill = { category: "gaz", provider_raw_name: "Engie", plan_name: "Gaz Passerelle", energy_kwh: 11_000, total_amount_incl_tax: 2210, ...year, raw_extraction: {} };

test("gaz : facture annuelle comparée aux grilles du jour", () => {
  const v = run(gasBill, {}, { gas, gasFixed });
  assert.equal(v.status, "overpaying");
  assert.equal(v.best?.name, "Octopus Energy");
  assert.equal(v.best?.annual_price, 2116.55);
  assert.equal(v.gap, 93.45);
  assert.equal(v.highest, 2346.86);
  assert.equal(v.count, 3);
  assert.deepEqual(v.known, { annual_kwh: 11_000 });
});

test("gaz : une facture d'hiver n'est jamais multipliée", () => {
  const winter = { ...gasBill, ...twoMonths, energy_kwh: 3000, total_amount_incl_tax: 540 };
  assert.deepEqual(run(winter, {}, { gas, gasFixed }).questions, ["gas_use"]);
  const v = run(winter, { annual_kwh: 10_000 }, { gas, gasFixed });
  near(v.current, 1936.44);
  assert.deepEqual([v.status, v.gap, v.best, v.highest], ["well_placed", 0, undefined, 2173.36]);
  assert.deepEqual(v.notes, ["estimated_year"]);
  const read = run({ ...winter, raw_extraction: { consumption: { annual_kwh: 10_000 } } }, {}, { gas, gasFixed });
  assert.deepEqual([read.current, read.notes], [v.current, []]);
});

test("gaz : des m³ lus comme des kWh sont signalés", () => {
  assert.deepEqual(run({ ...gasBill, energy_kwh: 1000, total_amount_incl_tax: 1200 }, {}, { gas, gasFixed }).doubts, ["amount_ttc", "energy_kwh"]);
});

// ───────────── Engagement ─────────────

test("engagé : l'économie possible et la date, sans la compter", () => {
  const market = [offer("A", "Essentiel", 10)];
  const v = run({ ...mobile, engagement_end_date: "2027-06-30" }, {}, { data: 50, market });
  assert.deepEqual([v.status, v.gap, v.engaged_until], ["overpaying", 120, "2027-06-30"]);
  assert.equal(countable(v), false);
  assert.equal(run({ ...mobile, engagement_end_date: "2026-12-23" }, {}, { data: 50, market }).engaged_until, "2026-12-23", "dernier jour compris");
  assert.equal(run({ ...mobile, engagement_end_date: "2026-12-22" }, {}, { data: 50, market }).engaged_until, undefined);
});

// ───────────── Moyennes ─────────────

const insurers = ["Direct Assurance", "Leocare"].map((name) => ({ name, url: "https://example.org", label: null, monthly_price: null, highlight: false }));

test("assurances : un repère, jamais une économie comptée", () => {
  const reference = { value: 67.14, source: "Assurland 2025" };
  const auto = { category: "assurance_auto", provider_raw_name: "MAAF", subscription_monthly: 74, raw_extraction: {} };
  const v = run(auto, {}, { reference, insurers });
  assert.deepEqual([v.status, v.current, v.average, v.gap, v.source], ["above_average", 888, 805.68, 82.32, "Assurland 2025"]);
  assert.equal(v.insurer?.name, "Leocare");
  assert.equal(v.best, undefined);
  assert.equal(countable(v), false);
  assert.deepEqual([run({ ...auto, subscription_monthly: 67 }, {}, { reference }).status], ["average"]);
  const low = run({ ...auto, subscription_monthly: 50 }, {}, { reference });
  assert.deepEqual([low.status, low.gap], ["below_average", 205.68]);
  // Prime annuelle, sans prix mensuel écrit.
  assert.equal(run({ ...auto, subscription_monthly: null, total_amount_incl_tax: 540, ...year }, {}, { reference }).current, 540);
  assert.deepEqual(run({ ...auto, subscription_monthly: null, total_amount_incl_tax: 540 }, {}, { reference }).questions, ["monthly_price"]);
  assert.equal(run(auto).reason, "no_offer");
});

test("l'assureur conseillé n'est jamais celui de la facture", () => {
  const auto = { category: "assurance_auto", subscription_monthly: 74 }, reference = { value: 67.14, source: "Assurland 2025" };
  const own = run({ ...auto, provider_raw_name: "LEOCARE SAS" }, {}, { reference, insurers });
  assert.equal(own.insurer?.name, "Direct Assurance");
  assert.equal(run({ ...auto, provider_raw_name: "Leocare" }, {}, { reference, insurers: insurers.slice(1) }).insurer, undefined);
});

test("mutuelle : moyenne par personne couverte", () => {
  const health = { category: "assurance_sante", subscription_monthly: 138, raw_extraction: {} };
  const reference = { value: 50.52, source: "INSEE" };
  assert.deepEqual(run(health, {}, { reference }).questions, ["persons"]);
  const v = run(health, {}, { reference, persons: 2 });
  assert.deepEqual([v.status, v.average, v.gap], ["above_average", 1212.48, 443.52]);
  assert.equal(v.known.persons, 2);
});

test("banque : le relevé doit dire quelle durée il couvre", () => {
  const bank = { category: "banque", total_amount_incl_tax: 212, raw_extraction: {} };
  const reference = { value: 191.9, source: "Panorabanques 2026" };
  assert.deepEqual(run(bank, {}, { reference }).questions, ["period"]);
  const v = run(bank, { span: 12 }, { reference });
  assert.deepEqual([v.status, v.current, v.gap, v.notes], ["average", 212, 20.1, []]);
  const month = run({ ...bank, total_amount_incl_tax: 25 }, { span: 1 }, { reference });
  assert.deepEqual([month.status, month.current, month.notes], ["above_average", 300, ["estimated_year"]]);
  assert.equal(run({ ...bank, ...year }, {}, { reference }).status, "average");
});

test("eau : prix au m³ du département, à volume égal", () => {
  const water = { category: "eau", total_amount_incl_tax: 560, water_m3: 118, ...year, raw_extraction: {} };
  const reference = { value: 4.69, source: "SISPEA" };
  const v = run(water, {}, { reference });
  assert.deepEqual([v.status, v.current, v.average, v.gap], ["average", 560, 553.42, 6.58]);
  assert.equal(v.known.water_m3, 118);
  assert.deepEqual(run({ ...water, water_m3: null }, {}, { reference }).questions, ["water_m3"]);
  assert.deepEqual(run({ ...water, water_m3: 1250 }, {}, { reference }).doubts, ["amount_ttc", "water_m3"], "index lu comme un volume");
});

// ───────────── Blocages et doutes ─────────────

test("sorties claires quand rien n'est comparable", () => {
  assert.equal(run({ ...mobile, raw_extraction: { partial: true } }).reason, "partial");
  assert.equal(run({ ...mobile, currency: "USD" }).reason, "currency");
  assert.equal(run({ category: "autre" }).reason, "category");
  assert.equal(run({ category: "energie_duale", total_amount_incl_tax: 310 }).reason, "dual");
  const stale = run(mobile, {}, { data: 50, market: [offer("A", "Essentiel", 5, { checked_at: "2026-12-01" })] });
  assert.deepEqual([stale.status, stale.reason, stale.current], ["blocked", "no_offer", 240]);
});

test("montant douteux : on montre ce qui a été lu, puis on calcule", () => {
  const market = [offer("A", "Essentiel", 10)];
  const blurry = { ...mobile, total_amount_incl_tax: 20, confidence_amount: 0.4 };
  const v = run(blurry, {}, { data: 50, market });
  assert.deepEqual([v.status, v.questions, v.doubts], ["question", ["confirm"], ["amount_ttc"]]);
  assert.equal(run(blurry, { confirmed: ["amount_ttc"] }, { data: 50, market }).status, "overpaying");
  // Un doute sans effet sur le calcul ne pose pas de question, une valeur absente se demande.
  const conflict = (name: string) => ({ ...mobile, raw_extraction: { scan: { conflicts: [name] } } });
  assert.equal(run(conflict("credit_due"), {}, { data: 50, market }).status, "overpaying");
  assert.deepEqual(run({ ...conflict("subscription_monthly"), subscription_monthly: null }, {}, { data: 50, market }).questions, ["monthly_price"]);
});

test("facture ancienne, vide ou abîmée : une question ou une sortie, jamais une erreur", () => {
  const categories = ["telecom_mobile", "telecom_internet", "electricite", "gaz", "energie_duale", "assurance_auto", "assurance_habitation",
    "assurance_sante", "banque", "eau", "autre", "inconnue"];
  for (const category of categories) {
    for (const raw_extraction of [undefined, null, {}, "texte", { contract: null, consumption: null, line_items: null, scan: null }]) {
      const v = run({ category, raw_extraction }, "abîmé" as unknown as object);
      assert.ok(v.status === "question" ? v.questions!.length > 0 : v.status === "blocked" && !!v.reason, `${category} ${JSON.stringify(v)}`);
    }
  }
});

test("une page ajoutée répond à la place d'une réponse approximative", () => {
  // « Je ne sais pas », puis la puissance et l'option lues sur la nouvelle page.
  const read = { category: "electricite", option_type: "heures_creuses", raw_extraction: { contract: { power_kva: 9 } } } as Parameters<typeof powerFor>[0];
  assert.deepEqual(powerFor(read, readFacts({ power_kva: "unknown", option: "unknown" })), { kva: 9, option: "hp_hc", guessed: [] });
  assert.deepEqual(powerFor(read, readFacts({ power_kva: 6, option: "base" })), { kva: 6, option: "base", guessed: [] }, "une valeur donnée reste prioritaire");
  // Puissance mal lue (42) : on la demande, et « je ne sais pas » suffit à avancer.
  const wrong = { category: "electricite", option_type: "autre", raw_extraction: { contract: { power_kva: 42 } } } as typeof read;
  assert.equal(powerFor(wrong, readFacts({})).kva, null);
  assert.deepEqual(powerFor(wrong, readFacts({ power_kva: "unknown" })), { kva: 6, option: "base", guessed: ["estimated_power", "estimated_option"] });
  const line = { category: "telecom_internet", provider_raw_name: "Free", plan_name: "Freebox", subscription_monthly: 40, raw_extraction: { contract: { technology: "fibre" } } };
  const v = run(line, { box_tech: "unknown", tv: false }, { market: [box("A", "Box", 25), box("B", "Box 4G", 15, { tech: "4g" })] });
  assert.deepEqual([v.best?.name, v.notes], ["A", []]);
  // Usage choisi au doigt, puis consommation annuelle écrite ; une correction reste prioritaire.
  const gas = { category: "gaz", provider_raw_name: "Engie", total_amount_incl_tax: 300, energy_kwh: 1500, period_start: "2026-10-01", period_end: "2026-12-01",
    raw_extraction: { consumption: { annual_kwh: 11240 } } };
  const src = { gas: [], gasFixed: { cuisson: 152, chauffage: 361 } };
  assert.equal(run(gas, { annual_kwh: 10000 }, src).known.annual_kwh, 11240);
  assert.equal(run(gas, { annual_kwh: 10000, confirmed: ["annual_kwh"] }, src).known.annual_kwh, 10000);
  // Durée choisie faute de dates, puis dates lues.
  const bank = { category: "banque", total_amount_incl_tax: 20, period_start: "2026-11-01", period_end: "2026-12-01" };
  assert.equal(run(bank, { span: 12 }, { reference: { value: 191.9, source: "x" } }).current, 243.33);
  assert.equal(run({ ...bank, period_end: null }, { span: 12 }, { reference: { value: 191.9, source: "x" } }).current, 20);
});
