import { test } from "node:test";
import assert from "node:assert/strict";
import { LlmHttpError } from "./llm_retry.ts";
import {
  BillInputError, geminiParts, invoiceImages, openAIContent, readBillImages, readBillRequest, reconcileEnergy,
  rejectMultipleBills, sumReadings, tariffOption,
} from "./bill_pages.ts";

const request = (body: object) => new Request("https://example.test", {
  method: "POST", body: JSON.stringify({ documentId: "doc", ...body }),
});
// Seuls les marqueurs JPEG importent ici. Le serveur ne décode pas les pixels.
const jpeg = (byte: number) => btoa("\xff\xd8\xff" + String.fromCharCode(byte) + "\xff\xd9");

test("L’option tarifaire accepte les libellés de la facture sans inventer une option Base", () => {
  for (const label of ["heures_creuses", "Heures pleines / Heures creuses", "HP-HC", "HC/HP"]) {
    assert.equal(tariffOption(label), "heures_creuses");
  }
  assert.equal(tariffOption("Option Base"), "base");
  assert.equal(tariffOption("Tempo"), "autre");
  assert.equal(tariffOption(null), null);
});

test("Une photo sans paramètres PDF conserve le protocole précédent", async () => {
  assert.deepEqual(await readBillRequest(request({})), { documentId: "doc", pages: [], partial: false });
});

test("Les cinq pages d'une facture restent ordonnées dans une demande", async () => {
  const extraPages = [2, 3, 4, 5].map(jpeg);
  const data = await readBillRequest(request({ extraPages, pageCount: 5 }));
  assert.equal(data.partial, false);
  assert.deepEqual(invoiceImages(jpeg(1), "image/jpeg", data.pages),
    [1, 2, 3, 4, 5].map((n) => ({ data: jpeg(n), mimeType: "image/jpeg" })));
});

const images = invoiceImages(jpeg(1), "image/jpeg", [jpeg(2), jpeg(3)]);
const invalidJson = (error: unknown) => error instanceof SyntaxError;

test("OpenAI et Gemini reçoivent toutes les pages en une seule requête, dans le bon format", async () => {
  let calls = 0;
  const result = await readBillImages(images, async (pages) => {
    calls++;
    assert.deepEqual(openAIContent(pages).slice(1), [1, 2, 3].map((n) => ({
      type: "image_url", image_url: { url: "data:image/jpeg;base64," + jpeg(n) },
    })));
    assert.deepEqual(geminiParts(pages).slice(0, -1), images.map((inlineData) => ({ inlineData })));
    return "facture";
  }, invalidJson);
  assert.equal(result, "facture");
  assert.equal(calls, 1);
});

test("Un moteur mono-image ne transforme jamais la première page en résultat définitif", async () => {
  for (const status of [400, 413, 422]) {
    const calls: number[] = [];
    await assert.rejects(readBillImages(images, async (pages) => {
      calls.push(pages.length);
      if (pages.length > 1) throw new LlmHttpError(status, "test");
      return pages[0].data;
    }, invalidJson), (e) => e instanceof BillInputError && e.status === 422 && e.message.includes("Aucune analyse"));
    assert.deepEqual(calls, [3]);
  }
});

test("Pas de nouvel appel pour une demande déjà limitée à une image, une panne ou plusieurs factures", async () => {
  for (const error of [new LlmHttpError(413, "test"), new LlmHttpError(429, "test"),
    new TypeError("network"), new BillInputError("Plusieurs factures", 422)]) {
    const input = error instanceof LlmHttpError && error.status === 413 ? images.slice(0, 1) : images;
    let calls = 0;
    await assert.rejects(readBillImages(input, async () => {
      calls++;
      throw error;
    }, invalidJson), (e) => e === error);
    assert.equal(calls, 1);
  }
});

test("Un JSON invalide donne droit à un unique nouvel essai avec toutes les pages", async () => {
  const calls: number[] = [];
  await assert.rejects(readBillImages(images, async (pages) => {
    calls.push(pages.length);
    throw new SyntaxError("JSON incomplet");
  }, invalidJson), SyntaxError);
  assert.deepEqual(calls, [3, 3]);
});

test("Le serveur signale les pages manquantes même sans indicateur client", async () => {
  const extraPages = [2, 3, 4, 5, 6].map(jpeg);
  assert.equal((await readBillRequest(request({ extraPages, pageCount: 26, partial: false }))).partial, true);
  assert.equal((await readBillRequest(request({ extraPages, partial: true }))).partial, true);
  assert.equal((await readBillRequest(request({ extraPages, pageCount: 6 }))).partial, false);
});

test("Les requêtes incohérentes et images tronquées sont refusées avant la lecture", async () => {
  for (const body of [
    { documentId: "" }, { extraPages: [null] }, { partial: 1 }, { pageCount: 1.5 },
    { extraPages: [jpeg(2)], pageCount: 1 }, { extraPages: ["not-a-jpeg"] },
    { extraPages: ["/9j/@@@@"] }, { extraPages: [btoa("\xff\xd8\xff")] },
  ]) {
    await assert.rejects(readBillRequest(request(body)), { status: 400 });
  }
});

test("Le nombre de pages, le poids cumulé et le flux JSON sont bornés", async () => {
  await assert.rejects(readBillRequest(request({ extraPages: Array(6).fill(jpeg(1)) })), { status: 413 });
  const big = btoa("\xff\xd8\xff" + "x".repeat(2 * 1024 * 1024) + "\xff\xd9");
  await assert.rejects(readBillRequest(request({ extraPages: [big, big] })), { status: 413 });
  await assert.rejects(readBillRequest(request({ extraPages: [big, big, big] })), { status: 413 });
});

test("Une détection de factures distinctes bloque l'insertion et donne une consigne", () => {
  assert.throws(() => rejectMultipleBills({ multiple_bills: true }),
    (e) => e instanceof BillInputError && e.status === 422 && e.message.includes("Sélectionne les pages"));
  assert.doesNotThrow(() => rejectMultipleBills({ multiple_bills: false }));
});

test("Les quantités HP et HC de plusieurs périodes sont additionnées une seule fois", () => {
  const consumption = {
    energy_hp_kwh: sumReadings([100, 25.2, 14.8]), energy_hc_kwh: sumReadings([10, 50, 25]), energy_kwh: null,
  };
  assert.equal(reconcileEnergy("electricite", consumption, false), false);
  assert.deepEqual(consumption, { energy_kwh: 225, energy_hp_kwh: 140, energy_hc_kwh: 85 });
  assert.equal(sumReadings([1, null, 3]), null);
  assert.equal(sumReadings([1, -3]), null);
  assert.equal(sumReadings([]), null);
  assert.equal(sumReadings(0), 0);
});

test("Un total imprimé contradictoire prime sur la répartition et déclenche la vérification", () => {
  const consumption = { energy_hp_kwh: 10, energy_hc_kwh: 5, energy_kwh: 85 };
  assert.equal(reconcileEnergy("electricite", consumption, false), true);
  assert.deepEqual(consumption, { energy_kwh: 85, energy_hp_kwh: null, energy_hc_kwh: null });
});

test("Aucune consommation déduite d'un PDF partiel ou d'une autre énergie", () => {
  for (const category of ["electricite", "gaz", "energie_duale"]) {
    const consumption = { energy_hp_kwh: 10, energy_hc_kwh: 5, energy_kwh: null };
    reconcileEnergy(category, consumption, category === "electricite");
    assert.deepEqual(consumption, { energy_kwh: null, energy_hp_kwh: null, energy_hc_kwh: null });
  }
});
