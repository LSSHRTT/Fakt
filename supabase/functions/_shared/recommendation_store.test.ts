import { strict as assert } from "node:assert";
import { test } from "node:test";
import { saveRecommendation } from "./recommendation_store.ts";

type Row = Record<string, unknown>;

// Simule uniquement les filtres SQL, la clé primaire et les écritures utilisées.
function fixture(actions: Row[] = []) {
  const bills = [{ id: "bill", user_id: "user" }];
  const admin = {
    from(table: string) {
      const filters: Row = {};
      let patch: Row | null = null;
      const matches = (row: Row) => Object.entries(filters).every(([k, v]) => row[k] === v);
      return {
        eq(key: string, value: unknown) { filters[key] = value; return this; },
        maybeSingle() { return { data: bills.find(matches) }; },
        upsert(row: Row, options: { onConflict: string; ignoreDuplicates: boolean }) {
          const existing = actions.find((a) => a[options.onConflict] === row[options.onConflict]);
          if (!existing) actions.push(row);
          else if (!options.ignoreDuplicates) Object.assign(existing, row);
          return { select: () => ({ data: existing ? [] : [row] }) };
        },
        update(values: Row) { patch = values; return this; },
        select() {
          if (table === "bills") return this;
          const data = actions.filter(matches);
          for (const a of data) Object.assign(a, patch);
          return { data };
        },
      };
    },
  };
  return { actions, admin };
}

const offer = { name: "Opérateur A", savings: 120 };

test("La suggestion reste unique après deux requêtes et suit le montant du jour, même en baisse", async () => {
  const legacy = { id: "old", user_id: "user", bill_id: "bill", action_type: "changement", status: "suggested", estimated_savings: 500 };
  const { admin, actions } = fixture([{ ...legacy }]);
  const results = await Promise.all([1, 2].map(() => saveRecommendation(admin, "user", "bill", offer)));
  assert.deepEqual(results, ["bill", "bill"]);
  assert.equal(await saveRecommendation(admin, "user", "bill", { name: "Opérateur B", savings: 34.54 }), "bill");
  assert.equal(actions.length, 2);
  assert.deepEqual(actions[0], legacy);
  assert.equal(actions[1].action_type, "verified_offer");
  assert.equal(actions[1].estimated_savings, 34.54);
  assert.equal(actions[1].recommended_provider_id, null);
  assert.match(String(actions[1].title), /Opérateur B/);
});

test("Une offre disparue quitte le potentiel et peut revenir sans nouvelle action", async () => {
  const { admin, actions } = fixture();
  for (const empty of [null, { ...offer, savings: 0 }, { ...offer, savings: NaN }, { ...offer, name: " " }]) {
    assert.equal(await saveRecommendation(admin, "user", "bill", empty), null);
  }
  assert.equal(actions.length, 0);
  await saveRecommendation(admin, "user", "bill", offer);
  assert.equal(await saveRecommendation(admin, "user", "bill", null), null);
  assert.equal(actions[0].estimated_savings, null);
  assert.equal(await saveRecommendation(admin, "user", "bill", offer), "bill");
  assert.equal(actions.length, 1);
  assert.equal(actions[0].estimated_savings, 120);
});

test("Le client admin refuse une facture absente ou appartenant à un tiers", async () => {
  const { admin, actions } = fixture();
  assert.equal(await saveRecommendation(admin, "other", "bill", offer), null);
  assert.equal(await saveRecommendation(admin, "user", "absent", offer), null);
  assert.equal(actions.length, 0);
});

test("Une collision ne remplace ni une décision ni une action d'un autre type, propriétaire ou contrat", async () => {
  for (const changed of [
    { status: "done" }, { status: "in_progress" }, { status: "dismissed" },
    { user_id: "other" }, { bill_id: "other" }, { action_type: "changement" },
  ]) {
    const row = { id: "bill", user_id: "user", bill_id: "bill", status: "suggested", action_type: "verified_offer", ...changed };
    const { admin, actions } = fixture([{ ...row }]);
    assert.equal(await saveRecommendation(admin, "user", "bill", offer), null);
    assert.equal(await saveRecommendation(admin, "user", "bill", null), null);
    assert.deepEqual(actions, [row]);
  }
});
