// Le verdict d'une facture : ce que la personne paie sur 12 mois, face à la meilleure offre
// équivalente ou, à défaut de prix publics, à une moyenne. Quand un fait manque, la question
// à poser ; quand rien n'est comparable, la raison. L'app écrit les phrases.
// Logique pure, testée (verdict.test.ts).
import { normalizeLineItems } from "./bill_normalize.ts";
import { gasProfile, type OfferOut } from "./comparison.ts";
import { isEnergyDoubt, openDoubts, type UserFacts } from "./facts.ts";
import type { GasOffer, MarketOffer, UserData } from "./offers.ts";
import {
  type Bill, boxFacts, boxQuotes, catalogueBox, cents, DAY, electricityQuotes, gasQuotes, mobileQuotes, ownContract, positive, type Quote, rank, sameBrand,
} from "./quotes.ts";
import { type EnergyOfferRow, HC_SHARE, nearestKva, ONLINE_INSURERS, pickInsurer } from "./search.ts";
import { netMonthlyDetail } from "./telecom.ts";

export type QuestionId =
  | "confirm" | "monthly_price" | "total" | "period" | "data_volume" | "persons" | "box_price" | "box_tech" | "box_tv"
  | "power_kva" | "option" | "energy_kwh" | "gas_use" | "water_m3";
export type BlockedReason = "partial" | "currency" | "category" | "dual" | "schedule" | "small_bill" | "no_offer";
export type Note =
  | "temporary_discount" | "check_fibre" | "estimated_year" | "estimated_use" | "estimated_power" | "estimated_option" | "estimated_split";

/** Montants en euros TTC sur 12 mois. */
export interface Verdict {
  status: "overpaying" | "well_placed" | "above_average" | "average" | "below_average" | "question" | "blocked";
  current?: number;
  /** Écart avec la meilleure offre ou la moyenne, jamais négatif : `status` dit le sens. */
  gap?: number;
  best?: Quote;
  /** Bornes de l'échelle : offres équivalentes la moins chère et la plus chère. */
  lowest?: number;
  highest?: number;
  count?: number;
  average?: number;
  source?: string;
  insurer?: OfferOut;
  engaged_until?: string;
  questions?: QuestionId[];
  /** Champs lus avec un doute, à vérifier (question « confirm »). */
  doubts?: string[];
  reason?: BlockedReason;
  notes: Note[];
  /** Faits retenus pour le calcul, lus ou donnés par la personne. */
  known: Record<string, unknown>;
}

export interface Sources {
  data: UserData;
  persons: number | null;
  market: MarketOffer[];
  energy: EnergyOfferRow[];
  gas: GasOffer[];
  /** Abonnement gaz repère de la CRE, en € par an et par profil. */
  gasFixed: { cuisson: number; chauffage: number } | null;
  /** Moyenne : € par mois (assurances, par personne pour la mutuelle), € par an (banque), € par m³ (eau). */
  reference: { value: number; source: string } | null;
  insurers: OfferOut[];
}

/** Moins de 3 € d'écart par mois : ça ne vaut pas un changement. */
const TOLERANCE = 36;
const MONTH = 365 / 12;
/** Ramène à 12 mois. Une facture annuelle va d'un relevé à l'autre, à quelques jours près : son total est le prix d'un an. */
const perYear = (days: number) => days >= 360 && days <= 370 ? 1 : 365 / days;

type Details = Omit<Verdict, "status" | "notes" | "known">;
const verdict = (status: Verdict["status"], known: Record<string, unknown>, rest: Details = {}, notes: Note[] = []): Verdict =>
  ({ status, ...rest, notes, known });
const ask = (questions: QuestionId[], known: Record<string, unknown> = {}, doubts?: string[]) =>
  verdict("question", known, { questions, ...(doubts?.length ? { doubts } : {}) });
const blocked = (reason: BlockedReason, current?: number, known: Record<string, unknown> = {}) =>
  verdict("blocked", known, { reason, ...(current != null ? { current } : {}) });

/** Jours couverts d'après les dates lues. Une période absente, inversée, de moins de 28 jours ou de plus de 13 mois est mal lue : null. */
function datedDays(b: Bill): number | null {
  const start = Date.parse(b.period_start ?? ""), end = Date.parse(b.period_end ?? "");
  // « Du 1er au 30 juin » : le dernier jour est compris. « Du 1er juin au 1er juillet » : non.
  const whole = new Date(start).getUTCDate() === new Date(end + DAY).getUTCDate();
  const days = (end - start) / DAY + (whole ? 1 : 0);
  return days >= 28 && days <= 400 ? days : null;
}

/** Durée couverte en jours, d'après les dates lues, sinon la réponse de la personne. */
function coveredDays(b: Bill, facts: UserFacts): number | null {
  return datedDays(b) ?? (facts.span ? facts.span * MONTH : null);
}

function compare(current: number, quotes: Quote[], known: Record<string, unknown>, notes: Note[]): Verdict {
  const ranked = rank(quotes);
  if (!ranked.length) return blocked("no_offer", current, known);
  const gap = cents(current - ranked[0].annual_price);
  const scale = { current, lowest: ranked[0].annual_price, highest: ranked[ranked.length - 1].annual_price, count: ranked.length };
  // Déjà au prix de la meilleure offre, ou en dessous.
  if (gap < 1) return verdict("well_placed", known, { ...scale, gap: 0 }, notes);
  return verdict(gap >= TOLERANCE ? "overpaying" : "well_placed", known, { ...scale, gap, best: ranked[0] }, notes);
}

function average(current: number, reference: number, known: Record<string, unknown>, src: Sources, notes: Note[], insurer?: OfferOut | null): Verdict {
  const mean = cents(reference), diff = cents(current - mean);
  return verdict(diff >= TOLERANCE ? "above_average" : diff <= -TOLERANCE ? "below_average" : "average", known, {
    current, average: mean, gap: Math.abs(diff), source: src.reference!.source, ...(insurer ? { insurer } : {}),
  }, notes);
}

// ───────────── Mobile et box ─────────────

function monthlyPrice(b: Bill, facts: UserFacts): { price: number | null; later: number | null } {
  const sub = b.subscription_monthly;
  if (!positive(sub)) return { price: null, later: null };
  // Prix tapé par la personne : pris tel quel. Un prix seulement vérifié garde ses remises.
  if (facts.confirmed.includes("monthly_price")) return { price: sub, later: null };
  const total = positive(b.total_amount_incl_tax) ? b.total_amount_incl_tax : null;
  const { net, later } = netMonthlyDetail(sub, normalizeLineItems(b.raw_extraction?.line_items), total);
  // Le mois a coûté moins que le prix lu : une remise nous échappe.
  const days = (Date.parse(b.period_end ?? "") - Date.parse(b.period_start ?? "")) / DAY;
  if (net != null && total != null && days >= 27 && days <= 32 && net > total + 0.01) return { price: null, later: null };
  return { price: net, later };
}

function mobile(b: Bill, facts: UserFacts, src: Sources, now: number): Verdict {
  const { price, later } = monthlyPrice(b, facts);
  const known = { ...(price != null ? { price } : {}), ...(later != null ? { price_later: later } : {}), ...(src.data != null ? { data: src.data } : {}) };
  const missing: QuestionId[] = [];
  if (price == null) missing.push("monthly_price");
  if (src.data == null) missing.push("data_volume");
  if (missing.length) return ask(missing, known);
  const market = src.market.filter((o) => !ownContract(b, o.provider, o.name, o.promo_months != null));
  return compare(cents(price! * 12), mobileQuotes(b, src.data, market, now), known, later != null ? ["temporary_discount"] : []);
}

function internet(b: Bill, facts: UserFacts, src: Sources, now: number): Verdict {
  const read = boxFacts(b, src.market);
  // Box et mobile sur la même facture : seule la part de la box se compare.
  const { price, later } = facts.box_monthly != null ? { price: facts.box_monthly, later: null }
    : read.grouped ? { price: null, later: null } : monthlyPrice(b, facts);
  // « Je ne sais pas » cède la place à ce qu'une page ajoutée dit ensuite.
  const tech = facts.box_tech && facts.box_tech !== "unknown" ? facts.box_tech : read.tech ?? facts.box_tech;
  const tv = facts.tv ?? read.tv;
  const speed = read.speed || catalogueBox(b, src.market)?.speed_mbps;
  const known = {
    ...(price != null ? { price } : {}), ...(later != null ? { price_later: later } : {}),
    ...(tech != null && tech !== "unknown" ? { tech } : {}), ...(tv != null ? { tv } : {}), ...(speed ? { speed_mbps: speed } : {}),
  };
  const missing: QuestionId[] = [];
  if (price == null) missing.push(read.grouped ? "box_price" : "monthly_price");
  if (tech == null) missing.push("box_tech");
  if (tv == null) missing.push("box_tv");
  if (missing.length) return ask(missing, known);
  const techs = tech === "unknown" ? null : tech === "4g5g" ? ["4g", "5g"] : [tech!];
  const notes: Note[] = [...(later != null ? ["temporary_discount" as const] : []), ...(techs == null ? ["check_fibre" as const] : [])];
  const market = src.market.filter((o) => !ownContract(b, o.provider, o.name, o.promo_months != null));
  return compare(cents(price! * 12), boxQuotes(b, { techs, tv: tv!, speed: read.speed }, market, now), known, notes);
}

// ───────────── Énergie ─────────────

/**
 * Puissance et option à comparer : la valeur donnée par la personne, sinon celle de la facture.
 * « Je ne sais pas » : 6 kVA et Base, les plus courants. `guessed` dit ce qui a été supposé.
 */
export function powerFor(b: Bill, facts: UserFacts): { kva: number | null; option: "base" | "hp_hc" | null; guessed: Note[] } {
  const contract = b.raw_extraction?.contract, used = b.raw_extraction?.consumption;
  const guessed: Note[] = [];
  let kva = typeof facts.power_kva === "number" ? facts.power_kva : null;
  if (kva == null && positive(contract?.power_kva) && contract.power_kva <= 36) kva = contract.power_kva;
  if (kva == null && facts.power_kva === "unknown") {
    kva = 6;
    guessed.push("estimated_power");
  }
  const split = positive(used?.energy_hp_kwh) && positive(used?.energy_hc_kwh) ? "heures_creuses" : null;
  let option = facts.option === "unknown" ? null : facts.option ?? null;
  if (option == null) {
    const read = b.option_type ?? contract?.option_type ?? split;
    if (read === "base" || read === "heures_creuses") option = read;
    else if (read != null || facts.option === "unknown") {
      option = "base";
      guessed.push("estimated_option");
    }
  }
  return { kva: kva == null ? null : nearestKva(kva), option: option == null ? null : option === "base" ? "base" : "hp_hc", guessed };
}

/** Un montant ou une consommation mal lus (index de compteur, m³ de gaz) donnent un prix du kWh absurde. */
function plausible(gas: boolean, total: number, kwh: number, months: number): boolean {
  const [low, high, fee] = gas ? [0.04, 0.35, 40] : [0.07, 0.6, 60];
  return total >= low * kwh && total <= high * kwh + fee * months;
}

function energy(b: Bill, facts: UserFacts, src: Sources, now: number): Verdict {
  const gas = b.category === "gaz";
  const total = b.total_amount_incl_tax, kwh = b.energy_kwh;
  if (!positive(kwh) && b.raw_extraction?.document_type === "echeancier") return blocked("schedule");
  const used = b.raw_extraction?.consumption;
  const written = positive(used?.annual_kwh) && used.annual_kwh <= 200_000 ? used.annual_kwh : null;
  // Ce que la personne a tapé, sinon ce que la facture écrit, sinon l'usage choisi au doigt.
  let annual = facts.annual_kwh ?? written ?? facts.gas_use ?? null;
  const days = coveredDays(b, facts);
  const power = gas ? null : powerFor(b, facts);
  const known: Record<string, unknown> = {
    ...(power?.kva != null ? { kva: power.kva } : {}), ...(power?.option != null ? { option: power.option } : {}),
    ...(annual != null ? { annual_kwh: annual } : {}),
  };
  const missing: QuestionId[] = [];
  if (!positive(total)) missing.push("total");
  if (!positive(kwh)) missing.push("energy_kwh");
  if (days == null) missing.push("period");
  if (power && power.kva == null) missing.push("power_kva");
  if (power && power.option == null) missing.push("option");
  // Le chauffage se concentre l'hiver : une facture de gaz courte ne se multiplie pas.
  if (gas && annual == null && days != null && days < 300) missing.push("gas_use");
  if (missing.length) return ask(missing, known);
  const months = days! / MONTH, short = days! < 300;
  const verify = (...names: string[]) => {
    const doubts = names.filter((name) => !facts.confirmed.includes(name));
    return doubts.length ? ask(["confirm"], known, doubts) : null;
  };
  let doubt = plausible(gas, total!, kwh!, months) ? null : verify("amount_ttc", "energy_kwh");
  if (doubt) return doubt;
  if (short && annual != null && annual < kwh!) {
    // Une année ne peut pas consommer moins que la facture.
    if ((doubt = verify("annual_kwh", "energy_kwh"))) return doubt;
    annual = kwh!;
  }
  // kWh qu'une facture de cette durée compterait au rythme moyen de l'année.
  const usual = annual != null ? annual * days! / 365 : kwh!;
  // Une facture d'été en compte bien moins : quelques euros d'écart y fausseraient l'année de centaines.
  if (short && usual > 1.5 * kwh!) return blocked("small_bill", undefined, known);
  const fee = monthlyFee(b, src, power, annual ?? kwh! * perYear(days!), usual > kwh!), tariff = kwhPrice(src, power);
  const unit = fee == null ? null : Math.max(0, (total! - fee * months) / kwh!);
  if (unit != null && tariff != null && (unit > 1.75 * tariff || unit < tariff / 2) && (doubt = verify("amount_ttc", "energy_kwh"))) return doubt;

  const notes: Note[] = [...(power?.guessed ?? [])];

  let current = total! * perYear(days!), yearly = kwh! * perYear(days!);
  if (gas && short && fee == null) return blocked("no_offer", undefined, known);
  if (short && annual != null && fee != null) {
    // L'abonnement ne suit pas la saison : seuls les kWh sont ramenés à l'année.
    current = 12 * fee + unit! * annual;
    yearly = annual;
    if (facts.annual_kwh != null) notes.push("estimated_year");
    else if (written == null) notes.push("estimated_use");
  } else if (short) notes.push("estimated_year");
  known.annual_kwh = Math.round(yearly);
  current = cents(current);

  if (gas) {
    const rows = src.gas.filter((r) => !ownContract(b, r.provider, r.offer));
    return compare(current, gasQuotes(b, yearly, rows, now), known, notes);
  }
  const hp = used?.energy_hp_kwh, hc = used?.energy_hc_kwh;
  const split = hp != null && hc != null && hp >= 0 && hc >= 0 && Math.abs(hp + hc - kwh!) <= Math.max(1, kwh! / 100);
  const share = split ? hc / (hp + hc) : HC_SHARE;
  if (power!.option === "hp_hc" && !split) notes.push("estimated_split");
  const use = { kva: power!.kva!, option: power!.option!, kwh: yearly, hp: yearly * (1 - share), hc: yearly * share };
  const rows = src.energy.filter((r) => !ownContract(b, r.provider, r.offer));
  return compare(current, electricityQuotes(b, use, rows, now), known, notes);
}

/**
 * Abonnement mensuel TTC : lu s'il est crédible, sinon le tarif de référence (réglementé ou CRE).
 * `light` : la facture compte peu de kWh pour sa durée. Un abonnement lu trop bas (hors taxes)
 * y gonflerait le prix du kWh, donc l'économie : on garde le plus haut des deux.
 */
function monthlyFee(b: Bill, src: Sources, power: ReturnType<typeof powerFor> | null, annual: number, light: boolean): number | null {
  const reference = power
    ? src.energy.find((r) => r.kva === power.kva && r.option === power.option && positive(r.trv_sub_month))?.trv_sub_month ?? null
    : src.gasFixed ? src.gasFixed[gasProfile(annual) as "cuisson" | "chauffage"] / 12 : null;
  const read = b.subscription_monthly;
  if (!positive(read)) return reference;
  if (reference == null) return read;
  // Un abonnement de deux mois ne passe pas pour un prix mensuel.
  if (read < 0.6 * reference || read > 1.6 * reference) return reference;
  return light ? Math.max(read, reference) : read;
}

/** Prix du kWh TTC de référence : tarif réglementé pour l'électricité, prix médian des grilles du jour pour le gaz. */
function kwhPrice(src: Sources, power: ReturnType<typeof powerFor> | null): number | null {
  if (!power) {
    const prices = src.gas.map((r) => r.kwh_price).filter(positive).sort((a, b) => a - b);
    return prices[prices.length >> 1] ?? null;
  }
  const row = src.energy.find((r) => r.kva === power.kva && r.option === power.option);
  if (power.option === "base") return row?.trv_kwh_base ?? null;
  return row?.trv_kwh_hp != null && row.trv_kwh_hc != null ? row.trv_kwh_hp * (1 - HC_SHARE) + row.trv_kwh_hc * HC_SHARE : null;
}

// ───────────── Moyennes : assurances, banque, eau ─────────────

function insurance(b: Bill, facts: UserFacts, src: Sources): Verdict {
  const health = b.category === "assurance_sante";
  const days = coveredDays(b, facts), total = b.total_amount_incl_tax;
  const current = positive(b.subscription_monthly) ? cents(b.subscription_monthly * 12)
    : positive(total) && days != null ? cents(total * perYear(days)) : null;
  const persons = health ? src.persons : 1;
  const known = { ...(current != null ? { price: cents(current / 12) } : {}), ...(health && persons ? { persons } : {}) };
  const missing: QuestionId[] = [];
  if (current == null) missing.push("monthly_price");
  if (!persons) missing.push("persons");
  if (missing.length) return ask(missing, known);
  if (!src.reference) return blocked("no_offer", current!, known);
  const preferred = ONLINE_INSURERS[b.category.replace("assurance_", "")] ?? [];
  const others = src.insurers.filter((o) => !sameBrand(b, o.name));
  return average(current!, src.reference.value * 12 * persons!, known, src, [], pickInsurer(others, preferred));
}

function bank(b: Bill, facts: UserFacts, src: Sources): Verdict {
  const total = b.total_amount_incl_tax, days = coveredDays(b, facts);
  if (!positive(total) && !positive(b.subscription_monthly)) return ask(["total"]);
  if (positive(total) && days == null) return ask(["period"]);
  const current = positive(total) ? cents(total * perYear(days!)) : cents(b.subscription_monthly! * 12);
  if (!src.reference) return blocked("no_offer", current);
  return average(current, src.reference.value, {}, src, !positive(total) || days! < 300 ? ["estimated_year"] : []);
}

function water(b: Bill, facts: UserFacts, src: Sources): Verdict {
  const total = b.total_amount_incl_tax, volume = b.water_m3, days = coveredDays(b, facts);
  const known = positive(volume) ? { water_m3: volume } : {};
  const missing: QuestionId[] = [];
  if (!positive(total)) missing.push("total");
  if (!positive(volume)) missing.push("water_m3");
  if (days == null) missing.push("period");
  if (missing.length) return ask(missing, known);
  const doubts = total! >= 0.8 * volume! && total! <= 15 * volume! + 150 ? []
    : ["amount_ttc", "water_m3"].filter((name) => !facts.confirmed.includes(name));
  if (doubts.length) return ask(["confirm"], known, doubts);
  const current = cents(total! * perYear(days!));
  if (!src.reference) return blocked("no_offer", current, known);
  return average(current, src.reference.value * volume! * perYear(days!), known, src, days! < 300 ? ["estimated_year"] : []);
}

// ───────────── Verdict ─────────────

/** Valeurs qui entrent dans le calcul de cette facture : un doute sur le reste ne pose pas de question. */
function checkable(b: Bill, src: Sources, facts: UserFacts): Record<string, unknown> {
  const contract = b.raw_extraction?.contract;
  const dates = datedDays(b) == null ? {} : { period_start: b.period_start, period_end: b.period_end };
  const always = { category: b.category, provider: true, contract_number: true };
  const total = b.total_amount_incl_tax;
  switch (b.category) {
    case "electricite": case "gaz":
      return {
        ...always, ...dates, amount_ttc: total, energy_kwh: b.energy_kwh, energy_hp_kwh: b.energy_kwh, energy_hc_kwh: b.energy_kwh,
        power_kva: typeof facts.power_kva === "number" ? null : contract?.power_kva,
        option_type: facts.option && facts.option !== "unknown" ? null : b.option_type,
        engagement_end_date: b.engagement_end_date,
      };
    case "banque": return { ...always, ...dates, amount_ttc: total };
    case "eau": return { ...always, ...dates, amount_ttc: total, water_m3: b.water_m3 };
    default: {
      const price = facts.box_monthly != null ? null : b.subscription_monthly;
      return {
        ...always, amount_ttc: price, subscription_monthly: price, data_go: b.category === "telecom_mobile" ? src.data : null,
        insured_persons: src.persons, engagement_end_date: b.engagement_end_date,
      };
    }
  }
}

function calculate(b: Bill, facts: UserFacts, src: Sources, now: number): Verdict {
  switch (b.category) {
    case "telecom_mobile": return mobile(b, facts, src, now);
    case "telecom_internet": return internet(b, facts, src, now);
    case "electricite": case "gaz": return energy(b, facts, src, now);
    case "assurance_auto": case "assurance_habitation": case "assurance_sante": return insurance(b, facts, src);
    case "banque": return bank(b, facts, src);
    case "eau": return water(b, facts, src);
    case "energie_duale": return blocked("dual");
    default: return blocked("category");
  }
}

export function buildVerdict(b: Bill, facts: UserFacts, src: Sources, now = Date.now()): Verdict {
  if (b.raw_extraction?.partial) return blocked("partial");
  if ((b.currency ?? "EUR").toUpperCase() !== "EUR") return blocked("currency");
  const v = calculate(b, facts, src, now);
  if (v.status === "blocked" && v.reason !== "no_offer") return v;
  const values = checkable(b, src, facts);
  const open = openDoubts(b, facts).filter((name) => values[name] != null);
  if (open.some(isEnergyDoubt)) {
    // Un calcul fait avec ces kWh ne vaut rien : le nombre se tape, il ne se confirme pas.
    const { annual_kwh: _, ...known } = v.known, others = open.filter((name) => !isEnergyDoubt(name));
    const rest = (v.questions ?? []).filter((q) => q !== "confirm" && q !== "energy_kwh");
    return ask([...(others.length ? ["confirm" as const] : []), "energy_kwh", ...rest], known, others);
  }
  const doubts = [...new Set([...open, ...(v.doubts ?? [])])];
  if (doubts.length) return ask(["confirm", ...(v.questions ?? []).filter((q) => q !== "confirm")], v.known, doubts);
  const end = b.engagement_end_date;
  return end && end >= new Date(now).toISOString().slice(0, 10) && v.status !== "question" ? { ...v, engaged_until: end } : v;
}

/** Économie sûre, à compter dans « À récupérer » : une vraie offre, tout de suite, sans fait supposé. */
export function countable(v: Verdict): boolean {
  return v.status === "overpaying" && v.best != null && v.engaged_until == null &&
    !v.notes.some((n) => n === "check_fibre" || n === "estimated_use" || n === "estimated_power" || n === "estimated_split");
}
