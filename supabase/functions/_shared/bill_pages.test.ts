import { test } from "node:test";
import assert from "node:assert/strict";
import { LlmHttpError } from "./llm_retry.ts";
import {
  BillInputError, boxTechnology, geminiParts, invoiceImages, openAIContent, readBillBatches, readBillRequest, reconcileEnergy,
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
  assert.deepEqual(await readBillRequest(request({})), { documentId: "doc", pages: [], pageCount: 1, pageNumbers: [1], pdf: false, partial: false });
});

test("Plusieurs photos : même protocole, avec leur origine", async () => {
  const body = { extraPages: [jpeg(2)], source: "photo" };
  assert.deepEqual(await readBillRequest(request(body)), { documentId: "doc", pages: [jpeg(2)], pageCount: 2, pageNumbers: [1, 2], pdf: true, partial: false, source: "photo" });
  assert.equal("source" in await readBillRequest(request({})), false, "ancienne app");
  await assert.rejects(readBillRequest(request({ source: "video" })), { status: 400 });
});

test("Ajouter des pages à une facture déjà lue", async () => {
  const add = (body: object) => readBillRequest(new Request("https://example.test", { method: "POST", body: JSON.stringify(body) }));
  assert.deepEqual(await add({ billId: "b1", extraPages: [jpeg(1), jpeg(2)] }), { billId: "b1", pages: [jpeg(1), jpeg(2)] });
  for (const body of [{}, { billId: "" }, { billId: 12, extraPages: [jpeg(1)] }, { billId: "b1" }, { billId: "b1", extraPages: [] },
    { billId: "b1", extraPages: ["x"] }, { billId: "b1", documentId: "doc", extraPages: [jpeg(1)] }]) {
    await assert.rejects(add(body), { status: 400 }, JSON.stringify(body));
  }
  await assert.rejects(add({ billId: "b1", extraPages: Array(12).fill(jpeg(1)) }), { status: 413 });
});

test("La technologie d'une box est ramenée à quatre mots, sans deviner", () => {
  for (const [text, tech] of [["Fibre optique", "fibre"], ["FTTH", "fibre"], ["VDSL2", "adsl"], ["adsl", "adsl"], ["Box 5G", "5g"], ["4g", "4g"]]) {
    assert.equal(boxTechnology(text), tech);
  }
  for (const other of ["satellite", "câble", "", null, 5, "fibre ou ADSL"]) assert.equal(boxTechnology(other), null);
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

test("12 pages par paires, 2 appels simultanés maximum, même si les réponses arrivent en désordre", async () => {
  const pageNumbers = Array.from({ length: 12 }, (_, i) => i + 1);
  const data = await readBillRequest(request({ pageNumbers, extraPages: pageNumbers.slice(1).map(jpeg) }));
  let active = 0, peak = 0;
  const result = await readBillBatches(invoiceImages(jpeg(1), "image/jpeg", data.pages), data.pageNumbers, async (pages, ids) => {
    peak = Math.max(peak, ++active);
    assert.equal(pages.length, 2);
    assert.deepEqual(openAIContent(pages, ids).slice(1), ids.map((n) => ({
      type: "image_url", image_url: { url: "data:image/jpeg;base64," + jpeg(n) },
    })));
    assert.deepEqual(geminiParts(pages, ids).slice(0, -1), pages.map((inlineData) => ({ inlineData })));
    if (ids[0] === 1) await new Promise(resolve => setTimeout(resolve, 10));
    active--;
    return ids[0];
  }, invalidJson);
  assert.equal(peak, 2);
  assert.deepEqual(result.map(p => p.value), [1, 3, 5, 7, 9, 11]);
  assert.deepEqual(result.flatMap(p => p.numbers), pageNumbers);
});

test("Repli mono-image : traiter les deux pages ou refuser la facture entière", async () => {
  for (const status of [400, 413, 422]) {
    const input = images.slice(0, 2);
    const calls: number[] = [];
    const result = await readBillBatches(input, [4, 8], async (pages) => {
      calls.push(pages.length);
      if (pages.length > 1) throw new LlmHttpError(status, "test");
      return pages[0].data;
    }, invalidJson);
    assert.deepEqual(calls, [2, 1, 1]);
    assert.deepEqual(result.map(p => p.value), [jpeg(1), jpeg(2)]);
    await assert.rejects(readBillBatches(input, [4, 8], async (_, ids) => {
      if (ids.includes(8)) throw new LlmHttpError(status, "test");
      return true;
    }, invalidJson), (e) => e instanceof BillInputError && e.status === 422 && e.message.includes("page 8"));
  }
});

test("Un lot en échec ne relance pas les précédents et ne déclenche pas de lecture partielle", async () => {
  for (const error of [new LlmHttpError(429, "test"), new TypeError("network"), new BillInputError("Plusieurs factures", 422)]) {
    let calls = 0;
    await assert.rejects(readBillBatches(images, [1, 2, 3], async (_, ids) => {
      calls++;
      if (ids.includes(3)) throw error;
      return true;
    }, invalidJson), (e) => e === error);
    assert.equal(calls, 2);
  }
});

test("Un JSON invalide donne un unique nouvel essai du seul lot concerné", async () => {
  const calls: number[] = [];
  await assert.rejects(readBillBatches(images, [1, 2, 3], async (pages) => {
    calls.push(pages.length);
    if (pages.length === 1) throw new SyntaxError("JSON incomplet");
    return true;
  }, invalidJson), (e) => e instanceof BillInputError && e.message.includes("p. 3"));
  assert.deepEqual(calls, [2, 1, 1]);
});

test("Un dépassement de délai annule tous les appels en cours", async () => {
  let cancelled = 0;
  await assert.rejects(readBillBatches(images, [1, 2, 3], async (_, __, signal) =>
    new Promise((_, reject) => signal.addEventListener("abort", () => { cancelled++; reject(signal.reason); })),
  invalidJson, 10), { status: 408 });
  assert.equal(cancelled, 2);
});

test("Une sélection volontaire garde les numéros d'origine et ne masque pas un rendu perdu", async () => {
  const example = { extraPages: [jpeg(4), jpeg(23)], pageCount: 45, pageNumbers: [2, 4, 23] };
  const selection = await readBillRequest(request(example));
  assert.deepEqual(selection.pageNumbers, example.pageNumbers);
  assert.equal(selection.partial, false);
  assert.equal((await readBillRequest(request({ ...example, partial: true }))).partial, true);
  for (const pageNumbers of [null, {}, [], [1, 2], [1, 2, 46], [1, 4, 3], [0, 1, 2], [2, 2, 3], [1, "2", 3], [1, 2.5, 3]]) {
    await assert.rejects(readBillRequest(request({ ...example, pageNumbers })), { status: 400 });
  }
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
  await assert.rejects(readBillRequest(request({ extraPages: Array(12).fill(jpeg(1)) })), { status: 413 });
  const big = btoa("\xff\xd8\xff" + "x".repeat(2 * 1024 * 1024) + "\xff\xd9");
  await assert.rejects(readBillRequest(request({ extraPages: [big, big] })), { status: 413 });
  await assert.rejects(readBillRequest(request({ extraPages: [big, big, big] })), { status: 413 });
});

test("Une détection de factures distinctes bloque l'insertion et donne une consigne", () => {
  assert.throws(() => rejectMultipleBills({ multiple_bills: true }),
    (e) => e instanceof BillInputError && e.status === 422 && e.message.includes("Sélectionne les pages") && !/PDF|Sélectionne/.test(e.photo));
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
