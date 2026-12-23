// Une demande = une seule facture. L'image principale reste dans le bucket
// privé. Les pages complémentaires transitent en mémoire, jamais en base.
import { LlmHttpError } from "./llm_retry.ts";

const EXTRA_BYTES = 4 * 1024 * 1024;
export const MAX_PAGES = 12;
const MAX_BODY_BYTES = Math.ceil(EXTRA_BYTES / 3) * 4 + 4096;

export class BillInputError extends Error {
  readonly status: number;
  /** Même consigne pour des pages photographiées. */
  readonly photo: string;
  constructor(message: string, status = 400, photo = message) {
    super(message);
    this.status = status;
    this.photo = photo;
  }
}

function oversized(): never {
  throw new BillInputError("Ce PDF est trop lourd. Sélectionne les pages du récapitulatif et du détail.", 413,
    "Ces photos sont trop lourdes. Garde la page du total et celle du détail.");
}

export type Source = "photo" | "pdf";
export interface ScanRequest {
  documentId: string; pages: string[]; pageCount: number; pageNumbers: number[]; pdf: boolean; partial: boolean;
  /** Absent : app 1.2 et antérieures. */
  source?: Source;
}
/** Pages ajoutées à une facture déjà lue. */
export interface AddRequest { billId: string; pages: string[] }

// Borner le flux avant le décodage JSON même sans en-tête Content-Length.
export async function readBillRequest(req: Request): Promise<ScanRequest | AddRequest> {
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
  const { documentId, billId, source, extraPages = [], pageCount, pageNumbers, partial = false } = body as Record<string, unknown>;
  const adding = billId !== undefined;
  const id = adding ? billId : documentId;
  if (typeof id !== "string" || !id.trim() || (adding && documentId !== undefined)) throw new BillInputError("documentId requis");
  if (!Array.isArray(extraPages) || typeof partial !== "boolean" || (adding && !extraPages.length) ||
    (source !== undefined && source !== "photo" && source !== "pdf")) throw new BillInputError("Pages invalides.");
  if (extraPages.length >= MAX_PAGES) oversized();
  if (adding) return { billId: id, pages: jpegPages(extraPages) };
  const count = pageCount === undefined ? extraPages.length + 1 : pageCount;
  if (typeof count !== "number" || !Number.isSafeInteger(count) || count < extraPages.length + 1) {
    throw new BillInputError("Nombre de pages invalide.");
  }
  // Une sélection explicite peut représenter une seule facture d'un grand
  // fichier. L'ancien protocole ne permet pas de distinguer des pages perdues.
  if (pageNumbers !== undefined && (!Array.isArray(pageNumbers) || pageNumbers.length !== extraPages.length + 1 ||
    pageNumbers.some((n, i) => !Number.isSafeInteger(n) || n < 1 || n > count || (i > 0 && n <= pageNumbers[i - 1])))) {
    throw new BillInputError("Numéros de pages invalides.");
  }
  const pages = jpegPages(extraPages);
  return {
    documentId: id, pages, pageCount: count,
    pageNumbers: (pageNumbers ?? Array.from({ length: pages.length + 1 }, (_, i) => i + 1)) as number[],
    pdf: pageCount !== undefined || pageNumbers !== undefined || pages.length > 0,
    partial: partial || (pageNumbers === undefined && count > pages.length + 1),
    ...(source ? { source } : {}),
  };
}

function jpegPages(values: unknown[]): string[] {
  let total = 0;
  return values.map((value) => {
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
}

export interface BillImage { data: string; mimeType: string }

export function invoiceImages(data: string, mimeType: string, pages: string[]): BillImage[] {
  return [{ data, mimeType }, ...pages.map((data) => ({ data, mimeType: "image/jpeg" }))];
}

function instruction(numbers?: number[]) {
  if (!numbers) return "Extrais les données de cette facture au format JSON demandé.";
  return `Pages du document, dans l'ordre des images : ${numbers.join(", ")}. Examine chaque image de ce lot. ` +
    "D'autres pages peuvent être traitées séparément. Ne complète aucun champ à partir d'une supposition. " +
    "Un détail sans récapitulatif ou une annexe lisible sont valides. Laisse les champs absents à null.";
}

export function openAIContent(images: BillImage[], numbers?: number[]) {
  return [
    { type: "text", text: instruction(numbers) },
    ...images.map(({ data, mimeType }) => ({
      type: "image_url", image_url: { url: `data:${mimeType};base64,${data}` },
    })),
  ];
}

export function geminiParts(images: BillImage[], numbers?: number[]) {
  return [...images.map((inlineData) => ({ inlineData })), { text: instruction(numbers) }];
}

export interface Batch<T> { numbers: number[]; value: T }

// Deux images au plus par appel, deux appels simultanés au plus par facture.
// Chaque lot doit avoir abouti avant la fusion. L'ordre des réponses ne décide
// jamais de la priorité des champs du récapitulatif.
export async function readBillBatches<T>(
  images: BillImage[],
  numbers: number[],
  extract: (images: BillImage[], numbers: number[], signal: AbortSignal) => Promise<T>,
  invalidResponse: (error: unknown) => boolean,
  timeoutMs = 110_000,
): Promise<Batch<T>[]> {
  if (!images.length || images.length > MAX_PAGES || images.length !== numbers.length) {
    throw new BillInputError("Pages manquantes ou trop nombreuses.");
  }
  const controller = new AbortController();
  const { signal } = controller;
  const timer = setTimeout(() => controller.abort(new LlmHttpError(408, "timeout")), timeoutMs);
  const parts: Batch<T>[][] = [];
  let next = 0;
  async function read(start: number, size: number): Promise<Batch<T>[]> {
    const subset = images.slice(start, start + size);
    const pages = numbers.slice(start, start + size);
    for (let attempt = 0; ; attempt++) {
      signal.throwIfAborted();
      try {
        const value = await extract(subset, pages, signal);
        signal.throwIfAborted();
        return [{ numbers: pages, value }];
      } catch (e) {
        signal.throwIfAborted();
        if (attempt === 0 && invalidResponse(e)) continue;
        if (e instanceof LlmHttpError && [400, 413, 422].includes(e.status)) {
          // Certains moteurs n'acceptent qu'une image. Lire les deux ou
          // renoncer à la facture entière, jamais valider seulement la première.
          if (subset.length === 2) return [...await read(start, 1), ...await read(start + 1, 1)];
          throw new BillInputError(`Le moteur a refusé la page ${pages[0]}. Vérifie sa lisibilité ou choisis les pages utiles. Aucune analyse décomptée.`, 422,
            `Je n’arrive pas à lire la page ${pages[0]}. Reprends-la bien à plat et sans reflet. Aucune analyse décomptée.`);
        }
        if (invalidResponse(e)) {
          throw new BillInputError(`Lecture impossible (p. ${pages.join(", ")}). Vérifie ces pages et réessaie. Aucune analyse décomptée.`, 422);
        }
        throw e;
      }
    }
  }
  async function worker() {
    while (next < images.length) {
      const start = next;
      next += 2;
      parts[start / 2] = await read(start, 2);
    }
  }
  try {
    await Promise.all([worker(), worker()]);
    return parts.flat();
  } catch (e) {
    controller.abort(e);
    throw e;
  } finally {
    clearTimeout(timer);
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

/** Technologie d'une box, ramenée aux mots de notre relevé. Deux technologies citées : null. */
export function boxTechnology(value: unknown): "fibre" | "adsl" | "4g" | "5g" | null {
  if (typeof value !== "string") return null;
  const found = ([["fibre", /\b(fibre|ftth|fiber)\b/i], ["adsl", /\b[avx]dsl/i], ["4g", /\b4g\b/i], ["5g", /\b5g\b/i]] as const)
    .filter(([, pattern]) => pattern.test(value));
  return found.length === 1 ? found[0][0] : null;
}

export function rejectMultipleBills(raw: unknown) {
  if (raw && typeof raw === "object" && (raw as Record<string, unknown>).multiple_bills === true) {
    throw new BillInputError("Ce PDF contient plusieurs factures. Sélectionne les pages de chaque facture avant de relancer l’analyse.", 422,
      "Ces pages viennent de plusieurs factures. Scanne une seule facture à la fois.");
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
