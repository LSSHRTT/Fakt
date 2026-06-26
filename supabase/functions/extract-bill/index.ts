// Supabase Edge Function : extract-bill
// Pipeline : image facture -> LLM vision -> JSON structuré -> validation -> écriture `bills`
// Déploiement : supabase functions deploy extract-bill
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, ANTHROPIC_API_KEY
//
// Voir docs/01_moteur_extraction.md (contrat JSON v1.0) et docs/02_schema_base_de_donnees.md.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { z } from "https://esm.sh/zod@3.23.8";
import { businessValidate } from "../_shared/validation.ts";

// ---------- Schéma de validation (= contrat JSON v1.0) ----------
const CATEGORIES = [
  "electricite", "gaz", "energie_duale", "telecom_mobile", "telecom_internet",
  "assurance_auto", "assurance_habitation", "assurance_sante", "banque", "eau", "autre",
] as const;

const num = z.number().nullable();
const dateStr = z.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable();

const BillSchema = z.object({
  schema_version: z.literal("1.0"),
  document_type: z.enum(["facture", "echeancier", "releve", "autre"]),
  category: z.enum(CATEGORIES),
  provider: z.object({ name: z.string().nullable(), raw_name: z.string().nullable() }),
  customer: z.object({
    name: z.string().nullable(),
    postal_code: z.string().nullable(),
    contract_number: z.string().nullable(),
  }),
  billing: z.object({
    currency: z.string().default("EUR"),
    total_amount_incl_tax: num, total_amount_excl_tax: num, vat_amount: num,
    issue_date: dateStr, due_date: dateStr, period_start: dateStr, period_end: dateStr,
  }),
  contract: z.object({
    plan_name: z.string().nullable(), subscription_monthly: num,
    engagement_end_date: dateStr,
    option_type: z.enum(["base", "heures_creuses", "autre"]).nullable(),
  }),
  consumption: z.object({ energy_kwh: num, data_go: num, unit_price_kwh: num }),
  line_items: z.array(z.object({ label: z.string(), amount: z.number() })).default([]),
  confidence: z.object({
    overall: z.number(), total_amount: z.number(),
    provider: z.number(), period: z.number(),
  }),
  extraction_notes: z.string().nullable(),
});
type Bill = z.infer<typeof BillSchema>;

// ---------- Prompt système (cf. doc 01) ----------
const SYSTEM_PROMPT = `Tu es un moteur d'extraction de données de factures pour l'application Fakt.
Ta seule tâche : convertir l'image d'UNE facture en un objet JSON conforme au schéma de l'outil.
RÈGLES ABSOLUES
1. N'invente JAMAIS de valeur. Information absente/illisible/ambiguë -> null.
2. Recopie les montants exactement. Ne calcule un montant que si trivial et justifié, sinon null.
3. Ne traduis pas les noms propres (fournisseur, plan).
NORMALISATION
- Montants : nombre décimal, point décimal, sans symbole, positif ("1 234,56 €" -> 1234.56).
- Dates : ISO YYYY-MM-DD.
- currency : "EUR" par défaut.
- category : déduite des indices (kWh->énergie, Go/forfait->télécom mobile, prime/sinistre->assurance), sinon "autre".
CONFIANCE : chaque champ de confidence reflète ta certitude réelle (0-1), sois honnête.
COHÉRENCE : si total TTC != HT + TVA (à 0.05 près) ou period_end < period_start, signale-le dans extraction_notes.`;

// Outil structuré : force une sortie JSON conforme.
const EXTRACT_TOOL = {
  name: "save_bill",
  description: "Enregistre les données extraites de la facture.",
  input_schema: {
    type: "object",
    properties: {
      schema_version: { type: "string", enum: ["1.0"] },
      document_type: { type: "string", enum: ["facture", "echeancier", "releve", "autre"] },
      category: { type: "string", enum: CATEGORIES },
      provider: { type: "object" }, customer: { type: "object" },
      billing: { type: "object" }, contract: { type: "object" },
      consumption: { type: "object" }, line_items: { type: "array" },
      confidence: { type: "object" }, extraction_notes: { type: ["string", "null"] },
    },
    required: ["schema_version", "category", "billing", "confidence"],
  },
};

// La validation métier (garde-fous + needs_review) est dans _shared/validation.ts.

// ---------- Appel LLM (Claude vision) ----------
async function extractWithLLM(imageBase64: string, mediaType: string): Promise<Bill> {
  const res = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: {
      "x-api-key": Deno.env.get("ANTHROPIC_API_KEY")!,
      "anthropic-version": "2023-06-01",
      "content-type": "application/json",
    },
    body: JSON.stringify({
      model: "claude-sonnet-4-6",
      max_tokens: 1500,
      temperature: 0,
      system: SYSTEM_PROMPT,
      tools: [EXTRACT_TOOL],
      tool_choice: { type: "tool", name: "save_bill" },
      messages: [{
        role: "user",
        content: [
          { type: "image", source: { type: "base64", media_type: mediaType, data: imageBase64 } },
          { type: "text", text: "Extrais les données de cette facture via l'outil save_bill." },
        ],
      }],
    }),
  });
  if (!res.ok) throw new Error(`LLM HTTP ${res.status}: ${await res.text()}`);
  const data = await res.json();
  const toolUse = data.content?.find((c: any) => c.type === "tool_use");
  if (!toolUse) throw new Error("Pas de tool_use dans la réponse LLM");
  return BillSchema.parse(toolUse.input); // lève si non conforme -> géré par l'appelant
}

// ---------- Handler ----------
Deno.serve(async (req) => {
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  let documentId: string | undefined;
  try {
    ({ documentId } = await req.json());
    if (!documentId) return json({ error: "documentId requis" }, 400);

    const { data: doc, error: docErr } = await admin
      .from("documents").select("*").eq("id", documentId).single();
    if (docErr || !doc) return json({ error: "document introuvable" }, 404);

    await admin.from("documents").update({ status: "processing" }).eq("id", documentId);

    // Télécharger l'image depuis Storage (bucket privé "bills")
    const { data: file, error: dlErr } = await admin.storage.from("bills").download(doc.storage_path);
    if (dlErr || !file) throw new Error("téléchargement image échoué");
    const buf = new Uint8Array(await file.arrayBuffer());
    const b64 = btoa(String.fromCharCode(...buf));
    const mediaType = file.type || "image/jpeg";

    // Extraction (1 re-try à froid si le JSON est invalide)
    let bill: Bill;
    try { bill = await extractWithLLM(b64, mediaType); }
    catch { bill = await extractWithLLM(b64, mediaType); }

    const { status, notes } = businessValidate(bill);
    const mergedNotes = [bill.extraction_notes, ...notes].filter(Boolean).join("; ") || null;

    // Lier / créer le fournisseur (best-effort)
    let providerId: string | null = null;
    if (bill.provider.name) {
      const { data: prov } = await admin.from("providers")
        .select("id").eq("name", bill.provider.name).eq("category", bill.category).maybeSingle();
      providerId = prov?.id ?? null;
    }

    // Écrire la facture
    const { data: inserted, error: insErr } = await admin.from("bills").insert({
      document_id: documentId,
      user_id: doc.user_id,
      provider_id: providerId,
      schema_version: bill.schema_version,
      category: bill.category,
      provider_raw_name: bill.provider.raw_name,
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
      confidence_overall: bill.confidence.overall,
      confidence_amount: bill.confidence.total_amount,
      extraction_notes: mergedNotes,
      raw_extraction: bill, // JSON brut conservé pour re-traitement futur
    }).select("id").single();
    if (insErr) throw new Error(`insert bills: ${insErr.message}`);

    // Lignes de détail
    if (bill.line_items.length) {
      await admin.from("bill_line_items").insert(
        bill.line_items.map((li) => ({ bill_id: inserted.id, label: li.label, amount: li.amount })),
      );
    }

    await admin.from("documents").update({ status }).eq("id", documentId);
    return json({ ok: true, bill_id: inserted.id, status, notes: mergedNotes });
  } catch (e) {
    console.error("extract-bill error:", e);
    // Ne pas laisser le document bloqué en 'processing'.
    if (documentId) {
      await admin.from("documents").update({ status: "failed" }).eq("id", documentId);
    }
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}
