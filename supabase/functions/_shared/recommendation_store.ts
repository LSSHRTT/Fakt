// Une seule suggestion active par facture. Les anciennes actions « changement »
// calculées à partir de moyennes restent dans l'historique, hors du potentiel.
const TYPE = "verified_offer";

/** Une panne d'enregistrement ne doit pas masquer le résultat de la comparaison. */
export async function saveRecommendation(
  // deno-lint-ignore no-explicit-any
  admin: any,
  userId: string,
  billId: string,
  recommendation: { name: string; savings: number } | null,
): Promise<string | null> {
  try {
    // Le client service_role contourne les RLS. Les deux clés étrangères sont
    // indépendantes : vérifier la paire avant de créer une ligne.
    const owner = await admin.from("bills").select("id")
      .eq("id", billId).eq("user_id", userId).maybeSingle();
    if (owner.error) throw owner.error;
    if (!owner.data) return null;

    // La clé de facture est déjà un UUID unique. La réutiliser dans cette
    // table fait arbitrer les créations concurrentes par la clé primaire.
    const id = owner.data.id;
    const name = recommendation?.name.trim();
    const amount = Math.round((recommendation?.savings ?? 0) * 100) / 100;
    const valid = name && Number.isFinite(amount) && amount > 0 && amount < 1e10;
    const values = {
      title: valid ? `Offre de ${name} · économie estimée sur 12 mois` : "Offre indisponible",
      estimated_savings: valid ? amount : null,
      recommended_provider_id: null, // Aucun rattachement approximatif à un partenaire.
    };

    if (valid) {
      // ON CONFLICT DO NOTHING : aucune écriture sur une décision déjà prise,
      // même si l'utilisateur change son statut pendant la comparaison.
      const inserted = await admin.from("savings_actions").upsert({
        id, bill_id: id, user_id: userId, action_type: TYPE, status: "suggested", ...values,
      }, { onConflict: "id", ignoreDuplicates: true }).select("id");
      if (inserted.error) throw inserted.error;
      if (inserted.data?.length) return id;
    }

    // Si l'offre disparaît, neutraliser le montant sans effacer la ligne ni
    // casser les liens vers les lettres. Une future comparaison peut la réactiver.
    const updated = await admin.from("savings_actions").update(values)
      .eq("id", id).eq("user_id", userId).eq("bill_id", id)
      .eq("action_type", TYPE).eq("status", "suggested").select("id");
    if (updated.error) throw updated.error;
    return valid && updated.data?.length ? id : null;
  } catch {
    console.warn("compare-bill : enregistrement de la suggestion indisponible");
    return null;
  }
}
