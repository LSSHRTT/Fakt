// Les numéros de facture servent uniquement à reconnaître un même document.
// Ni ces numéros ni les images ne sont ajoutés au résultat : seule une empreinte courte est gardée.
import type { Bill } from "../extract-bill/index.ts";
import { energyFromLines, settleTotal, tidyName } from "./bill_arith.ts";
import { readFacts } from "./facts.ts";
import { type Batch, BillInputError, MAX_PAGES, rejectMultipleBills, type Source, sumReadings } from "./bill_pages.ts";

export interface Reading {
  bill: Bill;
  invoiceNumber: string | null;
  /** Lecture précédente, déjà fusionnée : toutes ses lignes comptent. */
  merged?: boolean;
}

type Evidence = Record<string, number[]>;
export type Scan = {
  page_count: number;
  page_numbers: number[];
  batch_count: number;
  sources: Evidence;
  conflicts: string[];
  /** Champs vérifiés par le calcul : un ancien doute sur eux tombe. */
  checked?: string[];
  source?: Source;
  /** Nombre d'ajouts de pages après le premier scan. */
  additions?: number;
};
/** `invoice_key` : empreinte du numéro de facture, pour reconnaître une page ajoutée plus tard. */
export type ScannedBill = Bill & { scan?: Scan; invoice_key?: string };

function key(text?: string | null) {
  return (text ?? "").normalize("NFD").toLowerCase().replace(/[^a-z0-9]/g, "");
}

export function invoiceKey(number?: string | null): string | undefined {
  const id = key(number);
  if (!id) return undefined;
  // FNV-1a, 32 bits : assez pour comparer deux pages, trop court pour retrouver le numéro.
  let hash = 0x811c9dc5;
  for (const c of id) hash = Math.imul(hash ^ c.charCodeAt(0), 0x01000193) >>> 0;
  return hash.toString(16).padStart(8, "0");
}

const keyOf = (p: Batch<Reading>) => invoiceKey(p.value.invoiceNumber) ?? (p.value.bill as ScannedBill).invoice_key;

/** Le même numéro de facture lu partout : un numéro client ou de compteur différent n'est pas une autre facture. */
function sameInvoice(parts: Batch<Reading>[]) {
  const first = parts.length ? keyOf(parts[0]) : undefined;
  return first != null && parts.every((p) => keyOf(p) === first);
}

/** Ce que cette lecture dit de la consommation, pour la vérifier par le calcul. */
const evidence = ({ consumption: c, line_items }: Bill) => ({
  lines: c.energy_lines ?? [], subtotals: c.energy_lines_total == null ? [] : [c.energy_lines_total],
  items: line_items.map((l) => l.amount), taxed: c.taxed_kwh ?? null, printed: c.energy_kwh,
});

/** Nombre de jours de `from` à `to`, deux dates AAAA-MM-JJ. */
const shift = (to: string, from: string) => (Date.parse(to) - Date.parse(from)) / 86_400_000;

const METERED = ["electricite", "gaz"];

/** Les lignes de consommation et le total lu se contredisent toujours. */
export const energyDoubt = (b: Bill) => METERED.includes(b.category) && energyFromLines([evidence(b)]).doubt;

function useful(b: Bill) {
  const c = b.consumption;
  return b.billing.total_amount_incl_tax != null || b.contract.subscription_monthly != null ||
    b.line_items.length > 0 || c.energy_kwh != null || c.energy_hp_kwh != null || c.energy_hc_kwh != null ||
    !!c.energy_lines?.length || c.taxed_kwh != null ||
    c.data_go != null || c.data_unlimited || c.water_m3 != null;
}

const FAMILIES = [
  ["edf", "electricitedefrance"], ["engie", "gdfsuez"], ["totalenergies", "totaldirectenergie", "directenergie"], ["orange", "sosh"],
  ["sfr", "red"], ["bouygues", "bbox", "byou", "betyou"], ["free", "iliad"], ["boursobank", "boursorama"],
  ["nrj", "eitelecom", "euroinformation", "creditmutuel", "cic"], ["laposte"], ["directassurance", "avanssur", "axa"],
];

/** Même marque, son nom légal, ou le gestionnaire du réseau cité au bas de la page. */
function related(a: string, b: string) {
  return [a, b].some((name) => !name || /^(?:enedis|grdf)/.test(name)) || a.includes(b) || b.includes(a) ||
    FAMILIES.some((names) => [a, b].every((name) => names.some((n) => name.startsWith(n))));
}

function checkIdentity(parts: Batch<Reading>[], alike: (a: string, b: string) => boolean) {
  const numbers = new Set(parts.map(p => key(p.value.invoiceNumber)).filter(Boolean));
  if (numbers.size > 1) rejectMultipleBills({ multiple_bills: true });
  const totals = parts.filter(p => p.value.bill.billing.total_amount_incl_tax != null);
  const summaries = totals.map(p => p.value.bill);
  const contracts = new Set(summaries.map(b => key(b.customer.contract_number)).filter(Boolean));
  if (contracts.size > 1 && !sameInvoice(totals)) rejectMultipleBills({ multiple_bills: true });
  const names = summaries.map(b => key(b.provider.name)).filter(Boolean);
  if (names.some((name) => !alike(names[0], name))) rejectMultipleBills({ multiple_bills: true });
}

/** Fusion déterministe. Une somme TTC ou une remise répétée n'est jamais
 * additionnée entre deux lots. Les sources sont celles du lot, pas une
 * prétendue localisation exacte au sein d'une paire d'images. */
export function mergeReadings(parts: Batch<Reading>[], pageCount: number, pdf: boolean, source?: Source): ScannedBill {
  // Sans origine : ancienne app, comparaison stricte des noms comme avant.
  const alike = source ? related : (a: string, b: string) => a.includes(b) || b.includes(a);
  checkIdentity(parts, alike);
  // Une facture déjà lue reste la base : une page ajoutée la complète, elle ne la remplace pas.
  const priced = parts.find(p => p.value.bill.billing.total_amount_incl_tax != null);
  const primary = parts.find(p => p.value.merged) ?? priced ??
    parts.find(p => useful(p.value.bill));
  if (!primary) {
    throw new BillInputError("Aucun montant ni consommation trouvé. Sélectionne les pages du récapitulatif et du détail.", 422,
      "Je n’ai trouvé ni montant ni consommation. Prends la page du total et celle du détail.");
  }
  const b: ScannedBill = structuredClone(primary.value.bill);
  const invoice = keyOf(primary) ?? parts.map(keyOf).find(Boolean);
  if (invoice) b.invoice_key = invoice;
  if (b.billing.total_amount_incl_tax == null && priced) b.confidence.total_amount = priced.value.bill.confidence.total_amount;
  const ordered = [primary, ...parts.filter(p => p !== primary)];
  const sources: Evidence = {};
  const conflicts = new Set<string>();
  const record = (name: string, pages: number[]) => {
    sources[name] = [...new Set([...(sources[name] ?? []), ...pages])].sort((a, b) => a - b);
  };
  // Le récapitulatif est prioritaire. En cas de valeurs incompatibles, garder
  // la première comme repère et suspendre toute promesse d'économie.
  function field<T>(name: string, get: (bill: Bill) => T, strict = true): T {
    let found = get(b);
    for (const { numbers, value } of ordered) {
      const current = get(value.bill);
      if (current == null || current === "") continue;
      if (found == null || found === "") found = current;
      if (current === found) record(name, numbers);
      else if (strict) {
        conflicts.add(name);
        record(name, numbers);
      }
    }
    return found;
  }
  const category = ordered.find(p => p.value.bill.category !== "autre")?.value.bill.category;
  if (category) b.category = category;
  if (parts.some(({ value: { bill } }) => useful(bill) && bill.category !== "autre" && bill.category !== b.category)) {
    conflicts.add("category");
  }
  b.provider.name = field("provider", x => x.provider.name, false);
  b.provider = { name: tidyName(b.provider.name), raw_name: tidyName(b.provider.raw_name ?? b.provider.name) };
  if (parts.some(p => useful(p.value.bill) && p.value.bill.billing.currency !== b.billing.currency)) {
    conflicts.add("currency");
  }
  const checked: string[] = [];
  const settled = settleTotal(ordered.map(({ value: { bill: { billing: x, amounts } } }) => ({
    incl: x.total_amount_incl_tax, excl: x.total_amount_excl_tax, vat: x.vat_amount, paid: x.already_paid ?? null, credit: amounts.credit_due,
  })));
  b.billing.total_amount_incl_tax = field("amount_ttc", x => x.billing.total_amount_incl_tax);
  for (const name of ["period_start", "period_end", "total_amount_excl_tax", "vat_amount", "issue_date", "due_date"] as const) {
    const v = field(name, x => x.billing[name], name === "period_start" || name === "period_end");
    Object.assign(b.billing, { [name]: v });
  }
  // Tranches de prix, taxes, paiements : des dates comprises dans la période du récapitulatif ne la contredisent pas.
  const { period_start: from, period_end: to } = primary.value.bill.billing;
  if (from && to && primary.value.bill.billing.total_amount_incl_tax != null && shift(to, from) >= 28) {
    const others = ordered.map((p) => p.value.bill.billing);
    if (others.every((x) => !x.period_start || shift(from, x.period_start) <= 3)) conflicts.delete("period_start");
    if (others.every((x) => !x.period_end || shift(x.period_end, to) <= 3)) conflicts.delete("period_end");
  }
  b.billing.already_paid = field("already_paid", x => x.billing.already_paid ?? null, false);
  if (settled.proven) {
    checked.push("amount_ttc");
    conflicts.delete("amount_ttc");
    if (Math.abs(settled.total! - b.billing.total_amount_incl_tax!) > 0.02) {
      // Une ligne lue de travers : le hors taxes suivait le même décalage, et la note de l'IA cite le mauvais montant.
      b.billing.total_amount_incl_tax = settled.total;
      if (b.billing.vat_amount != null) b.billing.total_amount_excl_tax = Math.round((settled.total! - b.billing.vat_amount) * 100) / 100;
      b.extraction_notes = null;
    }
  }
  b.amounts.credit_due = field("credit_due", x => x.amounts.credit_due);
  if (conflicts.has("credit_due")) b.amounts.credit_due = null;
  b.contract.plan_name = field("plan_name", x => x.contract.plan_name, false);
  b.contract.subscription_monthly = field("subscription_monthly", x => x.contract.subscription_monthly);
  b.contract.engagement_end_date = field("engagement_end_date", x => x.contract.engagement_end_date);
  b.contract.option_type = field("option_type", x => x.contract.option_type);
  b.contract.power_kva = field("power_kva", x => x.contract.power_kva);
  b.contract.insured_persons = field("insured_persons", x => x.contract.insured_persons);
  b.contract.technology = field("technology", x => x.contract.technology, false);
  const tv = parts.map(p => p.value.bill.contract.tv_included);
  b.contract.tv_included = tv.includes(true) ? true : tv.includes(false) ? false : null;
  const c = b.consumption;
  c.energy_kwh = field("energy_kwh", x => x.consumption.energy_kwh);
  c.unit_price_kwh = field("unit_price_kwh", x => x.consumption.unit_price_kwh, false);
  c.annual_kwh = field("annual_kwh", x => x.consumption.annual_kwh, false);
  c.water_m3 = field("water_m3", x => x.consumption.water_m3);
  c.data_go = field("data_go", x => x.consumption.data_go);
  c.data_used_go = field("data_used_go", x => x.consumption.data_used_go, false);
  c.data_unlimited = parts.some(p => p.value.bill.consumption.data_unlimited);
  if (c.data_unlimited && c.data_go != null) conflicts.add("data_go");

  // Ne pas confondre un rappel et une tranche supplémentaire : une addition
  // entre lots n'est retenue que si le total imprimé la confirme.
  const readings = (name: "energy_hp_kwh" | "energy_hc_kwh") => {
    const entries = parts.filter(p => p.value.bill.consumption[name] != null);
    for (const p of entries) record(name, p.numbers);
    return entries.map(p => p.value.bill.consumption[name]!);
  };
  const hp = readings("energy_hp_kwh"), hc = readings("energy_hc_kwh");
  const sumHp = sumReadings(hp), sumHc = sumReadings(hc);
  if (sumHp != null && sumHc != null && c.energy_kwh != null && Math.abs(sumHp + sumHc - c.energy_kwh) <= .01) {
    c.energy_hp_kwh = sumHp;
    c.energy_hc_kwh = sumHc;
  } else {
    c.energy_hp_kwh = hp[0] ?? null;
    c.energy_hc_kwh = hc[0] ?? null;
    if (new Set(hp).size > 1 || new Set(hc).size > 1) {
      conflicts.add("energy_kwh");
      c.energy_hp_kwh = c.energy_hc_kwh = null;
    }
  }
  if (c.energy_kwh == null && c.energy_hp_kwh != null && c.energy_hc_kwh != null) {
    record("energy_kwh", [...sources.energy_hp_kwh, ...sources.energy_hc_kwh]);
  }
  // L'IA recopie les lignes, le code les additionne. Un total que rien ne confirme ne passe pas devant.
  c.energy_lines_total = field("energy_lines_total", x => x.consumption.energy_lines_total ?? null, false);
  c.taxed_kwh = field("taxed_kwh", x => x.consumption.taxed_kwh ?? null, false);
  if (METERED.includes(b.category)) {
    const read = energyFromLines(parts.map((p) => evidence(p.value.bill)));
    c.energy_lines = read.lines;
    if (read.doubt) {
      conflicts.add("energy_kwh");
      c.energy_hp_kwh = c.energy_hc_kwh = null;
    } else if (read.kwh != null && (read.proven || c.energy_kwh == null || Math.abs(read.kwh - c.energy_kwh) <= 1)) {
      c.energy_kwh = read.kwh;
      if (read.lines.length) [c.energy_hp_kwh, c.energy_hc_kwh] = [read.hp, read.hc];
      sources.energy_kwh = parts.filter(({ value: { bill: { consumption: x } } }) => read.lines.length ? x.energy_lines?.length : x.taxed_kwh != null).flatMap((p) => p.numbers).sort((a, b) => a - b);
      if (read.proven) {
        checked.push("energy_kwh");
        conflicts.delete("energy_kwh");
      }
    }
  }

  const seen = new Set<string>();
  b.line_items = [];
  for (const { value: { bill, merged }, numbers } of parts) {
    const local: string[] = [];
    for (const line of merged ? bill.line_items : bill.line_items.slice(0, 12)) {
      const id = key(line.label) + ":" + line.amount;
      if (seen.has(id)) continue;
      b.line_items.push(line);
      local.push(id);
      record("line_items", numbers);
    }
    // Conserver deux lignes réelles identiques d'un même relevé.
    for (const id of local) seen.add(id);
  }
  if (!pdf) return b;
  // Un récapitulatif net ne doit pas masquer une consommation peu lisible
  // ou le détail d'un autre contrat. Écarter les annexes sans données utiles.
  const important = ["amount_ttc", "period_start", "period_end", "subscription_monthly",
    "power_kva", "energy_kwh", "energy_hp_kwh", "energy_hc_kwh", "option_type", "technology", "annual_kwh",
    "data_go", "plan_name", "engagement_end_date", "line_items"];
  const used = new Set(important.flatMap(k => sources[k] ?? []));
  const contributors = parts.filter(p => p.numbers.some(n => used.has(n)) || p.value.bill.consumption.data_unlimited);
  const contracts = contributors.map(p => p.value.bill.customer.contract_number).filter((n): n is string => !!key(n));
  if (new Set(contracts.map(key)).size > 1 && !sameInvoice(contributors)) conflicts.add("contract_number");
  else if (contracts.length) b.customer.contract_number = contracts[0];
  const providers = contributors.map(p => key(p.value.bill.provider.name)).filter(Boolean);
  if (providers.some(name => !alike(providers[0], name))) conflicts.add("provider");
  for (const { value: { bill } } of contributors) {
    b.confidence.overall = Math.min(b.confidence.overall, bill.confidence.overall);
  }
  return {
    ...b,
    scan: {
      page_count: pageCount, page_numbers: parts.flatMap(p => p.numbers), batch_count: parts.length,
      sources, conflicts: [...conflicts], ...(checked.length ? { checked } : {}), ...(source ? { source } : {}),
    },
  };
}

// ───────────── Ajout de pages à une facture déjà lue ─────────────

const MAX_ADDITIONS = 3;
const refuse = (message: string) => new BillInputError(message, 422);

/** Numéros des pages ajoutées, à la suite des précédentes. */
export function nextPages(previous: ScannedBill, count: number): number[] {
  const { page_count, page_numbers, additions = 0 } = previous.scan ?? { page_count: 1, page_numbers: [1] };
  if (additions >= MAX_ADDITIONS) throw refuse("Tu as déjà ajouté 3 fois des pages à cette facture. Réponds à la question ou corrige ce qui a été lu.");
  if (page_numbers.length + count > MAX_PAGES) throw refuse(`Une facture est limitée à ${MAX_PAGES} pages.`);
  return Array.from({ length: count }, (_, i) => page_count + 1 + i);
}

function content(b: Bill) {
  // Un champ vide ou absent d'une ancienne lecture n'est pas une nouveauté.
  return JSON.stringify([b.billing, b.amounts, b.contract, b.consumption, b.line_items],
    (_, v) => v == null || v === false || (Array.isArray(v) && !v.length) ? undefined : v);
}

/** Ce qu'un échéancier apprend encore quand la vraie facture arrive : le contrat, pas les mensualités. */
function contractOnly(plan: Bill): Bill {
  const b = structuredClone(plan);
  for (const section of [b.billing, b.consumption] as Record<string, unknown>[]) {
    for (const name of Object.keys(section)) if (name !== "currency" && name !== "annual_kwh") section[name] = null;
  }
  b.contract.subscription_monthly = b.amounts.credit_due = null;
  delete (b as ScannedBill).invoice_key;
  return { ...b, document_type: "facture", line_items: [] };
}

/**
 * Fusionne la lecture gardée avec les pages ajoutées. La première lecture reste prioritaire,
 * une valeur différente devient un doute à vérifier, une page d'une autre facture est refusée.
 * Seule exception : une vraie facture ajoutée à un échéancier prend sa place.
 */
export function addPages(previous: ScannedBill, added: Batch<Reading>[]): Bill & { scan: Scan } {
  const { scan: before, ...bill } = previous;
  for (const { value: { bill: page } } of added) {
    const contract = key(page.customer.contract_number);
    if (!related(key(previous.provider.name), key(page.provider.name)) &&
      (!contract || contract !== key(previous.customer.contract_number))) {
      throw refuse(`Cette page vient d’une facture ${page.provider.name}, pas ${previous.provider.name}. Ajoute seulement une page de la même facture.`);
    }
    // Box et mobile, électricité et gaz : le prix de l'un ne complète pas l'autre.
    const kinds = [page.category, previous.category];
    if (page.category !== previous.category && !kinds.includes("autre") && !kinds.includes("energie_duale")) {
      throw refuse("Cette page ne parle pas du même contrat. Ajoute seulement une page de la même facture.");
    }
  }
  const pages = before?.page_numbers ?? [1];
  const count = Math.max(before?.page_count ?? 1, ...added.flatMap((p) => p.numbers));
  const source = before ? before.source ?? "pdf" : "photo";
  const real = bill.document_type === "echeancier" && added.some((p) => p.value.bill.document_type === "facture" && useful(p.value.bill));
  const prior = { numbers: pages, value: { bill: real ? contractOnly(bill) : bill, invoiceNumber: null, merged: true } };
  const { scan, ...merged } = mergeReadings([prior, ...added], count, true, source);
  if (previous.provider.name) merged.provider = previous.provider;
  const old = (before?.conflicts ?? []).filter((name) => !scan!.checked?.includes(name));
  const conflicts = [...new Set([...(real ? [] : old), ...scan!.conflicts])];
  if (content(merged) === content(bill) && conflicts.length === (before?.conflicts.length ?? 0)) {
    throw refuse("Je n’ai rien trouvé de nouveau sur cette page. Prends la page du détail en entier, bien à plat.");
  }
  // Une valeur déjà connue garde les pages où elle avait été lue.
  for (const [name, own] of real ? [] : Object.entries(before?.sources ?? {})) {
    const extra = (scan!.sources[name] ?? []).filter((n) => !pages.includes(n));
    scan!.sources[name] = [...own, ...extra];
  }
  return {
    ...merged,
    scan: { ...scan!, conflicts, batch_count: (before?.batch_count ?? 1) + added.length, additions: (before?.additions ?? 0) + 1 },
  };
}

// ───────────── Colonnes de `bills` ─────────────

export function billColumns(bill: ScannedBill) {
  return {
    schema_version: bill.schema_version,
    category: bill.category,
    provider_raw_name: bill.provider.raw_name ?? bill.provider.name,
    currency: bill.billing.currency,
    total_amount_incl_tax: bill.billing.total_amount_incl_tax,
    total_amount_excl_tax: bill.billing.total_amount_excl_tax,
    vat_amount: bill.billing.vat_amount,
    issue_date: bill.billing.issue_date,
    due_date: bill.billing.due_date,
    period_start: bill.billing.period_start,
    period_end: bill.billing.period_end,
    plan_name: bill.contract.plan_name,
    subscription_monthly: bill.contract.subscription_monthly,
    engagement_end_date: bill.contract.engagement_end_date,
    option_type: bill.contract.option_type,
    energy_kwh: bill.consumption.energy_kwh,
    data_go: bill.consumption.data_go,
    unit_price_kwh: bill.consumption.unit_price_kwh,
    water_m3: bill.consumption.water_m3,
    data_unlimited: bill.consumption.data_unlimited ?? false,
  };
}

/** Colonnes à réécrire après un ajout. Une valeur que la personne a changée, choisie ou vérifiée reste la sienne. */
export function updatedColumns(row: Record<string, unknown>, previous: ScannedBill, merged: ScannedBill): Record<string, unknown> {
  const read = billColumns(previous) as Record<string, unknown>;
  const same = (a: unknown, b: unknown) =>
    typeof a === "number" && typeof b === "number" ? Math.abs(a - b) < 0.01 : (a ?? null) === (b ?? null);
  const { confirmed } = readFacts(row.user_facts);
  return Object.fromEntries(Object.entries(billColumns(merged)).filter(([name]) =>
    same(row[name], read[name]) && !(row[name] != null && confirmed.includes(name === "total_amount_incl_tax" ? "amount_ttc" : name)) && !(row.data_set_by_user === true && name.startsWith("data_"))));
}
