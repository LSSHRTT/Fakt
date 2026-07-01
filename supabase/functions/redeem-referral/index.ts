// Supabase Edge Function : redeem-referral
// Un filleul saisit le code de parrainage de son parrain. On enregistre le lien
// et on récompense LES DEUX (+30 j Premium) via service_role.
// Déploiement : supabase functions deploy redeem-referral
// Secrets : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
//
// Sécurité : le filleul est identifié par son JWT (jamais par le body). Toutes
// les garde-fous (code valide, code connu, pas d'auto-parrainage, pas de double
// parrainage) sont dans la logique PURE _shared/referral.ts (testée).

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import {
  grantReferralPremium,
  normalizeCode,
  redeemBlockedReason,
  REFERRAL_REWARD_DAYS,
} from "../_shared/referral.ts";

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
    // 1. Identifier le filleul par son jeton.
    const jwt = parseBearer(req.headers.get("Authorization"));
    if (!jwt) return json({ error: "non authentifié" }, 401);
    const { data: userData, error: userErr } = await admin.auth.getUser(jwt);
    const referredId = userData?.user?.id;
    if (userErr || !referredId) return json({ error: "session invalide" }, 401);

    // 2. Normaliser le code.
    const body = await req.json().catch(() => null);
    const code = normalizeCode((body as { code?: unknown } | null)?.code);

    // 3. Retrouver le parrain par son code + vérifier si le filleul est déjà parrainé.
    const { data: referrer } = await admin
      .from("profiles")
      .select("id, premium_expires_at")
      .eq("referral_code", code)
      .maybeSingle();
    const { data: existing } = await admin
      .from("referrals")
      .select("id")
      .eq("referred_id", referredId)
      .maybeSingle();

    // 4. Garde-fous (logique pure).
    const blocked = redeemBlockedReason({
      code,
      referredId,
      referrerId: referrer?.id ?? null,
      alreadyReferred: existing != null,
    });
    if (blocked) return json({ error: blocked }, 400);

    const referrerId = referrer!.id as string;

    // 5. Enregistrer le parrainage + lier le filleul.
    const { error: insErr } = await admin.from("referrals").insert({
      referrer_id: referrerId,
      referred_id: referredId,
      reward_days: REFERRAL_REWARD_DAYS,
    });
    if (insErr) throw new Error(`insert referral: ${insErr.message}`);

    await admin.from("profiles").update({ referred_by: referrerId }).eq("id", referredId);

    // 6. Récompenser les DEUX côtés (prolonge le Premium existant).
    const { data: referredProfile } = await admin
      .from("profiles")
      .select("premium_expires_at")
      .eq("id", referredId)
      .maybeSingle();

    const now = new Date();
    await grantTo(admin, referrerId, referrer!.premium_expires_at as string | null, now);
    await grantTo(admin, referredId, referredProfile?.premium_expires_at as string | null, now);

    return json({ ok: true, reward_days: REFERRAL_REWARD_DAYS }, 200);
  } catch (e) {
    console.error("redeem-referral error:", e);
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

async function grantTo(
  admin: ReturnType<typeof createClient>,
  userId: string,
  currentExpiry: string | null,
  now: Date,
) {
  const g = grantReferralPremium(currentExpiry, now);
  const { error } = await admin
    .from("profiles")
    .update({
      is_premium: g.is_premium,
      premium_since: g.premium_since,
      premium_expires_at: g.premium_expires_at,
      premium_product_id: g.premium_product_id,
      premium_platform: g.premium_platform,
    })
    .eq("id", userId);
  if (error) throw new Error(`grant premium (${userId}): ${error.message}`);
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json" },
  });
}
