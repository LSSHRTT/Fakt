// Supabase Edge Function : validate-purchase
// Bascule `profiles.is_premium` après un achat intégré (in_app_purchase), APRÈS
// vérification du reçu auprès du store (Apple / Google).
// Déploiement : supabase functions deploy validate-purchase
//
// Secrets requis :
//  - SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (injectés automatiquement)
//  - APPLE_SHARED_SECRET            : « secret partagé » d'app (App Store Connect
//                                     → Abonnements) pour vérifier les reçus iOS.
//  - GOOGLE_PLAY_SERVICE_ACCOUNT_JSON : JSON du compte de service (rôle Play
//                                     Developer API) pour vérifier les achats Android.
//  - ANDROID_PACKAGE_NAME (optionnel) : identifiant de l'app Android
//                                     (défaut : com.valentindelaunay.fakt).
//  - IAP_TRUST_CLIENT (optionnel)   : "true" pour ACCEPTER un achat sans
//                                     vérification serveur (bêta uniquement, à
//                                     NE PAS utiliser en prod). Par défaut, un
//                                     reçu non vérifiable est REFUSÉ.
//
// Sécurité :
//  - L'utilisateur est identifié via son JWT (Authorization: Bearer …), JAMAIS
//    via un id du body.
//  - Le reçu est vérifié cryptographiquement/serveur auprès du store avant tout
//    octroi ; l'expiration réelle du store est utilisée pour l'entitlement.
//  - L'écriture de is_premium passe par le service_role (le trigger
//    guard_premium_columns de 0011 interdit l'auto-attribution côté client).
//  - Logique pure (parse produit, calcul d'échéance, interprétation des
//    réponses store) dans _shared/entitlement.ts et _shared/store_verify.ts.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { entitlementFor, parsePurchaseRequest, type PurchaseRequest } from "../_shared/entitlement.ts";
import {
  interpretAppleReceipt,
  interpretGoogleSubscription,
  type StoreVerification,
} from "../_shared/store_verify.ts";

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, content-type",
  "access-control-allow-methods": "POST, OPTIONS",
};

const APPLE_PROD = "https://buy.itunes.apple.com/verifyReceipt";
const APPLE_SANDBOX = "https://sandbox.itunes.apple.com/verifyReceipt";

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

    // 3. Vérifier le reçu auprès du store (Apple/Google) — refus par défaut si
    //    la vérification ne peut pas aboutir.
    const v = await verifyWithStore(parsed);
    if (!v.valid) return json({ error: v.reason ?? "reçu non vérifié" }, 402);

    // 4. Accorder le premium avec l'expiration RÉELLE du store (repli nominal)
    //    via service_role (contourne la RLS + autorisé par guard_premium_columns).
    const ent = entitlementFor(parsed, new Date(), v.expiresAtMs);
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
 * Vérifie le reçu auprès du store selon la plateforme. Renvoie l'authenticité
 * et l'expiration réelle. Refuse par défaut si le secret de vérification est
 * absent (sauf IAP_TRUST_CLIENT="true", réservé à la bêta).
 */
async function verifyWithStore(req: PurchaseRequest): Promise<StoreVerification> {
  try {
    if (req.platform === "ios") return await verifyApple(req.token, req.productId);
    if (req.platform === "android") return await verifyGoogle(req.token, req.productId);
    return { valid: false, expiresAtMs: null, reason: "plateforme non supportée" };
  } catch (e) {
    console.error("verifyWithStore error:", e);
    // Échec technique de vérification → on ne fait pas confiance par défaut.
    if (trustClient()) {
      console.warn("IAP_TRUST_CLIENT actif : octroi malgré l'échec de vérification (bêta)");
      return { valid: true, expiresAtMs: null, reason: "non vérifié (bêta)" };
    }
    return { valid: false, expiresAtMs: null, reason: "vérification store indisponible" };
  }
}

function trustClient(): boolean {
  return (Deno.env.get("IAP_TRUST_CLIENT") ?? "").toLowerCase() === "true";
}

/** Vérification Apple : POST verifyReceipt (prod, repli sandbox sur 21007). */
async function verifyApple(token: string, productId: string): Promise<StoreVerification> {
  const secret = Deno.env.get("APPLE_SHARED_SECRET");
  if (!secret) {
    if (trustClient()) return { valid: true, expiresAtMs: null, reason: "APPLE_SHARED_SECRET absent (bêta)" };
    return { valid: false, expiresAtMs: null, reason: "APPLE_SHARED_SECRET non configuré" };
  }

  const call = async (url: string) => {
    const res = await fetch(url, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        "receipt-data": token,
        password: secret,
        "exclude-old-transactions": true,
      }),
    });
    return await res.json();
  };

  let r = interpretAppleReceipt(await call(APPLE_PROD), productId, Date.now());
  if (r.needsSandboxRetry) {
    r = interpretAppleReceipt(await call(APPLE_SANDBOX), productId, Date.now());
  }
  return r;
}

/** Vérification Google : purchases.subscriptions.get via compte de service. */
async function verifyGoogle(token: string, productId: string): Promise<StoreVerification> {
  const saJson = Deno.env.get("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON");
  if (!saJson) {
    if (trustClient()) return { valid: true, expiresAtMs: null, reason: "compte de service absent (bêta)" };
    return { valid: false, expiresAtMs: null, reason: "GOOGLE_PLAY_SERVICE_ACCOUNT_JSON non configuré" };
  }
  const pkg = Deno.env.get("ANDROID_PACKAGE_NAME") ?? "com.valentindelaunay.fakt";
  const accessToken = await getGoogleAccessToken(saJson);
  const url =
    `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${pkg}` +
    `/purchases/subscriptions/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(token)}`;
  const res = await fetch(url, { headers: { authorization: `Bearer ${accessToken}` } });
  return interpretGoogleSubscription(await res.json(), Date.now());
}

/** Jeton d'accès OAuth2 pour l'API Google Play (JWT signé RS256, flux service). */
async function getGoogleAccessToken(saJson: string): Promise<string> {
  const sa = JSON.parse(saJson) as { client_email: string; private_key: string };
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const claim = {
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };
  const enc = (o: unknown) => b64url(new TextEncoder().encode(JSON.stringify(o)));
  const unsigned = `${enc(header)}.${enc(claim)}`;
  const key = await importPkcs8(sa.private_key);
  const sig = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${b64url(new Uint8Array(sig))}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const j = await res.json() as { access_token?: string };
  if (!j.access_token) throw new Error("jeton d'accès Google refusé");
  return j.access_token;
}

/** Importe une clé privée PEM PKCS#8 pour signer en RS256. */
async function importPkcs8(pem: string): Promise<CryptoKey> {
  const b64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const der = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
  return await crypto.subtle.importKey(
    "pkcs8",
    der.buffer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

/** base64url (sans padding) d'un buffer d'octets. */
function b64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json" },
  });
}
