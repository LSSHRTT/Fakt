// Logique pure de suppression de compte (RGPD art.17 « droit à l'effacement »
// + exigence Apple App Store : toute app permettant la création de compte doit
// permettre sa suppression). Extraite de delete-account/index.ts pour être
// testable sans Deno ni réseau (node --test).

/** Dossier Storage d'un utilisateur dans le bucket privé 'bills'.
 *  Convention de chemin (scan_repository.dart) : `<uid>/<hash>.jpg`. */
export function userStorageFolder(userId: string): string {
  return userId;
}

/** Extrait le jeton Bearer d'un en-tête Authorization, ou null si absent/mal formé.
 *  L'identité de l'appelant DOIT venir du jeton, jamais d'un id passé dans le body. */
export function parseBearer(authHeader: string | null | undefined): string | null {
  if (!authHeader) return null;
  const m = /^Bearer\s+(.+)$/i.exec(authHeader.trim());
  return m ? m[1].trim() : null;
}

/** Chemins complets à supprimer du bucket, à partir des noms de fichiers listés
 *  sous le dossier de l'utilisateur. Ignore les entrées vides et les dossiers. */
export function storagePathsToRemove(userId: string, fileNames: string[]): string[] {
  const folder = userStorageFolder(userId);
  return fileNames
    .filter((n) => n && !n.endsWith("/"))
    .map((n) => `${folder}/${n}`);
}
