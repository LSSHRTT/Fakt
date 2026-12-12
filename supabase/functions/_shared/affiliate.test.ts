import { test } from "node:test";
import assert from "node:assert/strict";
import { awinLink, withAffiliate } from "./affiliate.ts";

test("lien Awin : adresse encodée, marques sans programme inchangées", () => {
  assert.equal(awinLink("https://www.red-by-sfr.fr/offre?a=1", "123", "456"),
    "https://www.awin1.com/cread.php?awinmid=123&awinaffid=456&ued=https%3A%2F%2Fwww.red-by-sfr.fr%2Foffre%3Fa%3D1");
  const out = withAffiliate(
    [{ name: "RED by SFR", url: "https://red.fr" }, { name: "Sosh", url: "https://sosh.fr" }, { name: "Énergie X", url: null }],
    [{ provider: "Red by SFR", network: "awin", merchant_id: "1", publisher_id: "2", active: true }],
  );
  assert.ok(out[0].url!.startsWith("https://www.awin1.com/") && out[0].partner);
  assert.deepEqual([out[1].url, out[1].partner], ["https://sosh.fr", false]);
  assert.equal(out[2].partner, false);
});
