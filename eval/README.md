# Évaluation de l'extraction (golden set)

> La fiabilité de l'extraction est le KPI n°1 de Fakt : si le montant lu est faux, toute l'analyse l'est. Ce dossier sert à **mesurer** cette fiabilité et à **bloquer les régressions** quand on modifie le prompt (docs/01).

## Fichiers
- `golden_set.example.json` — modèle du jeu annoté à la main (vérité terrain). À étoffer : 30→200 factures réelles anonymisées, équilibrées par catégorie.
- `predictions.example.json` — sorties du moteur d'extraction à évaluer, indexées par `id`.
- `evaluate.py` — compare prédictions vs golden et calcule les métriques.
- `run_extraction.py` — orchestre l'extraction sur le golden set (**miroir exact** du prompt et de l'outil d'`extract-bill`).
- `test_evaluate.py` — tests du harnais lui-même : `python -m unittest test_evaluate` (7 tests).

## Utilisation
```bash
# Évaluation simple
python3 evaluate.py golden_set.json predictions.json

# Avec barrière de non-régression (échec si exactitude montant < 95 %)
python3 evaluate.py golden_set.json predictions.json --gate 0.95

# Tolérance montant et seuil needs_review personnalisés
python3 evaluate.py golden.json preds.json --amount-tol 0.01 --review-threshold 0.6
```

## Comment produire `predictions.json`
Le script `run_extraction.py` automatise tout : pour chaque cas du golden set
(qui doit pointer vers une image via le champ `"image"`), il rejoue le **même
prompt et le même outil structuré** que l'Edge Function `extract-bill`, et écrit
les prédictions sous la clé `predictions`.

```bash
export GEMINI_API_KEY=...   # clé Google AI Studio (aistudio.google.com)
python3 run_extraction.py golden_set.json predictions.json --base-dir .
python3 evaluate.py golden_set.json predictions.json --gate 0.95

# Tester la chaîne sans réseau (prédictions factices) :
python3 run_extraction.py golden_set.example.json out.json --mock
```

Format d'un cas du golden set avec image :
```json
{ "id": "edf_001", "image": "images/edf_001.jpg", "category": "electricite", "expected": { ... } }
```

## Métriques
- **Exactitude montant (KPI #1)** — % de `total_amount_incl_tax` corrects (tolérance par défaut 0,01 €).
- **Exactitude fournisseur / catégorie / période**.
- **Taux `needs_review`** — part des factures à confiance faible (à minimiser sans sacrifier la justesse).
- Détail **par catégorie** pour repérer les points faibles (ex. télécom vs énergie).

## Process recommandé
1. Constituer le golden set à partir de **vraies factures** (anonymisées).
2. À chaque modification du prompt d'extraction : relancer `evaluate.py`.
3. **Règle d'or** : tout changement qui fait baisser l'exactitude du montant est rejeté. Brancher `--gate` en CI pour l'imposer automatiquement.
4. Réinjecter les erreurs corrigées par les utilisateurs (écran de correction) dans le golden set pour l'enrichir au fil du temps.
