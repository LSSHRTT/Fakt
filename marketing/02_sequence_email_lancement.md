# MyFakt — Séquence e-mail de lancement

> **Type** : product launch. **Objectif** : convertir les inscrits de la liste d'attente en téléchargements + 1er scan le jour J, puis activer ceux qui n'ont pas encore agi. **Audience** : inscrits liste d'attente (pré-lancement), grand public FR. **Voix** : claire, complice, rassurante. Tokens : `{{prenom}}`.

## Tableau récapitulatif

| # | Objet (option retenue) | But | Timing | CTA principal | Condition |
|---|---|---|---|---|---|
| 1 | Bienvenue 👋 ta facture va enfin parler | Confirmer l'inscription, poser la promesse | J-7 (à l'inscription) | « Voir comment ça marche » | Tous les inscrits |
| 2 | C'est pour bientôt : prépare ta 1re facture | Teaser, entretenir l'attente | J-2 | « Être prévenu au lancement » | Tous |
| 3 | 🚀 MyFakt est dispo — scanne ta 1re facture | Annonce lancement | J0 (matin) | « Télécharger sur l'App Store » | Tous |
| 4 | T'as 10 secondes ? Voilà ce que tu peux récupérer | Relance non-ouvreurs / non-cliqueurs | J+3 | « Télécharger MyFakt » | N'a pas cliqué l'e-mail 3 |
| 5 | La lettre de résiliation, on s'en occupe | Mettre en avant l'action (bénéfice fort) | J+7 | « Économiser maintenant » | A téléchargé mais pas scanné OU non converti |

---

## E-mail 1 — Bienvenue (J-7)

**Objets (A/B)**
- Bienvenue 👋 ta facture va enfin parler
- Tu es sur la liste — voici ce qui t'attend
- Merci ! Bientôt, tu sauras si tu paies trop cher

**Preview** : Le « Photomath des factures » arrive. On te montre tout.

**Corps**
Salut {{prenom}},

Merci de t'être inscrit·e à MyFakt 🙌

L'idée est simple : tu prends ta facture en photo, et en 10 secondes tu sais **combien tu paies, le prix moyen pour ton profil, et ce que tu peux économiser**. Énergie, mobile, box, assurances…

Pas de comparateur imbuvable. Pas de jargon. Juste : **scan → analyse → économie.**

On te prévient dès que c'est dispo. En attendant, repère une facture qui traîne, ce sera ta première.

**[Voir comment ça marche]**

À très vite,
L'équipe MyFakt

*PS — Tes données restent à toi : chiffrées, jamais vendues, jamais utilisées pour entraîner des IA tierces.*

---

## E-mail 2 — Teaser (J-2)

**Objets (A/B)**
- C'est pour bientôt : prépare ta 1re facture
- Plus que 2 jours ⏳
- Spoiler : tu paies sûrement trop cher quelque part

**Preview** : Dans 48 h, tu sauras enfin où tu perds de l'argent.

**Corps**
{{prenom}}, on y est presque.

Dans **2 jours**, MyFakt débarque sur l'App Store. La plupart des gens qui testent découvrent **plusieurs dizaines, voire centaines d'euros** d'économies possibles par an — juste en arrêtant de payer le prix fort sans le savoir.

Garde une facture sous la main (la plus récente, c'est mieux). Tu seras paré·e dès le jour J.

**[Être prévenu au lancement]**

À dans 2 jours,
L'équipe MyFakt

---

## E-mail 3 — Lancement (J0)

**Objets (A/B)**
- 🚀 MyFakt est dispo — scanne ta 1re facture
- Ça y est : découvre combien tu peux économiser
- C'est en ligne. À toi de jouer, {{prenom}}.

**Preview** : Prends ta facture en photo. On s'occupe du reste.

**Corps**
C'est le grand jour, {{prenom}} 🎉

**MyFakt est disponible sur l'App Store — 3 scans gratuits par mois, sans limite de durée.**

Voici ton plan en 3 étapes (moins d'1 minute) :
1. Télécharge l'app.
2. Prends une facture en photo.
3. Découvre ce que tu paies vs le juste prix — et comment économiser.

Et si tu veux changer ? MyFakt te génère même la **lettre de résiliation** prête à envoyer.

**[Télécharger sur l'App Store]**

On a hâte de savoir combien tu récupères. Réponds à ce mail pour nous le dire 👀

L'équipe MyFakt

*Tes données : chiffrées, jamais vendues.*

---

## E-mail 4 — Relance (J+3)

**Objets (A/B)**
- T'as 10 secondes ? Voilà ce que tu peux récupérer
- {{prenom}}, ta facture t'attend toujours
- On t'a gardé ta place (et tes économies)

**Preview** : Une photo. 10 secondes. Le verdict.

**Corps**
Salut {{prenom}},

Pas encore eu le temps ? Normal, la vie va vite. Mais là, c'est vraiment l'affaire de **10 secondes** :

📸 une photo de facture → 💸 tu vois direct si tu paies trop cher.

Beaucoup de premiers utilisateurs ont trouvé de quoi économiser dès la première facture scannée. Ce serait dommage de laisser ça de côté.

**[Télécharger MyFakt]**

L'équipe MyFakt

---

## E-mail 5 — Bénéfice action (J+7)

**Objets (A/B)**
- La lettre de résiliation, on s'en occupe
- Économiser, c'est bien. Agir, c'est mieux 💪
- L'étape que tout le monde oublie

**Preview** : Pas juste un constat — un vrai passage à l'action.

**Corps**
{{prenom}}, savoir qu'on paie trop cher, c'est frustrant. Le vrai soulagement, c'est d'**agir**.

Avec MyFakt, après l'analyse tu peux :
- générer une **lettre de résiliation** conforme (énergie, assurance, mutuelle, télécom),
- repérer une offre mieux placée pour changer.

Tout est prêt, tu n'as plus qu'à envoyer. Scanne une facture et va au bout 👇

**[Économiser maintenant]**

L'équipe MyFakt

*Sort de la séquence dès qu'une facture est scannée.*

---

## Diagramme de flux

```
[Inscription liste d'attente] --> Email 1 (J-7)
                                      |
                                  Email 2 (J-2)
                                      |
                                  Email 3 (J0) -- a cliqué / téléchargé ? --Oui--> [EXIT si scan effectué]
                                      |                                                  |
                                     Non                                               Non scan
                                      v                                                  |
                                  Email 4 (J+3) -- a scanné ? --Oui--> [EXIT: activé]    |
                                      |                                                  |
                                     Non <-------------------------------------------- (rejoint)
                                      v
                                  Email 5 (J+7)
                                      |
                                  [EXIT: fin de séquence]
```

## Logique de branchement
- **Exit / conversion** = a scanné au moins 1 facture (= activation). Retirer de la séquence.
- **Saut** : qui a téléchargé + scané dès l'e-mail 3 saute 4 et 5.
- **Suppression** : ne pas envoyer aux désinscrits ; max 1 e-mail/jour.
- **Re-entrée** : non pour cette séquence (basculer ensuite sur un onboarding in-app/e-mail).

## Benchmarks (product launch)
- Ouverture : 40–60 % (liste d'attente = chaude).
- CTR : 8–15 %. Conversion (téléchargement) : 10–25 % des inscrits. Désinscription : < 0,5 %.

## A/B tests recommandés
1. **Objet e-mail 3** : « 🚀 MyFakt est dispo » (bénéfice) vs « C'est en ligne, à toi de jouer » (perso). Split 50/50, gagnant = taux d'ouverture.
2. **CTA e-mail 4** : « Télécharger MyFakt » vs « Voir mes économies en 10 s ». Gagnant = CTR.
3. **Timing e-mail 4** : J+2 vs J+3. Gagnant = conversion.

## Métriques à suivre
- Principale : taux de téléchargement puis **taux d'activation (1er scan)**.
- Par e-mail : ouverture, CTR, désinscription.
- Séquence : conversion globale, délai moyen jusqu'au 1er scan, point de décrochage.
- Cadence : revue hebdo le 1er mois.

## Checklist de mise en place (tout outil e-mailing)
1. Créer l'automation déclenchée à l'inscription liste d'attente.
2. Programmer les délais (J-7, J-2, J0, J+3, J+7).
3. Configurer la condition de sortie « a scanné une facture » (événement produit).
4. Brancher les A/B tests sur les objets.
5. Mettre en place le suivi des métriques ci-dessus.
