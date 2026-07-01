// Supabase Edge Function : validate-purchase
// Bascule `profiles.is_premium` après un achat intégré (in_app_purchase).
// Déploiement : supabase functions deploy validate-purchase
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
//
// Sécurité :
//  - L'utilisateur est identifié via son JWT (Authorization: Bearer …), JAMAIS
//    via un id du body.
//  - L'écriture de is_premium passe par le service_role (le trigger
//    guard_premium_columns de 0011 interdit l'auto-attribution côté client).
//  - La logique pure (parse produit, calcul d'échéance) est dans
//    _shared/entitlement.ts (testée). Ici : identification + I/O base.
//
// ⚠️ À DURCIR avant la prod : vérifier cryptographiquement le reçu auprès du
// store (Apple verifyReceipt / App Store Server API, Google Play Developer API)
// AVANT d'accorder le premium. Le squelette `verifyWithStore` marque l'endroit.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { entitlementFor, parsePurchaseRequest } from "../_shared/entitlement.ts";

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, content-type",
  "access-control-allow-methods": "POST, OPTIONS",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  try {
    // 1. Identifier l'appelant par son jeton (jamais par un id du body).
    const jwt = parseBearer(req.headers.get("Authorization"));
    if (!jwt) return json({ error: "non authentifié" }, 401);
    const { data: userData, error: userErr } = await admin.auth.getUser(jwt);
    const userId = userData?.user?.id;
    if (userErr || !userId) return json({ error: "session invalide" }, 401);

    // 2. Valider le corps (produit connu, reçu présent).
    const body = await req.json().catch(() => null);
    const parsed = parsePurchaseRequest(body);
    if ("error" in parsed) return json({ error: parsed.error }, 400);

    // 3. Vérifier le reçu auprès du store (à brancher — voir en-tête).
    const ok = await verifyWithStore(parsed);
    if (!ok) return json({ error: "reçu non vérifié" }, 402);

    // 4. Accorder le premium (service_role : contourne la RLS + autorisé par le
    //    trigger guard_premium_columns).
    const ent = entitlementFor(parsed);
    const { error: updErr } = await admin
      .from("profiles")
      .update({
        is_premium: ent.is_premium,
        premium_since: ent.premium_since,
        premium_expires_at: ent.premium_expires_at,
        premium_product_id: ent.premium_product_id,
        premium_platform: ent.premium_platform,
      })
      .eq("id", userId);
    if (updErr) throw new Error(`maj profil: ${updErr.message}`);

    return json({ ok: true, is_premium: true, plan: ent.plan, expires_at: ent.premium_expires_at }, 200);
  } catch (e) {
    console.error("validate-purchase error:", e);
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

/**
 * Vérification du reçu auprès du store. MVP/bêta : on fait confiance à l'achat
 * déjà vérifié par le SDK in_app_purchase côté appareil (le SDK ne délivre un
 * PurchaseDetails « purchased » qu'après validation du store). Renvoyer `true`
 * ici accorde le premium.
 *
 * PROD : remplacer par un vrai appel serveur — Apple App Store Server API
 * (JWS/transactionId) et Google Play Developer API (purchases.subscriptions.get)
 * — pour se prémunir contre les reçus forgés, et lire l'expiration réelle.
 */
async function verifyWithStore(
  _req: { platform: string; productId: string; token: string },
): Promise<boolean> {
  // TODO(prod): vérification cryptographique côté serveur (Apple/Google).
  return await Promise.resolve(true);
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json" },
  });
}
