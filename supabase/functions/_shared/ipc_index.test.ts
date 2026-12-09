import { test } from "node:test";
import assert from "node:assert/strict";
import { bdmUrl, indexedSource, indexedValue, IPC_ANCHORS, parseBdmSdmx, type IpcAnchor } from "./ipc_index.ts";

const XML = `<?xml version="1.0"?><message:StructureSpecificData><message:DataSet>
<Series IDBANK="011817024" FREQ="M" TITLE_FR="mobile">
<Obs TIME_PERIOD="2025-10" OBS_VALUE="107.21"/><Obs TIME_PERIOD="2025-11" OBS_VALUE="101.67"/>
<Obs TIME_PERIOD="2025-12" OBS_VALUE="101.1"/><Obs TIME_PERIOD="2026-10" OBS_VALUE="118.9"/>
</Series>
<Series FREQ="M" IDBANK="011817843"><Obs OBS_VALUE="99.14" TIME_PERIOD="2025-12"/><Obs TIME_PERIOD="2026-10" OBS_VALUE="NaN"/></Series>
</message:DataSet></message:StructureSpecificData>`;

const mobile = IPC_ANCHORS.find((a) => a.category === "telecom_mobile")!;

test("lit les séries SDMX de la BDM, quel que soit l'ordre des attributs", () => {
  const s = parseBdmSdmx(XML);
  assert.equal(s["011817024"]["2026-10"], 118.9);
  assert.equal(s["011817843"]["2025-12"], 99.14);
  assert.equal(s["011817843"]["2026-10"], undefined); // valeur non numérique ignorée
});

test("réindexe depuis l'ancre (moyenne des mois de l'ancre)", () => {
  const r = indexedValue(mobile, parseBdmSdmx(XML)["011817024"])!;
  // 21,46 × 118,9 / moyenne(107,21 ; 101,67 ; 101,1) = 21,46 × 118,9 / 103,327
  assert.equal(r.month, "2026-10");
  assert.equal(r.value, 24.69);
  assert.match(indexedSource(mobile, r), /IPC INSEE 08\.3\.2.*2026-10/);
});

test("n'écrit rien si un mois de l'ancre manque", () => {
  assert.equal(indexedValue(mobile, { "2025-10": 100, "2026-10": 110 }), null);
  assert.equal(indexedValue(mobile, undefined), null);
});

test("n'écrit rien si le résultat sort de la fourchette de plausibilité", () => {
  const a: IpcAnchor = { ...mobile, range: { min: 5, max: 22 } };
  assert.equal(indexedValue(a, parseBdmSdmx(XML)["011817024"]), null);
});

test("une seule requête BDM pour toutes les ancres", () => {
  const url = bdmUrl();
  for (const a of IPC_ANCHORS) assert.ok(url.includes(a.idbank));
  assert.ok(url.startsWith("https://bdm.insee.fr/series/sdmx/data/SERIES_BDM/"));
});
