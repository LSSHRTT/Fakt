// Liens partenaires Awin : le lien vers le site de la marque passe par le suivi Awin.
// Le classement n'en dépend JAMAIS (on ne touche qu'au lien, après le tri). Logique pure, testée.

export interface AffiliateProgram { provider: string; network: string; merchant_id: string; publisher_id: string; active: boolean }

/** Lien profond Awin documenté : cread.php?awinmid=…&awinaffid=…&ued=<adresse encodée>. */
export function awinLink(url: string, merchantId: string, publisherId: string): string {
  return `https://www.awin1.com/cread.php?awinmid=${encodeURIComponent(merchantId)}&awinaffid=${encodeURIComponent(publisherId)}&ued=${encodeURIComponent(url)}`;
}

const norm = (s: string) => s.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().replace(/[^a-z0-9]/g, "");

/** Remplace le lien des offres dont la marque a un programme actif ; marque ces offres `partner`. */
export function withAffiliate<T extends { name: string; url: string | null }>(offers: T[], programs: AffiliateProgram[]): (T & { partner: boolean })[] {
  const byName = new Map(programs.filter((p) => p.active && p.network === "awin").map((p) => [norm(p.provider), p]));
  return offers.map((o) => {
    const p = byName.get(norm(o.name));
    if (!p || !o.url || o.url.includes("awin1.com")) return { ...o, partner: false };
    return { ...o, url: awinLink(o.url, p.merchant_id, p.publisher_id), partner: true };
  });
}

/** Programmes actifs (table absente ou vide : aucun lien modifié). */
// deno-lint-ignore no-explicit-any
export async function loadPrograms(admin: any): Promise<AffiliateProgram[]> {
  const { data, error } = await admin.from("affiliate_programs").select("provider, network, merchant_id, publisher_id, active").eq("active", true);
  return error || !data ? [] : data;
}
