# MyFakt — Moteur d'extraction (le cœur du produit)

> Objectif : transformer le texte brut d'OCR d'une facture en JSON structuré, **fiable** et **vérifiable**, sans inventer de données. Tout le reste (comparaison, économies, lettres) dépend de la qualité de cette étape.

---

## 1. Pipeline

**Implémenté : vision directe** (pas d'OCR séparé).

```
Photo facture
   │
   ▼
[1] Prétraitement image (recadrage, contraste)            → côté app (Flutter, scan_repository)
   │
   ▼
[2] Upload Storage privé + ligne `documents`              → scan_repository
   │
   ▼
[3] Extraction LLM VISION (image → Gemini, JSON forcé)    → JSON structuré + confiance
   │     Edge Function extract-bill — PAS d'étape OCR séparée
   ▼
[4] Validation & normalisation (code, pas LLM)            → JSON propre + flags (needs_review)
   │     _shared/validation.ts
   ▼
[5] Stockage (table `bills`) + écran résultat
```

> **Choix d'implémentation** : l'**image est envoyée directement** à un modèle vision (**Google Gemini**), qui lit et structure en un seul appel à **sortie JSON forcée** (`responseSchema`) — on ne passe pas par un OCR séparé (Google Vision/Textract). Cela simplifie le pipeline et la latence (§5). L'OCR-puis-LLM reste une alternative si la lecture vision plafonne un jour. Le modèle est interchangeable (Gemini / GPT-4o / Claude) — l'éval (§7) sert à arbitrer.

Règle d'or : le LLM **extrait et normalise**, le **code valide** (`_shared/validation.ts`). On ne fait jamais confiance aveuglément à la sortie du modèle — on revérifie montants, dates et cohérence côté serveur.

---

### Plusieurs pages (23 décembre 2026)

- L'appareil photo garde jusqu'à 12 pages d'une même facture, un seul scan décompté. La 1re passe par le stockage privé, les autres accompagnent la demande (4 Mio au total) et ne sont jamais enregistrées. Toutes sont supprimées après lecture.
- `extract-bill` accepte `{ documentId, source: "photo" | "pdf", extraPages }` pour un scan, et `{ billId, extraPages }` pour **ajouter une page** à une facture déjà lue : 3 ajouts au plus, sans nouveau scan décompté.
- Fusion (`_shared/bill_merge.ts`) : la première lecture reste prioritaire, une valeur différente devient un doute à vérifier, une page d'une autre facture est refusée.

---

## 2. Schéma JSON de sortie (contrat stable)

C'est le **contrat** entre le LLM et le reste de l'app. Il ne doit pas changer sans versionnage (`schema_version`).

```json
{
  "schema_version": "1.0",
  "document_type": "facture | echeancier | releve | autre",
  "category": "electricite | gaz | energie_duale | telecom_mobile | telecom_internet | assurance_auto | assurance_habitation | assurance_sante | banque | eau | autre",
  "provider": {
    "name": "string | null",
    "raw_name": "string | null"
  },
  "customer": {
    "name": "string | null",
    "postal_code": "string | null",
    "contract_number": "string | null"
  },
  "billing": {
    "currency": "EUR",
    "total_amount_incl_tax": "number | null",
    "total_amount_excl_tax": "number | null",
    "vat_amount": "number | null",
    "issue_date": "YYYY-MM-DD | null",
    "due_date": "YYYY-MM-DD | null",
    "period_start": "YYYY-MM-DD | null",
    "period_end": "YYYY-MM-DD | null"
  },
  "contract": {
    "plan_name": "string | null",
    "subscription_monthly": "number | null",
    "engagement_end_date": "YYYY-MM-DD | null",
    "option_type": "base | heures_creuses | autre | null",
    "power_kva": "number | null",
    "technology": "fibre | adsl | 4g | 5g | null",
    "tv_included": "boolean | null",
    "insured_persons": "number | null"
  },
  "consumption": {
    "energy_kwh": "number | null",
    "energy_hp_kwh": "number | null",
    "energy_hc_kwh": "number | null",
    "annual_kwh": "number | null (consommation des 12 derniers mois, si elle est écrite)",
    "water_m3": "number | null",
    "data_go": "number | null",
    "data_unlimited": "boolean",
    "unit_price_kwh": "number | null"
  },
  "line_items": [
    { "label": "string", "amount": "number" }
  ],
  "confidence": {
    "overall": "number (0-1)",
    "total_amount": "number (0-1)",
    "provider": "number (0-1)",
    "period": "number (0-1)"
  },
  "extraction_notes": "string | null"
}
```

Principes :
- **Toujours la même structure**, même si tout est `null`. Pas de clés ajoutées/retirées dynamiquement.
- Champ non trouvé → `null`, **jamais** une valeur devinée.
- Champs hors périmètre d'une catégorie → `null` (ex. `energy_kwh` pour une facture mobile).

---

## 3. Le prompt d'extraction

À envoyer en `system_instruction`, **l'image** de la facture en `user` (mode vision). **Sortie JSON forcée** (`responseMimeType: application/json` + `responseSchema`) pour garantir un JSON valide — le schéma enforce la structure, d'où l'absence de règle « réponds uniquement en JSON » dans la version implémentée.

> **Source de vérité** : le prompt et l'outil réellement exécutés sont dans `supabase/functions/extract-bill/index.ts`. L'orchestrateur d'évaluation `eval/run_extraction.py` en est le **miroir exact** (à garder synchronisés). Le texte ci-dessous est la version « conception » (OCR-texte) — équivalente sur le fond.

```
Tu es un moteur d'extraction de données de factures pour l'application MyFakt.
Ta seule tâche : convertir le texte OCR brut d'UNE facture en un objet JSON
conforme au schéma fourni.

RÈGLES ABSOLUES
1. N'invente JAMAIS de valeur. Si une information est absente, illisible ou
   ambiguë → mets `null`. Une donnée fausse est bien pire qu'une donnée manquante.
2. Recopie les montants EXACTEMENT tels qu'écrits. Ne calcule un montant que si
   c'est trivial et explicitement justifié par le texte ; sinon `null`.
3. Ne traduis pas, ne reformule pas les noms propres (fournisseur, plan).
4. Réponds UNIQUEMENT par l'objet JSON, sans texte, sans balises markdown.

NORMALISATION
- Montants : nombre décimal, point comme séparateur, sans symbole ni espace
  (ex. "1 234,56 €" → 1234.56). Toujours en valeur positive.
- Dates : format ISO YYYY-MM-DD. "15 mars 2026" → "2026-03-15".
  Si seul le mois/année est connu, mets le 1er du mois UNIQUEMENT si le contexte
  l'indique clairement, sinon `null`.
- currency : "EUR" par défaut sauf symbole/mention contraire explicite.
- provider.name : forme canonique connue si évidente (ex. "edf" → "EDF",
  "Orange SA" → "Orange"). provider.raw_name : le texte exact lu.
- category : déduis-la des indices (kWh→énergie, Go/forfait→télécom mobile,
  prime/sinistre→assurance...). Si incertain → "autre".

CONFIANCE
- Pour chaque champ de `confidence`, donne une valeur 0–1 reflétant ta certitude
  réelle d'avoir lu correctement (qualité OCR, ambiguïté). Sois honnête : un OCR
  douteux sur le montant → confidence.total_amount bas.
- confidence.overall = ta confiance globale que ce JSON est exploitable.

CONTRÔLE DE COHÉRENCE (à signaler dans extraction_notes, ne pas corriger)
- Si total_amount_incl_tax ≠ excl_tax + vat_amount (à 0.05 près) → note-le.
- Si period_end < period_start → note-le et mets period_* à null.

Schéma JSON cible :
<colle ici le schéma de la section 2>
```

### Few-shot (2 exemples à inclure dans le prompt)

Ajouter 2 exemples courts couvrant un cas énergie et un cas télécom améliore nettement la fiabilité. Exemple condensé :

```
EXEMPLE — Entrée OCR :
"EDF Facture d'électricité  Client: M. Martin 75011
Période du 01/01/2026 au 28/02/2026  Conso 542 kWh
Total TTC: 128,47 € dont TVA 21,41 €  Échéance 15/03/2026
Offre Tarif Bleu - Heures Creuses"

EXEMPLE — Sortie JSON :
{"schema_version":"1.0","document_type":"facture","category":"electricite",
"provider":{"name":"EDF","raw_name":"EDF"},
"customer":{"name":"M. Martin","postal_code":"75011","contract_number":null},
"billing":{"currency":"EUR","total_amount_incl_tax":128.47,"total_amount_excl_tax":107.06,
"vat_amount":21.41,"issue_date":null,"due_date":"2026-03-15",
"period_start":"2026-01-01","period_end":"2026-02-28"},
"contract":{"plan_name":"Tarif Bleu","subscription_monthly":null,
"engagement_end_date":null,"option_type":"heures_creuses"},
"consumption":{"energy_kwh":542,"data_go":null,"unit_price_kwh":null},
"line_items":[],
"confidence":{"overall":0.92,"total_amount":0.97,"provider":0.99,"period":0.95},
"extraction_notes":null}
```

---

## 4. Validation côté serveur (après le LLM)

À implémenter en TypeScript/Dart côté backend. Ne jamais afficher un résultat sans être passé par là.

```
function validate(extracted):
  errors = []

  # 1. JSON conforme au schéma (zod / json_schema) — sinon rejet + re-try
  # 2. Montant cohérent
  if all present(incl_tax, excl_tax, vat):
     if |incl_tax - (excl_tax + vat)| > 0.05: errors.push("vat_mismatch")
  # 3. Dates plausibles
  if period_end < period_start: nullify(period_*); errors.push("bad_period")
  if any date < 2015 or > today+1an: nullify(date); errors.push("date_outlier")
  # 4. Montant plausible (garde-fou anti-OCR)
  if total_amount_incl_tax <= 0 or > 100000: flag("amount_outlier")
  # 5. Seuil de confiance
  if confidence.total_amount < 0.6: status = "needs_review"
```

### Stratégie de re-try
1. Si JSON invalide ou `confidence.overall < 0.5` → relancer **une fois** avec température 0 + consigne « JSON précédent invalide, corrige ».
2. Si toujours faible → marquer la facture `needs_review` et proposer à l'utilisateur de **confirmer/corriger manuellement** le montant et le fournisseur (1 écran simple). Ces corrections alimentent un jeu de tests.

---

## 5. Coût & latence (à surveiller pour le MVP)

- Préférer **un seul appel LLM** par facture (extraction). La catégorisation est incluse, pas un appel séparé.
- On envoie l'image directement à un modèle vision (**Gemini**, ce qu'on utilise ; ou GPT-4o/Claude) qui lit la facture **sans OCR séparé** — pipeline plus simple. Gemini Flash est rapide et a un **palier gratuit** (Google AI Studio). À benchmarker sur 30–50 vraies factures (éval §7).
- Mettre en cache : ne jamais ré-extraire deux fois le même document (hash de l'image).

---

## 6. Confidentialité (rappel critique)

- Anonymiser avant envoi au LLM quand possible : masquer nom complet, adresse précise, n° de contrat (les remplacer par des placeholders, les ré-injecter côté app). Le **code postal** suffit pour la comparaison marché — pas besoin de l'adresse complète.
- Activer l'option « pas d'entraînement sur les données » du fournisseur d'API. **Le moteur utilise Google Gemini** (Google AI Studio) : sur l'API payante / Vertex AI, Google n'utilise pas les données pour entraîner ses modèles — à confirmer selon l'offre (le palier gratuit AI Studio peut différer).
- Stocker l'image chiffrée, accès via RLS (voir schéma BDD).

---

## 7. Évaluation continue (indispensable)

Constituer un **golden set** de 30→200 factures réelles annotées à la main (par catégorie). Mesurer à chaque changement de prompt :
- Exactitude du `total_amount_incl_tax` (le KPI n°1).
- Exactitude `provider` et `category`.
- Taux de `needs_review`.

Tout changement de prompt qui fait baisser l'exactitude du montant est rejeté.
