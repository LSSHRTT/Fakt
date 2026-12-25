import { test } from "node:test";
import assert from "node:assert/strict";
import { energyFromLines, type EnergyLine, lineHolds, readEnergyLines, settleTotal, tidyName } from "./bill_arith.ts";

// Facture inventée : trois périodes de prix, heures pleines et creuses, aucun total de kWh écrit.
const rows = [["HC", 1012, .0752, 76.10], ["HP", 803, .1498, 120.29], ["HC", 2586, .0739, 191.11],
  ["HP", 2215, .1475, 326.71], ["HC", 1744, .0771, 134.46], ["HP", 1688, .1541, 260.12]];
const lines = readEnergyLines(rows);
const totals = ({ lines: _, ...read }: ReturnType<typeof energyFromLines>) => read;
const none = { lines: [] as EnergyLine[], subtotals: [] as number[], taxed: null, printed: null };

test("lignes de consommation : tableaux ou objets, montants écrits en texte, lignes illisibles", () => {
  assert.deepEqual(lines[0], { kind: "hc", kwh: 1012, price: .0752, amount: 76.1 });
  assert.deepEqual(readEnergyLines([{ t: "Conso HP", kwh: "1 012", price: "0,0752 €", amount: "76,10 €" }]), [{ kind: "hp", kwh: 1012, price: .0752, amount: 76.1 }]);
  assert.deepEqual(readEnergyLines([["Heures creuses", 10], ["Base", 20, null, null], ["HPH", 5]]).map((l) => [l.kind, l.kwh, l.price]), [["hc", 10, null], ["base", 20, null], ["hp", 5, null]]);
  assert.deepEqual(readEnergyLines("rien"), []);
  // Une ligne sans kWh lisible reste visible (0 kWh) : elle ne disparaît pas en silence.
  assert.deepEqual(readEnergyLines([["HP", null, .15, 12], ["HC", 10, .1, 1]]).map((l) => l.kwh), [0, 10]);
});

test("une ligne bien lue vérifie quantité × prix = montant, en euros ou en centimes", () => {
  assert.equal(lines.every(lineHolds), true);
  assert.equal(lineHolds({ kind: "base", kwh: 620, price: 19.4, amount: 120.28 }), true);
  assert.equal(lineHolds({ kind: "hc", kwh: 1744, price: .0771, amount: 260.12 }), false);
  assert.equal(lineHolds({ kind: "hc", kwh: 1744, price: null, amount: 134.46 }), false);
});

test("le total de kWh vient des lignes, pas du total que l'IA a inventé", () => {
  const read = energyFromLines([{ lines, subtotals: [1108.79, 177.31], taxed: null, printed: 9044 }, { ...none, taxed: 10048 }]);
  assert.deepEqual(totals(read), { kwh: 10048, hp: 4706, hc: 5342, proven: true, doubt: false });
  assert.equal(energyFromLines([{ ...none, lines, subtotals: [1108.79], printed: 9044 }]).proven, true, "sous-total du tableau");
  assert.equal(energyFromLines([{ ...none, lines, printed: 9044 }, { ...none, taxed: 10048 }]).proven, true, "kWh taxés d'une autre page");
});

test("une ligne oubliée ou mal lue ne passe jamais pour un total sûr", () => {
  const missing = { ...none, lines: lines.slice(0, 5), subtotals: [1108.79] };
  assert.equal(energyFromLines([missing, { ...none, taxed: 10048 }]).proven, false);
  // L'IA additionne ses propres lignes : ça ne prouve pas qu'elles y sont toutes.
  assert.equal(energyFromLines([{ ...missing, printed: 8360 }]).proven, false);
  const wrong = lines.map((l, i) => i === 2 ? { ...l, kwh: 2568 } : l);
  assert.equal(energyFromLines([{ ...none, lines: wrong, subtotals: [1108.79] }]).proven, false);
  // Une seule ligne recopiée dans le détail ne se confirme pas elle-même.
  assert.equal(energyFromLines([{ ...none, lines: lines.slice(0, 1), items: [76.10] }]).proven, false);
});

test("lignes répétées sur une autre page, ou fourniture et acheminement séparés : comptées une fois", () => {
  const twice = energyFromLines([{ ...none, lines, subtotals: [1108.79] }, { ...none, lines }]);
  assert.deepEqual([twice.kwh, twice.proven, twice.lines.length], [10048, true, 6]);
  const split = [...lines, ...lines.map((l) => ({ ...l, price: .05, amount: Math.round(l.kwh * 5) / 100 }))];
  const read = energyFromLines([{ ...none, lines: split }, { ...none, taxed: 10048 }]);
  assert.deepEqual([read.kwh, read.hp, read.proven], [10048, 4706, true]);
  const pages = energyFromLines([{ ...none, lines: lines.slice(0, 4) }, { ...none, lines: lines.slice(4), subtotals: [1108.79] }]);
  assert.deepEqual([pages.kwh, pages.proven], [10048, true], "tableau coupé entre deux pages");
});

test("option Base sur plusieurs périodes : le total s'additionne aussi", () => {
  const base = readEnergyLines([["Base", 700, .2, 140], ["Base", 900, .21, 189]]);
  assert.deepEqual(totals(energyFromLines([{ ...none, lines: base, subtotals: [329] }])), { kwh: 1600, hp: null, hc: null, proven: true, doubt: false });
  assert.deepEqual(totals(energyFromLines([none])), { kwh: null, hp: null, hc: null, proven: false, doubt: false });
});

test("doute seulement quand les lignes et la facture se contredisent", () => {
  assert.equal(energyFromLines([{ ...none, lines }]).doubt, false, "rien à opposer aux lignes");
  assert.equal(energyFromLines([{ ...none, lines, printed: 9044 }]).doubt, true);
  assert.equal(energyFromLines([{ ...none, lines: lines.slice(0, 5), subtotals: [1108.79] }]).doubt, true);
  const loose = readEnergyLines([["HP", 100], ["HC", 50]]);
  assert.deepEqual([energyFromLines([{ ...none, lines: loose, printed: 150 }]).doubt, energyFromLines([{ ...none, lines: loose, printed: 450 }]).doubt], [false, true]);
  // Aucune ligne lisible, mais un total qui contredit les kWh taxés.
  assert.deepEqual([energyFromLines([{ ...none, printed: 9044, taxed: 10048 }]).doubt, energyFromLines([{ ...none, printed: 10048, taxed: 10048 }]).doubt], [true, false]);
  assert.equal(energyFromLines([{ ...none, lines: loose, printed: 150, taxed: .09 }]).doubt, false, "prix de la taxe pris pour une quantité");
  // Gaz : des m³ recopiés comme des kWh ne font pas douter du total écrit.
  assert.equal(energyFromLines([{ ...none, lines: readEnergyLines([["Gaz", 620, null, 70]]), printed: 6944 }]).doubt, false);
  assert.equal(energyFromLines([{ ...none, lines: readEnergyLines([["Base", 700, .2, 140], ["Base", 900, .21, 189]]), subtotals: [394.8] }]).proven, true, "sous-total TTC");
});

test("gaz : lignes non recopiées, les kWh taxés donnent la consommation", () => {
  assert.deepEqual(totals(energyFromLines([{ ...none, taxed: 4050 }])), { kwh: 4050, hp: null, hc: null, proven: false, doubt: false });
  assert.equal(energyFromLines([{ ...none, taxed: 1740 }, { ...none, taxed: 2310 }]).kwh, null, "deux quantités différentes : on ne choisit pas");
  assert.equal(energyFromLines([{ ...none, taxed: 4050, printed: 4050 }]).doubt, false);
});

test("un sous-total ou une ligne illisible glissés dans le tableau", () => {
  const gas = readEnergyLines([["Gaz", "1 740", "0,06000 €", "104,40 €"], ["Gaz", "2 310", "0,06", "138,60 €"], ["Sous-total", null, null, "243,00 €"]]);
  const read = energyFromLines([{ ...none, lines: gas, taxed: 4050 }]);
  assert.deepEqual([read.kwh, read.proven, read.lines.length], [4050, true, 2]);
  // Rien ne prouve que la ligne sans kWh est un sous-total : la somme des autres n'est pas la consommation.
  const hole = readEnergyLines([["HP", null, .15, 12], ["HC", 10, .1, 1]]);
  assert.deepEqual(totals(energyFromLines([{ ...none, lines: hole }])), { kwh: null, hp: null, hc: null, proven: false, doubt: false });
  assert.equal(energyFromLines([{ ...none, lines: hole, printed: 90 }]).doubt, false);
});

test("heures pleines et creuses mal étiquetées : le prix tranche, la pleine est la plus chère", () => {
  // Lecture réelle du moteur : les étiquettes de deux lignes échangées, tous les chiffres justes.
  const swapped = lines.map((l, i) => i === 1 ? { ...l, kind: "hc" as const } : i === 2 ? { ...l, kind: "hp" as const } : l);
  const read = energyFromLines([{ ...none, lines: swapped, subtotals: [1108.79] }]);
  assert.deepEqual(totals(read), { kwh: 10048, hp: 4706, hc: 5342, proven: true, doubt: false });
  assert.deepEqual(read.lines.map((l) => l.kind), ["hc", "hp", "hc", "hp", "hc", "hp"]);
  // Prix proches : impossible de trancher, la répartition reste inconnue mais le total est bon.
  const close = readEnergyLines([["HP", 100, .20, 20], ["HC", 200, .21, 42], ["HP", 300, .22, 66]]);
  const vague = energyFromLines([{ ...none, lines: close, subtotals: [128] }]);
  assert.deepEqual([vague.kwh, vague.hp, vague.hc, vague.proven], [600, null, null, true]);
  // Baisse de prix en cours d'année : étiquettes cohérentes, on n'y touche pas.
  const drop = readEnergyLines([["HP", 100, .27, 27], ["HC", 200, .2068, 41.36], ["HP", 300, .2146, 64.38], ["HC", 400, .1696, 67.84]]);
  assert.deepEqual([energyFromLines([{ ...none, lines: drop }]).hp, energyFromLines([{ ...none, lines: drop }]).hc], [400, 600]);
});

const money = (incl: number | null, excl: number | null, vat: number | null, paid: number | null = null, credit: number | null = null) => ({ incl, excl, vat, paid, credit });

test("total TTC : « Déjà réglé » lu à la place du total est corrigé par le calcul", () => {
  // Lecture réelle du moteur sur une facture inventée : tout est décalé d'une ligne.
  assert.deepEqual(settleTotal([money(2088.4, 1941.55, 323.59, null, 146.85), money(1941.56, 1617.97, 323.59)]), { total: 1941.55, proven: true });
  assert.deepEqual(settleTotal([money(2088.4, 1941.55, 323.59, null, 146.85)]), { total: 1941.55, proven: true });
});

test("total TTC : un centime d'arrondi n'est pas un doute, un vrai désaccord le reste", () => {
  assert.deepEqual(settleTotal([money(1941.55, 1617.96, 323.59), money(1941.56, 1617.97, 323.59)]), { total: 1941.55, proven: true });
  // Le montant des paiements lu sur une autre page ne fait pas douter d'un total vérifié.
  assert.deepEqual(settleTotal([money(1941.55, 1617.96, 323.59, 2088.4, 146.85), money(2088.4, null, null)]), { total: 1941.55, proven: true });
  assert.deepEqual(settleTotal([money(158, null, null), money(185, null, null)]), { total: 158, proven: false });
  assert.deepEqual(settleTotal([money(120, 100, 20), money(240, 200, 40)]), { total: 120, proven: false }, "deux totaux aussi cohérents l'un que l'autre");
  assert.deepEqual(settleTotal([money(158, null, null)]), { total: 158, proven: false });
  assert.deepEqual(settleTotal([money(null, 100, 20)]), { total: null, proven: false }, "un total absent n'est pas inventé");
});

test("nom du fournisseur : un logo en minuscules s'écrit normalement", () => {
  assert.equal(tidyName("octopus energy"), "Octopus Energy");
  assert.equal(tidyName("edf"), "EDF");
  assert.equal(tidyName("ohm énergie"), "Ohm Énergie");
  for (const name of ["ilek", "ekWateur", "TotalEnergies", "SFR", "B&You"]) assert.equal(tidyName(name), name);
  assert.equal(tidyName(null), null);
});
