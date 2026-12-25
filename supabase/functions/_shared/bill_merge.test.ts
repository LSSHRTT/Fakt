import { test } from "node:test";
import assert from "node:assert/strict";
import { addPages, billColumns, energyDoubt, invoiceKey, mergeReadings, nextPages, type Reading, updatedColumns } from "./bill_merge.ts";
import { type Batch, BillInputError, reconcileEnergy } from "./bill_pages.ts";

function fragment(first: number, amount: number | null = null): Batch<Reading> {
  const bill: Reading["bill"] = {
    schema_version: "1.0", document_type: "facture", category: "electricite",
    provider: { name: null, raw_name: null },
    customer: { name: null, postal_code: null, contract_number: null },
    billing: { currency: "EUR", total_amount_incl_tax: amount, total_amount_excl_tax: null, vat_amount: null,
      issue_date: null, due_date: null, period_start: null, period_end: null },
    contract: { subscription_monthly: null, power_kva: null, plan_name: null, option_type: null,
      insured_persons: null, engagement_end_date: null, technology: null, tv_included: null },
    amounts: { credit_due: null }, extraction_notes: null,
    consumption: { energy_hp_kwh: null, energy_hc_kwh: null, energy_kwh: null, data_go: null,
      data_unlimited: false, data_used_go: null, unit_price_kwh: null, water_m3: null, annual_kwh: null },
    line_items: [], confidence: { overall: amount == null ? 0 : .95, total_amount: amount == null ? 0 : .96, provider: .8, period: .9 },
  };
  return { numbers: [first, first + 1], value: { bill, invoiceNumber: null } };
}

test("un montant sur le dernier lot complète le contrat et les kWh des autres pages", () => {
  const parts = [1, 3, 5, 7, 9, 11].map(n => fragment(n, n === 11 ? 920 : null));
  parts[0].value.bill.provider.name = "Exemple";
  parts[0].value.bill.contract.power_kva = 6;
  parts[2].value.bill.consumption.energy_kwh = 4200;
  parts[3].value.bill.amounts.credit_due = 70;
  const b = mergeReadings(parts, 12, true);
  assert.equal(b.billing.total_amount_incl_tax, 920);
  assert.equal(b.amounts.credit_due, 70);
  assert.equal(b.provider.name, "Exemple");
  assert.equal(b.confidence.total_amount, .96);
  assert.equal(b.consumption.energy_kwh, 4200);
  assert.deepEqual(b.scan?.sources.amount_ttc, [11, 12]);
  assert.deepEqual(b.scan?.sources.energy_kwh, [5, 6]);
  assert.deepEqual(b.scan?.sources.power_kva, [1, 2]);
  assert.equal(b.scan?.batch_count, 6);
  assert.deepEqual(b.scan?.conflicts, []);
});

test("une facture répétée garde un seul total, une seule remise et aucun numéro de facture brut", () => {
  const a = fragment(1, 100), b = fragment(3, 100);
  a.value.invoiceNumber = "TEST-001";
  b.value.invoiceNumber = "Test 001";
  a.value.bill.line_items = [{ label: "Réduction", amount: -5 }];
  b.value.bill.line_items = [{ label: "REDUCTION", amount: -5 }, { label: "Abonnement", amount: 105 }];
  const result = mergeReadings([a, b], 4, true);
  assert.equal(result.line_items.length, 2);
  assert.equal(result.billing.total_amount_incl_tax, 100);
  assert.equal(JSON.stringify(result).includes("TEST-001"), false);
  assert.deepEqual(result.scan?.conflicts, []);
  b.value.invoiceNumber = "TEST-002";
  assert.throws(() => mergeReadings([a, b], 4, true), { status: 422 });
});

test("deux récapitulatifs indépendants ne sont pas fusionnés", () => {
  const a = fragment(1, 200), b = fragment(3, 200);
  a.value.bill.customer.contract_number = "A123";
  b.value.bill.customer.contract_number = "B456";
  assert.throws(() => mergeReadings([a, b], 4, true), { status: 422 });
  assert.throws(() => mergeReadings([fragment(1), fragment(3)], 4, true), { status: 422 });
});

test("les sous-totaux HP/HC de plusieurs lots ne sont additionnés que si le total concorde", () => {
  const a = fragment(1, 100), b = fragment(3);
  Object.assign(a.value.bill.consumption, { energy_kwh: 300, energy_hp_kwh: 100, energy_hc_kwh: 50 });
  Object.assign(b.value.bill.consumption, { energy_hp_kwh: 90, energy_hc_kwh: 60 });
  const result = mergeReadings([a, b], 4, true);
  assert.equal(reconcileEnergy(result.category, result.consumption, false), false);
  assert.equal(result.consumption.energy_hp_kwh, 190);
  assert.equal(result.consumption.energy_hc_kwh, 110);
  assert.deepEqual(result.scan?.conflicts, []);
  a.value.bill.consumption.energy_kwh = 450;
  const conflict = mergeReadings([a, b], 4, true);
  assert.equal(conflict.consumption.energy_hp_kwh, null);
  assert.deepEqual(conflict.scan?.conflicts, ["energy_kwh"]);
});

test("une contradiction entre deux montants est visible, même quand les dates concordent", () => {
  const result = mergeReadings([fragment(1, 100), fragment(3, 120)], 4, true);
  assert.deepEqual(result.scan?.conflicts, ["amount_ttc"]);
  assert.deepEqual(result.scan?.sources.amount_ttc, [1, 2, 3, 4]);
  assert.equal(mergeReadings([fragment(1, 100)], 2, false).scan, undefined);
});

test("le détail sans TTC d'un autre contrat bloque la comparaison", () => {
  const a = fragment(1, 200), b = fragment(3);
  a.value.bill.customer.contract_number = "A123";
  b.value.bill.customer.contract_number = "B456";
  b.value.bill.consumption.energy_kwh = 1200;
  assert.deepEqual(mergeReadings([a, b], 4, true).scan?.conflicts, ["contract_number"]);
});

test("même numéro de facture : le numéro client lu sur une autre page n'est pas un doute", () => {
  const a = fragment(1, 156.1), b = fragment(3);
  a.value.bill.customer.contract_number = "000 555 111 222";
  b.value.bill.customer.contract_number = "12 345 678 901 234";
  b.value.bill.contract.power_kva = 6;
  a.value.invoiceNumber = "10 987 654 321";
  b.value.invoiceNumber = "10987654321";
  const result = mergeReadings([a, b], 4, true);
  assert.deepEqual([result.scan?.conflicts, result.customer.contract_number], [[], "000 555 111 222"]);
  // Le total répété sur les deux pages ne fait pas non plus deux factures.
  b.value.bill.billing.total_amount_incl_tax = 156.1;
  assert.deepEqual(mergeReadings([a, b], 4, true).scan?.conflicts, []);
  // Sans numéro sur l'une des pages, rien ne prouve que c'est la même facture.
  b.value.bill.billing.total_amount_incl_tax = null;
  b.value.invoiceNumber = null;
  assert.deepEqual(mergeReadings([a, b], 4, true).scan?.conflicts, ["contract_number"]);
});

test("page ajoutée plus tard : l'empreinte du numéro de facture suffit, le numéro n'est pas gardé", () => {
  const first = fragment(1, 156.1);
  first.numbers = [1];
  first.value.invoiceNumber = "10 987 654 321";
  first.value.bill.provider.name = "EDF";
  first.value.bill.customer.contract_number = "000 555 111 222";
  const before = mergeReadings([first], 1, false, "photo");
  assert.equal(before.invoice_key, invoiceKey("10987654321"));
  assert.match(before.invoice_key!, /^[0-9a-f]{8}$/);
  assert.equal(JSON.stringify(before).replace(/\s/g, "").includes("10987654321"), false);
  const detail = page(2, "EDF");
  detail.value.bill.contract.power_kva = 6;
  detail.value.bill.customer.contract_number = "12 345 678 901 234";
  detail.value.invoiceNumber = "10987654321";
  const result = addPages(before, [detail]);
  assert.deepEqual([result.scan.conflicts, result.customer.contract_number, result.invoice_key], [[], "000 555 111 222", before.invoice_key]);
  // Une autre facture du même fournisseur reste à confirmer.
  detail.value.invoiceNumber = "10 111 222 333";
  assert.deepEqual(addPages(before, [detail]).scan.conflicts, ["contract_number"]);
});

test("une vraie facture ajoutée à un échéancier ne garde pas l'empreinte de l'échéancier", () => {
  const plan = scanned();
  Object.assign(plan, { document_type: "echeancier", invoice_key: invoiceKey("ECH-1") });
  const real = page(2, "EDF");
  real.value.invoiceNumber = "FAC-2";
  Object.assign(real.value.bill.billing, { total_amount_incl_tax: 156.1 });
  assert.equal(addPages(plan, [real]).invoice_key, invoiceKey("FAC-2"));
});

test("une consommation peu sûre limite la confiance, une annexe vide est neutre", () => {
  const a = fragment(1, 200), b = fragment(3), appendix = fragment(5);
  b.value.bill.consumption.energy_kwh = 1200;
  b.value.bill.confidence.overall = .1;
  const result = mergeReadings([a, b, appendix], 6, true);
  assert.equal(result.confidence.overall, .1);
  assert.equal(result.confidence.total_amount, .96);
});

test("technologie, TV et consommation annuelle viennent de n'importe quelle page, sans créer de contradiction", () => {
  const a = fragment(1, 43), b = fragment(3);
  a.value.bill.contract.tv_included = false;
  Object.assign(b.value.bill.contract, { technology: "fibre", tv_included: true });
  b.value.bill.consumption.annual_kwh = 4200;
  const result = mergeReadings([a, b], 4, true);
  assert.deepEqual([result.contract.technology, result.contract.tv_included, result.consumption.annual_kwh], ["fibre", true, 4200]);
  assert.deepEqual(result.scan?.sources.technology, [3, 4]);
  b.value.bill.contract.technology = null;
  a.value.bill.contract.technology = "adsl";
  a.value.bill.consumption.annual_kwh = 4300;
  assert.deepEqual(mergeReadings([a, b], 4, true).scan?.conflicts, []);
});

// ───────────── Ajout de pages ─────────────

/** Première page déjà lue : total et kWh, sans la puissance. */
function scanned() {
  const { bill } = fragment(1, 158).value;
  Object.assign(bill.provider, { name: "EDF", raw_name: "EDF" });
  Object.assign(bill.billing, { period_start: "2026-10-01", period_end: "2026-12-01" });
  bill.consumption.energy_kwh = 640;
  bill.contract.option_type = "base";
  return bill as Parameters<typeof addPages>[0];
}
/** Page ajoutée : le détail, sans total. */
function page(n: number, provider: string | null = null) {
  const added = { ...fragment(n), numbers: [n] };
  added.value.bill.provider.name = provider;
  return added;
}

test("la puissance trouvée sur la page ajoutée complète la lecture sans changer le total", () => {
  const detail = page(2, "EDF");
  detail.value.bill.contract.power_kva = 6;
  const result = addPages(scanned(), [detail]);
  assert.equal(result.contract.power_kva, 6);
  assert.deepEqual([result.billing.total_amount_incl_tax, result.consumption.energy_kwh], [158, 640]);
  assert.deepEqual([result.scan.page_count, result.scan.page_numbers, result.scan.additions, result.scan.source], [2, [1, 2], 1, "photo"]);
  assert.deepEqual([result.scan.sources.power_kva, result.scan.sources.amount_ttc, result.scan.conflicts], [[2], [1], []]);
});

test("ajout à un PDF déjà lu : pages, preuves, contradictions et lignes d'origine sont gardées", () => {
  const before = scanned();
  before.line_items = Array.from({ length: 20 }, (_, i) => ({ label: `Ligne ${i}`, amount: i }));
  before.scan = { page_count: 8, page_numbers: [2, 5], batch_count: 1, sources: { amount_ttc: [2], energy_kwh: [5] }, conflicts: ["period_end"], additions: 1 };
  const [n] = nextPages(before, 1);
  assert.equal(n, 9);
  const detail = page(n);
  detail.value.bill.contract.power_kva = 9;
  detail.value.bill.line_items = [{ label: "LIGNE 3", amount: 3 }, { label: "Abonnement", amount: 15.5 }];
  const { scan, line_items } = addPages(before, [detail]);
  assert.equal(line_items.length, 21);
  assert.deepEqual([scan.page_count, scan.page_numbers, scan.batch_count, scan.additions, scan.source], [9, [2, 5, 9], 2, 2, "pdf"]);
  assert.deepEqual([scan.sources.amount_ttc, scan.sources.energy_kwh, scan.sources.power_kva], [[2], [5], [9]]);
  assert.deepEqual(scan.conflicts, ["period_end"]);
});

test("une valeur différente sur la page ajoutée se vérifie, la première lecture reste affichée", () => {
  const other = page(2, "EDF");
  other.value.bill.consumption.energy_kwh = 700;
  const result = addPages(scanned(), [other]);
  assert.equal(result.consumption.energy_kwh, 640);
  assert.deepEqual(result.scan.conflicts, ["energy_kwh"]);
});

test("une page d'une autre facture est refusée", () => {
  const phone = page(2, "Orange");
  phone.value.bill.category = "telecom_mobile";
  phone.value.bill.contract.plan_name = "Forfait 130 Go";
  assert.throws(() => addPages(scanned(), [phone]), (e) => e instanceof BillInputError && e.status === 422 && e.photo.includes("Orange"));
  // Son propre total et un autre contrat : une autre facture, même marque.
  const before = scanned(), second = page(2, "EDF");
  before.customer.contract_number = "A123";
  second.value.bill.customer.contract_number = "B456";
  second.value.bill.billing.total_amount_incl_tax = 90;
  assert.throws(() => addPages(before, [second]), { status: 422 });
});

test("une page d'un autre fournisseur est refusée, même pour le même type de facture", () => {
  const rival = page(2, "ENGIE");
  rival.value.bill.category = "electricite";
  Object.assign(rival.value.bill.contract, { power_kva: 12, subscription_monthly: 25 });
  assert.throws(() => addPages(scanned(), [rival]), (e) => e instanceof BillInputError && e.status === 422 && e.photo.includes("ENGIE") && e.photo.includes("EDF"));
  // Même numéro de contrat : la même facture, quel que soit le nom au bas de la page.
  const before = scanned();
  before.customer.contract_number = rival.value.bill.customer.contract_number = "A 123";
  assert.equal(addPages(before, [rival]).contract.power_kva, 12);
});

test("la première lecture reste la base, même si le total vient de la page ajoutée", () => {
  const before = scanned(), summary = page(2, "EDF");
  before.billing.total_amount_incl_tax = null;
  before.confidence.total_amount = 0;
  summary.value.bill.category = "electricite";
  Object.assign(summary.value.bill.billing, { total_amount_incl_tax: 158, period_start: "2026-01-01" });
  summary.value.bill.consumption.energy_kwh = 64;
  summary.value.bill.confidence.total_amount = .95;
  const result = addPages(before, [summary]);
  assert.deepEqual([result.billing.total_amount_incl_tax, result.billing.period_start, result.consumption.energy_kwh], [158, "2026-10-01", 640]);
  assert.deepEqual(result.scan.conflicts, ["period_start", "energy_kwh"]);
  assert.equal(result.confidence.total_amount, .95, "la confiance suit la page qui donne le total");
});

test("une page d'un autre type de contrat, même marque, ne remplit pas la facture", () => {
  for (const [kind, other, brand] of [["telecom_mobile", "telecom_internet", "Orange"], ["electricite", "gaz", "EDF"]] as const) {
    const before = scanned(), line = page(2, brand);
    Object.assign(before, { category: kind });
    before.provider.name = brand;
    before.billing.total_amount_incl_tax = null;
    line.value.bill.category = other;
    Object.assign(line.value.bill.billing, { total_amount_incl_tax: 42.99 });
    assert.throws(() => addPages(before, [line]), (e) => e instanceof BillInputError && e.status === 422 && /pas du même contrat/.test(e.photo), kind);
  }
  // Une facture électricité et gaz peut avoir une page pour chacun.
  const dual = scanned(), gas = page(2, "EDF");
  Object.assign(dual, { category: "energie_duale" });
  gas.value.bill.category = "gaz";
  gas.value.bill.contract.plan_name = "Gaz";
  assert.equal(addPages(dual, [gas]).category, "energie_duale");
});

test("le nom légal ou le gestionnaire de réseau au bas d'une page n'est pas une autre facture", () => {
  for (const name of ["Électricité de France", "Enedis", "edf particuliers", null]) {
    const detail = page(2, name);
    detail.value.bill.category = name === "Enedis" ? "autre" : "electricite";
    detail.value.bill.contract.power_kva = 6;
    const result = addPages(scanned(), [detail]);
    assert.deepEqual([result.contract.power_kva, result.provider.name, result.scan.conflicts], [6, "EDF", []], String(name));
  }
});

test("une page qui n'apporte rien est refusée, sans compter d'ajout", () => {
  for (const n of [2, 3]) {
    const same = page(n, "EDF");
    if (n === 3) same.value.bill.consumption.energy_kwh = 640;
    assert.throws(() => addPages(scanned(), [same]), (e) => e instanceof BillInputError && e.status === 422 && /rien trouvé de nouveau/.test(e.photo));
  }
});

test("au plus 3 ajouts et 12 pages par facture", () => {
  const before = scanned();
  assert.deepEqual(nextPages(before, 3), [2, 3, 4]);
  assert.deepEqual(nextPages(before, 11).length, 11);
  assert.throws(() => nextPages(before, 12), { status: 422 });
  before.scan = { page_count: 4, page_numbers: [1, 2, 3, 4], batch_count: 2, sources: {}, conflicts: [], additions: 2 };
  assert.deepEqual(nextPages(before, 8), [5, 6, 7, 8, 9, 10, 11, 12]);
  assert.throws(() => nextPages(before, 9), { status: 422 });
  before.scan.additions = 3;
  assert.throws(() => nextPages(before, 1), { status: 422 });
});

test("la vraie facture ajoutée à un échéancier devient la facture", () => {
  const plan = fragment(1).value.bill as Parameters<typeof addPages>[0];
  Object.assign(plan, { document_type: "echeancier" });
  plan.contract.subscription_monthly = 86;
  const real = { ...fragment(2, 1032), numbers: [2] };
  real.value.bill.consumption.energy_kwh = 4200;
  const result = addPages(plan, [real]);
  assert.deepEqual([result.document_type, result.billing.total_amount_incl_tax, result.consumption.energy_kwh], ["facture", 1032, 4200]);
});

test("échéancier avec total et dates : la vraie facture prend toute la place", () => {
  const plan = scanned(), real = { ...fragment(2, 158), numbers: [2] };
  Object.assign(plan, { document_type: "echeancier", line_items: [{ label: "Mensualité janvier", amount: 86 }] });
  Object.assign(plan.billing, { total_amount_incl_tax: 1032, period_start: "2026-01-01", period_end: "2026-12-31" });
  Object.assign(plan.contract, { subscription_monthly: 86, power_kva: 6 });
  Object.assign(plan.consumption, { energy_kwh: null, annual_kwh: 4200 });
  real.value.bill.provider.name = "EDF";
  Object.assign(real.value.bill.billing, { period_start: "2026-10-01", period_end: "2026-12-01" });
  real.value.bill.consumption.energy_kwh = 640;
  const result = addPages(plan, [real]);
  assert.deepEqual([result.document_type, result.billing.total_amount_incl_tax, result.billing.period_start, result.billing.period_end, result.consumption.energy_kwh],
    ["facture", 158, "2026-10-01", "2026-12-01", 640]);
  // La mensualité n'est pas un abonnement ; la puissance et l'année du même contrat servent encore.
  assert.deepEqual([result.contract.subscription_monthly, result.contract.power_kva, result.consumption.annual_kwh, result.scan.conflicts], [null, 6, 4200, []]);
  assert.equal(result.line_items.some((l) => l.label.startsWith("Mensualité")), false);
  assert.deepEqual([result.scan.page_count, result.scan.page_numbers, result.scan.additions], [2, [1, 2], 1]);
});

test("une page de plus sur un échéancier reste un échéancier", () => {
  const plan = scanned(), next = page(2, "EDF");
  Object.assign(plan, { document_type: "echeancier" });
  Object.assign(next.value.bill, { document_type: "echeancier", category: "electricite" });
  next.value.bill.contract.power_kva = 6;
  const result = addPages(plan, [next]);
  assert.deepEqual([result.document_type, result.billing.total_amount_incl_tax], ["echeancier", 158]);
});

test("une valeur vérifiée par la personne n'est pas réécrite par une page ajoutée", () => {
  const before = scanned(), after = structuredClone(before), row = { ...billColumns(before), user_facts: { confirmed: ["energy_kwh", "amount_ttc", "period_end"] } };
  after.billing.total_amount_incl_tax = 15.8;
  after.consumption.energy_kwh = 64;
  after.contract.plan_name = "Zen";
  const changed = updatedColumns({ ...row, period_end: null }, { ...before, billing: { ...before.billing, period_end: null } }, after);
  assert.equal("energy_kwh" in changed || "total_amount_incl_tax" in changed, false);
  assert.deepEqual([changed.plan_name, changed.period_end], ["Zen", "2026-12-01"], "le reste, et ce qui manquait, est complété");
});

test("une valeur choisie par la personne reste la sienne après un ajout", () => {
  const before = scanned(), detail = page(2, "EDF");
  before.billing.period_end = null;
  Object.assign(detail.value.bill.contract, { power_kva: 6, plan_name: "Tarif Bleu", subscription_monthly: 15.65 });
  detail.value.bill.billing.period_end = "2026-11-30";
  const after = addPages(before, [detail]);
  const row = { ...billColumns(before), total_amount_incl_tax: 160, category: "energie_duale", subscription_monthly: 14 };
  const changed = updatedColumns(row, before, after);
  assert.deepEqual([changed.plan_name, changed.period_end, changed.energy_kwh], ["Tarif Bleu", "2026-11-30", 640]);
  for (const name of ["total_amount_incl_tax", "category", "subscription_monthly"]) assert.equal(name in changed, false, name);
  // Arrondi de la base : ce n'est pas une correction.
  before.consumption.energy_kwh = 640.1234;
  assert.equal("energy_kwh" in updatedColumns({ ...billColumns(before), energy_kwh: 640.12 }, before, after), true);
  // Volume de données choisi dans l'app : jamais relu.
  const chosen = { ...billColumns(before), data_set_by_user: true };
  assert.equal("data_go" in updatedColumns(chosen, before, after), false);
  assert.equal("data_unlimited" in updatedColumns(chosen, before, after), false);
});

// Facture inventée de 5 pages, telle que le moteur l'a vraiment lue : un total de kWh inventé (9 044)
// et « Déjà réglé » pris pour le total TTC.
function detailed(): Batch<Reading>[] {
  const a = fragment(1, 2088.4), b = fragment(3, 1941.56), c = fragment(5);
  a.value.bill.provider = { name: "lumeo energie", raw_name: "lumeo energie" };
  Object.assign(a.value.bill.billing, { total_amount_excl_tax: 1941.55, vat_amount: 323.59, already_paid: null, period_start: "2025-12-05", period_end: "2026-12-06" });
  a.value.bill.amounts.credit_due = 146.85;
  a.value.bill.extraction_notes = "Le total TTC est de 2088,40 €.";
  a.value.bill.contract.option_type = "heures_creuses";
  Object.assign(a.value.bill.consumption, { energy_kwh: 9044, energy_lines_total: 1108.79, energy_lines: [
    { kind: "hc", kwh: 1012, price: .0752, amount: 76.1 }, { kind: "hp", kwh: 803, price: .1498, amount: 120.29 },
    { kind: "hc", kwh: 2586, price: .0739, amount: 191.11 }, { kind: "hp", kwh: 2215, price: .1475, amount: 326.71 },
    { kind: "hc", kwh: 1744, price: .0771, amount: 134.46 }, { kind: "hp", kwh: 1688, price: .1541, amount: 260.12 }] });
  Object.assign(b.value.bill.billing, { total_amount_excl_tax: 1617.97, vat_amount: 323.59, already_paid: 2088.4 });
  Object.assign(b.value.bill.consumption, { energy_kwh: 10048, taxed_kwh: 10048 });
  return [a, b, c];
}

test("facture à plusieurs périodes : kWh et total vérifiés par le calcul, sans rien demander", () => {
  const b = mergeReadings(detailed(), 5, true, "pdf");
  assert.deepEqual([b.consumption.energy_kwh, b.consumption.energy_hp_kwh, b.consumption.energy_hc_kwh], [10048, 4706, 5342]);
  assert.deepEqual([b.billing.total_amount_incl_tax, b.billing.total_amount_excl_tax], [1941.55, 1617.96]);
  assert.deepEqual(b.scan?.conflicts, []);
  assert.deepEqual([b.scan?.sources.energy_kwh, b.scan?.sources.amount_ttc], [[1, 2], [1, 2, 3, 4]]);
  assert.equal(b.extraction_notes, null, "la phrase de l'IA citait le mauvais total");
  assert.deepEqual([b.provider.name, b.provider.raw_name], ["Lumeo Energie", "Lumeo Energie"]);
  assert.equal(reconcileEnergy(b.category, b.consumption, false), false);
});

test("lignes et total contradictoires, sans preuve : le doute reste, sur PDF comme sur photo", () => {
  const [a] = detailed();
  Object.assign(a.value.bill.consumption, { energy_lines: a.value.bill.consumption.energy_lines.slice(0, 5) });
  const b = mergeReadings([structuredClone(a)], 1, true, "pdf");
  assert.deepEqual([b.scan?.conflicts, b.consumption.energy_hp_kwh], [["energy_kwh"], null]);
  assert.equal(energyDoubt(mergeReadings([structuredClone(a)], 1, false, "photo")), true);
  assert.equal(energyDoubt(mergeReadings(detailed(), 5, true, "pdf")), false);
});

test("sans total de kWh écrit : les lignes font la consommation, en Base comme en heures creuses", () => {
  const a = fragment(1, 329);
  Object.assign(a.value.bill.consumption, { energy_lines: [{ kind: "base", kwh: 700, price: .2, amount: 140 }, { kind: "base", kwh: 900, price: .21, amount: 189 }] });
  const b = mergeReadings([a], 2, true, "pdf");
  assert.deepEqual([b.consumption.energy_kwh, b.scan?.conflicts, b.scan?.sources.energy_kwh], [1600, [], [1, 2]]);
});

test("page des taxes ajoutée après coup : elle prouve la consommation et lève l'ancien doute", () => {
  const [a, tax] = detailed();
  Object.assign(a.value.bill.consumption, { energy_lines_total: null });
  const before = mergeReadings([a], 2, true, "photo");
  assert.deepEqual(before.scan?.conflicts, ["energy_kwh"]);
  const after = addPages(before, [{ ...tax, numbers: [3] }]);
  assert.deepEqual([after.consumption.energy_kwh, after.consumption.energy_hc_kwh, after.scan.conflicts], [10048, 5342, []]);
});

test("gaz sans ligne recopiée : consommation prise sur la ligne de l'accise, avec sa page", () => {
  const a = fragment(1, 533.95), b = fragment(3);
  a.value.bill.category = b.value.bill.category = "gaz";
  Object.assign(b.value.bill.consumption, { taxed_kwh: 4050, energy_lines: [] });
  const { consumption, scan } = mergeReadings([a, b], 4, true, "pdf");
  assert.deepEqual([consumption.energy_kwh, scan?.sources.energy_kwh, scan?.conflicts], [4050, [3, 4], []]);
});

test("dates d'un tableau ou des paiements : comprises dans la période du récapitulatif, elles ne font pas douter", () => {
  const set = (b: Batch<Reading>, start: string | null, end: string | null) => Object.assign(b.value.bill.billing, { period_start: start, period_end: end });
  const merged = (start: string | null, end: string | null) => {
    const parts = detailed();
    set(parts[1], start, end);
    const { billing, scan } = mergeReadings(parts, 5, true, "pdf");
    return [billing.period_start, billing.period_end, scan?.conflicts];
  };
  const kept = ["2025-12-05", "2026-12-06"];
  for (const [start, end] of [["2025-12-05", "2026-12-05"], ["2026-02-01", "2026-08-01"], [null, "2026-08-01"], ["2025-12-12", "2026-12-07"]]) {
    assert.deepEqual(merged(start, end), [...kept, []], `${start} ${end}`);
  }
  // Une période plus large ailleurs : le récapitulatif a peut-être été mal lu.
  assert.deepEqual(merged("2025-06-05", "2026-12-06"), [...kept, ["period_start"]]);
  assert.deepEqual(merged("2025-12-05", "2027-03-01"), [...kept, ["period_end"]]);
});
