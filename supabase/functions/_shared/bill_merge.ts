// Les numéros de facture servent uniquement à détecter deux documents pendant
// la lecture. Ni ces identifiants ni les images ne sont ajoutés au résultat.
import type { Bill } from "../extract-bill/index.ts";
import { type Batch, BillInputError, rejectMultipleBills, sumReadings } from "./bill_pages.ts";

export interface Reading {
  bill: Bill;
  invoiceNumber: string | null;
}

type Evidence = Record<string, number[]>;
type Scan = {
  page_count: number;
  page_numbers: number[];
  batch_count: number;
  sources: Evidence;
  conflicts: string[];
};

function key(text?: string | null) {
  return (text ?? "").normalize("NFD").toLowerCase().replace(/[^a-z0-9]/g, "");
}

function useful(b: Bill) {
  const c = b.consumption;
  return b.billing.total_amount_incl_tax != null || b.contract.subscription_monthly != null ||
    b.line_items.length > 0 || c.energy_kwh != null || c.energy_hp_kwh != null || c.energy_hc_kwh != null ||
    c.data_go != null || c.data_unlimited || c.water_m3 != null;
}

function checkIdentity(parts: Batch<Reading>[]) {
  const numbers = new Set(parts.map(p => key(p.value.invoiceNumber)).filter(Boolean));
  if (numbers.size > 1) rejectMultipleBills({ multiple_bills: true });
  const summaries = parts.map(p => p.value.bill).filter(b => b.billing.total_amount_incl_tax != null);
  const contracts = new Set(summaries.map(b => key(b.customer.contract_number)).filter(Boolean));
  if (contracts.size > 1) rejectMultipleBills({ multiple_bills: true });
  const names = summaries.map(b => key(b.provider.name)).filter(Boolean);
  for (const name of names.slice(1)) {
    if (!name.includes(names[0]) && !names[0].includes(name)) rejectMultipleBills({ multiple_bills: true });
  }
}

/** Fusion déterministe. Une somme TTC ou une remise répétée n'est jamais
 * additionnée entre deux lots. Les sources sont celles du lot, pas une
 * prétendue localisation exacte au sein d'une paire d'images. */
export function mergeReadings(parts: Batch<Reading>[], pageCount: number, pdf: boolean): Bill & { scan?: Scan } {
  checkIdentity(parts);
  const primary = parts.find(p => p.value.bill.billing.total_amount_incl_tax != null) ??
    parts.find(p => useful(p.value.bill));
  if (!primary) {
    throw new BillInputError("Aucun montant ni consommation trouvé. Sélectionne les pages du récapitulatif et du détail.", 422);
  }
  const b = structuredClone(primary.value.bill);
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
  b.provider.raw_name ??= b.provider.name;
  if (parts.some(p => useful(p.value.bill) && p.value.bill.billing.currency !== b.billing.currency)) {
    conflicts.add("currency");
  }
  b.billing.total_amount_incl_tax = field("amount_ttc", x => x.billing.total_amount_incl_tax);
  for (const name of ["period_start", "period_end", "total_amount_excl_tax", "vat_amount", "issue_date", "due_date"] as const) {
    const v = field(name, x => x.billing[name], name === "period_start" || name === "period_end");
    Object.assign(b.billing, { [name]: v });
  }
  b.amounts.credit_due = field("credit_due", x => x.amounts.credit_due);
  if (conflicts.has("credit_due")) b.amounts.credit_due = null;
  b.contract.plan_name = field("plan_name", x => x.contract.plan_name, false);
  b.contract.subscription_monthly = field("subscription_monthly", x => x.contract.subscription_monthly);
  b.contract.engagement_end_date = field("engagement_end_date", x => x.contract.engagement_end_date);
  b.contract.option_type = field("option_type", x => x.contract.option_type);
  b.contract.power_kva = field("power_kva", x => x.contract.power_kva);
  b.contract.insured_persons = field("insured_persons", x => x.contract.insured_persons);
  const c = b.consumption;
  c.energy_kwh = field("energy_kwh", x => x.consumption.energy_kwh);
  c.unit_price_kwh = field("unit_price_kwh", x => x.consumption.unit_price_kwh, false);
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

  const seen = new Set<string>();
  b.line_items = [];
  for (const { value: { bill }, numbers } of parts) {
    const local: string[] = [];
    for (const line of bill.line_items.slice(0, 12)) {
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
    "power_kva", "energy_kwh", "energy_hp_kwh", "energy_hc_kwh", "option_type",
    "data_go", "plan_name", "engagement_end_date", "line_items"];
  const used = new Set(important.flatMap(k => sources[k] ?? []));
  const contributors = parts.filter(p => p.numbers.some(n => used.has(n)) || p.value.bill.consumption.data_unlimited);
  const contracts = contributors.map(p => p.value.bill.customer.contract_number).filter((n): n is string => !!key(n));
  if (new Set(contracts.map(key)).size > 1) conflicts.add("contract_number");
  else if (contracts.length) b.customer.contract_number = contracts[0];
  const providers = contributors.map(p => key(p.value.bill.provider.name)).filter(Boolean);
  if (providers.some(name => !providers[0].includes(name) && !name.includes(providers[0]))) conflicts.add("provider");
  for (const { value: { bill } } of contributors) {
    b.confidence.overall = Math.min(b.confidence.overall, bill.confidence.overall);
  }
  return {
    ...b,
    scan: {
      page_count: pageCount, page_numbers: parts.flatMap(p => p.numbers), batch_count: parts.length,
      sources, conflicts: [...conflicts],
    },
  };
}
