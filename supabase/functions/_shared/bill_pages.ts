// Une demande = une seule facture. L'image principale reste dans le bucket
// privé. Les pages complémentaires transitent en mémoire, jamais en base.
import { LlmHttpError } from "./llm_retry.ts";

const EXTRA_BYTES = 4 * 1024 * 1024;
const MAX_BODY_BYTES = Math.ceil(EXTRA_BYTES / 3) * 4 + 4096;

export class BillInputError extends Error {
  readonly status: number;
  constructor(message: string, status = 400) {
    super(message);
    this.status = status;
  }
}

function oversized(): never {
  throw new BillInputError("Ce PDF est trop lourd. Sélectionne les pages du récapitulatif et du détail.", 413);
}

// Borner le flux avant le décodage JSON même sans en-tête Content-Length.
export async function readBillRequest(req: Request) {
  if (Number(req.headers.get("content-length")) > MAX_BODY_BYTES) oversized();
  if (!req.body) throw new BillInputError("Requête vide.");
  const reader = req.body.getReader();
  let bytes = 0;
  let text = "";
  const decoder = new TextDecoder();
  try {
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      bytes += value.byteLength;
      if (bytes > MAX_BODY_BYTES) {
        await reader.cancel();
        oversized();
      }
      text += decoder.decode(value, { stream: true });
    }
  } finally {
    reader.releaseLock();
  }
  let body: unknown;
  try { body = JSON.parse(text + decoder.decode()); }
  catch { throw new BillInputError("Requête invalide."); }
  if (!body || typeof body !== "object" || Array.isArray(body)) throw new BillInputError("Requête invalide.");
  const { documentId, extraPages = [], pageCount, partial = false } = body as Record<string, unknown>;
  if (typeof documentId !== "string" || !documentId.trim()) throw new BillInputError("documentId requis");
  if (!Array.isArray(extraPages) || typeof partial !== "boolean") throw new BillInputError("Pages invalides.");
  if (extraPages.length > 5) oversized();
  const count = pageCount === undefined ? extraPages.length + 1 : pageCount;
  if (typeof count !== "number" || !Number.isSafeInteger(count) || count < extraPages.length + 1) {
    throw new BillInputError("Nombre de pages invalide.");
  }
  let total = 0;
  const pages = extraPages.map((value: unknown) => {
    if (typeof value !== "string" || value.length % 4 !== 0 || !value.startsWith("/9j/")) {
      throw new BillInputError("Page JPEG invalide.");
    }
    let image: string;
    try { image = atob(value); }
    catch { throw new BillInputError("Page JPEG invalide."); }
    if (!image.endsWith("\xff\xd9")) throw new BillInputError("Page JPEG incomplète.");
    total += image.length;
    if (total > EXTRA_BYTES) oversized();
    return value;
  });
  return { documentId, pages, partial: partial || count > pages.length + 1 };
}

export interface BillImage { data: string; mimeType: string }

export function invoiceImages(data: string, mimeType: string, pages: string[]): BillImage[] {
  return [{ data, mimeType }, ...pages.map((data) => ({ data, mimeType: "image/jpeg" }))];
}

const instruction = "Extrais les données de cette facture au format JSON demandé.";

export function openAIContent(images: BillImage[]) {
  return [
    { type: "text", text: instruction },
    ...images.map(({ data, mimeType }) => ({
      type: "image_url", image_url: { url: `data:${mimeType};base64,${data}` },
    })),
  ];
}

export function geminiParts(images: BillImage[]) {
  return [...images.map((inlineData) => ({ inlineData })), { text: instruction }];
}

// Un seul nouvel essai. Les erreurs réseau ont déjà été traitées par withRetry,
// et une facture groupée ne doit jamais être relancée comme une page isolée.
export async function readBillImages<T>(
  images: BillImage[],
  extract: (images: BillImage[]) => Promise<T>,
  invalidResponse: (error: unknown) => boolean,
) {
  try {
    return await extract(images);
  } catch (e) {
    if (e instanceof LlmHttpError && images.length > 1 && [400, 413, 422].includes(e.status)) {
      throw new BillInputError(
        "Le moteur n’a pas accepté ces pages ensemble. Touche « Choisir les pages » pour réduire la sélection ou réessaie plus tard. Aucune analyse décomptée.",
        422,
      );
    }
    if (e instanceof BillInputError || !invalidResponse(e)) throw e;
    return await extract(images);
  }
}

/** Les passerelles de vision renvoient parfois le libellé original de la facture. */
export function tariffOption(value: unknown): "base" | "heures_creuses" | "autre" | null {
  if (typeof value !== "string") return null;
  const clean = value.toLowerCase().replace(/[^a-z0-9]/g, "");
  if (clean === "base" || clean === "optionbase") return "base";
  if (/^(hphc|hchp|heurescreuses|heurespleines(?:et)?heurescreuses)$/.test(clean)) return "heures_creuses";
  return clean ? "autre" : null;
}

export function rejectMultipleBills(raw: unknown) {
  if (raw && typeof raw === "object" && (raw as Record<string, unknown>).multiple_bills === true) {
    throw new BillInputError("Ce PDF contient plusieurs factures. Sélectionne les pages de chaque facture avant de relancer l’analyse.", 422);
  }
}

// On additionne les quantités de chaque tranche dans le code, pas dans le
// modèle. Une ligne ambiguë invalide toute la tranche, jamais de somme partielle.
export function sumReadings(value: unknown): number | null {
  const rows = Array.isArray(value) ? value : [value];
  if (!rows.length || rows.length > 100) return null;
  let sum = 0;
  for (const row of rows) {
    if (typeof row !== "number" || !Number.isFinite(row) || row < 0) return null;
    sum += row;
  }
  return Number.isFinite(sum * 1000) ? Math.round(sum * 1000) / 1000 : null;
}

interface Energy {
  energy_kwh: number | null;
  energy_hp_kwh: number | null;
  energy_hc_kwh: number | null;
}

/** Un total imprimé prime toujours sur une somme contradictoire. */
export function reconcileEnergy(category: string, consumption: Energy, partial: boolean): boolean {
  const { energy_hp_kwh: hp, energy_hc_kwh: hc, energy_kwh: total } = consumption;
  const split = hp != null && hc != null ? sumReadings([hp, hc]) : null;
  const mismatch = split != null && total != null && Math.abs(split - total) > 0.01;
  if (category !== "electricite" || !split || mismatch || (partial && total == null)) {
    consumption.energy_hp_kwh = null;
    consumption.energy_hc_kwh = null;
    return category === "electricite" && mismatch;
  }
  consumption.energy_kwh ??= split;
  return false;
}
