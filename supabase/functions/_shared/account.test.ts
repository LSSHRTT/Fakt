// Tests de la logique pure de suppression de compte.
// Exécuter : node --test  (depuis supabase/functions)
import { strict as assert } from "node:assert";
import { test } from "node:test";
import { parseBearer, storagePathsToRemove, userStorageFolder } from "./account.ts";

test("parseBearer extrait le jeton (insensible à la casse, espaces tolérés)", () => {
  assert.equal(parseBearer("Bearer abc.def.ghi"), "abc.def.ghi");
  assert.equal(parseBearer("bearer  token123 "), "token123");
});

test("parseBearer rejette les en-têtes absents ou mal formés", () => {
  assert.equal(parseBearer(null), null);
  assert.equal(parseBearer(undefined), null);
  assert.equal(parseBearer(""), null);
  assert.equal(parseBearer("Token abc"), null);
  assert.equal(parseBearer("Bearer "), null);
});

test("userStorageFolder = id utilisateur (convention <uid>/<hash>.jpg)", () => {
  assert.equal(userStorageFolder("u-123"), "u-123");
});

test("storagePathsToRemove préfixe chaque fichier par le dossier utilisateur", () => {
  assert.deepEqual(
    storagePathsToRemove("u-123", ["a.jpg", "b.png"]),
    ["u-123/a.jpg", "u-123/b.png"],
  );
});

test("storagePathsToRemove ignore les entrées vides et les dossiers", () => {
  assert.deepEqual(storagePathsToRemove("u-1", ["x.jpg", "", "sub/"]), ["u-1/x.jpg"]);
});

test("storagePathsToRemove sur une liste vide -> aucune suppression", () => {
  assert.deepEqual(storagePathsToRemove("u-1", []), []);
});
