// Tests de la normalisation tolérante de la réponse de l'IA.
// Exécuter : node --test  (depuis supabase/functions)
import { strict as assert } from "node:assert";
import { test } from "node:test";
import { normalizeBillJson, normalizeLineItems, toAmount } from "./bill_normalize.ts";

test("toAmount lit nombres et textes français", () => {
  assert.equal(toAmount(12.5), 12.5);
  assert.equal(toAmount("12,34 €"), 12.34);
  assert.equal(toAmount("1 234.50"), 1234.5);
  assert.equal(toAmount("abc"), null);
  assert.equal(toAmount(null), null);
});

test("normalizeLineItems accepte d'autres noms de clés (réponse Qwen)", () => {
  assert.deepEqual(
    normalizeLineItems([
      { description: "Abonnement", montant: "12,50" },
      { libelle: "Consommation", total: 40 },
      { label: "Taxes", amount: 5.2 },
    ]),
    [
      { label: "Abonnement", amount: 12.5 },
      { label: "Consommation", amount: 40 },
      { label: "Taxes", amount: 5.2 },
    ],
  );
});

test("normalizeLineItems ignore les lignes illisibles au lieu d'échouer", () => {
  assert.deepEqual(normalizeLineItems([{}, { label: "Sans montant" }, null, "texte", { amount: 3 }]), []);
  assert.deepEqual(normalizeLineItems(undefined), []);
  assert.deepEqual(normalizeLineItems("pas une liste"), []);
});

test("normalizeBillJson ne touche qu'aux lignes de détail", () => {
  const out = normalizeBillJson({ category: "eau", line_items: [{ name: "Eau", value: "10" }] }) as Record<string, unknown>;
  assert.equal(out.category, "eau");
  assert.deepEqual(out.line_items, [{ label: "Eau", amount: 10 }]);
});
