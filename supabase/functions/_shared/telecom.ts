// Corrections propres aux factures télécom, pures et testables :
// prix réellement payé après remises, volume du forfait (pas la consommation),
// box internet rangée par erreur en forfait mobile.

export interface Line { label: string; amount: number | null }

const DISCOUNT = /(remise|r[ée]duction|avantage|promo|offert|geste commercial|free family)/i;
const ONE_OFF = /\b(ponctuel(?:le)?|exceptionnel(?:le)?|geste commercial|frais (?:de |d.)?(?:mise en service|activation|raccordement)|carte sim|uniquement ce mois)\b/i;
const TEMPORARY = /\b(promo(?:tion(?:nelle)?)?|temporaire|pendant|jusqu.au|premiers? mois|\d+\s*(?:mois|ans?))\b/i;

/**
 * Prix mensuel réellement payé pour l'abonnement : si une ligne d'abonnement égale
 * `subscription` est accompagnée de remises (montants négatifs), on les déduit.
 * Ex. « Forfait Free 5G+ 19,99 » + « Remise abonné Freebox -10 » → 9,99.
 */
export function netMonthly(subscription: number | null, lines: Line[]): number | null {
  if (subscription == null) return null;
  const hasGross = lines.some((l) => l.amount != null && Math.abs(l.amount - subscription) < 0.011);
  let discounts = 0;
  for (const { label, amount } of lines) {
    if (amount == null || !DISCOUNT.test(label) || ONE_OFF.test(label)) continue;
    // Sans durée restante fiable, ne pas multiplier un tarif temporaire
    // par douze. Une réduction sans signe moins reste ambiguë.
    if (amount > 0 && !/^(?:remise|r[ée]duction|avantage|promo)/i.test(label.trim())) continue;
    if (TEMPORARY.test(label) || amount > 0) return null;
    discounts += amount;
  }
  // Le forfait est peut-être déjà net. Un montant ambigu ne justifie pas un changement.
  if (discounts && !hasGross) return null;
  const net = Math.round((subscription + discounts) * 100) / 100;
  return net > 0 ? net : null;
}

/** Volume écrit dans le nom du forfait (« Forfait Sosh 40 Go » → 40), sinon null. */
export function volumeFromPlanName(plan: string | null | undefined): number | null {
  const m = String(plan ?? "").match(/(\d{1,4}(?:[.,]\d+)?)\s*(Go|GB)\b/i);
  if (!m) return null;
  const v = Number(m[1].replace(",", "."));
  return v > 0 && v <= 5000 ? v : null;
}

const BOX = /(freebox|livebox|bbox|sfr\s*box|\bbox\b|fibre|ftth|adsl|vdsl|ligne fixe|t[ée]l[ée]phonie fixe|internet \+ t[ée]l[ée]|d[ée]codeur)/i;

/**
 * Indices d'une facture de box internet. Les lignes de remise sont ignorées :
 * « Remise abonné Freebox » figure aussi sur une facture mobile Free.
 */
export function looksLikeBox(texts: (string | null | undefined)[]): boolean {
  return texts.some((t) => t != null && !DISCOUNT.test(t) && BOX.test(t));
}
