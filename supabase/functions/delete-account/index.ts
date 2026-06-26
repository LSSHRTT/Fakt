// Supabase Edge Function : delete-account
// Supprime DÉFINITIVEMENT le compte de l'utilisateur appelant et TOUTES ses données.
// Exigence : Apple App Store (toute app avec compte doit permettre sa suppression)
//            + RGPD art.17 (droit à l'effacement).
// Déploiement : supabase functions deploy delete-account
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
//
// Sécurité : un utilisateur ne peut supprimer QUE son propre compte. On identifie
// l'appelant via son JWT (Authorization: Bearer ...), jamais via un id du body.
// La logique pure (parse jeton, chemins Storage) est dans _shared/account.ts (testée).

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer, storagePathsToRemove, userStorageFolder } from "../_shared/account.ts";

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
    // 1. Identifier l'appelant par son jeton (jamais par un id fourni dans le body).
    const jwt = parseBearer(req.headers.get("Authorization"));
    if (!jwt) return json({ error: "non authentifié" }, 401);

    const { data: userData, error: userErr } = await admin.auth.getUser(jwt);
    const userId = userData?.user?.id;
    if (userErr || !userId) return json({ error: "session invalide" }, 401);

    // 2. Purger les fichiers Storage de l'utilisateur (bucket privé 'bills').
    //    La suppression du compte auth n'efface PAS le Storage automatiquement.
    //    MVP : liste plafonnée à 1000 fichiers (largement suffisant par compte).
    const { data: files } = await admin.storage
      .from("bills")
      .list(userStorageFolder(userId), { limit: 1000 });
    if (files?.length) {
      const paths = storagePathsToRemove(userId, files.map((f) => f.name));
      if (paths.length) await admin.storage.from("bills").remove(paths);
    }

    // 3. Supprimer l'utilisateur auth -> CASCADE (FK on delete cascade) sur
    //    profiles, documents, bills, bill_line_items, savings_actions, generated_letters.
    const { error: delErr } = await admin.auth.admin.deleteUser(userId);
    if (delErr) throw new Error(`suppression compte: ${delErr.message}`);

    return json({ ok: true }, 200);
  } catch (e) {
    console.error("delete-account error:", e);
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json" },
  });
}
