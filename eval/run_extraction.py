#!/usr/bin/env python3
"""
Orchestrateur du golden set : fait tourner le moteur d'extraction sur chaque
facture annotée et produit un fichier predictions.json prêt pour evaluate.py.

Il rejoue le MÊME prompt et le MÊME outil structuré que l'Edge Function
extract-bill (docs/01), afin que l'évaluation reflète le comportement réel.

Chaque cas du golden set doit pointer vers une image :
    { "id": "...", "image": "images/edf_001.jpg", "category": "...", "expected": {...} }

Usage :
    export ANTHROPIC_API_KEY=sk-ant-...
    python3 run_extraction.py golden_set.json predictions.json
    python3 run_extraction.py golden_set.json predictions.json --model claude-sonnet-4-6

    # Test de la plomberie sans réseau (génère des prédictions factices) :
    python3 run_extraction.py golden_set.example.json out.json --mock

Puis :
    python3 evaluate.py golden_set.json predictions.json --gate 0.95
"""
import argparse
import base64
import json
import mimetypes
import os
import sys
import urllib.request


# --- Prompt & outil : miroir de supabase/functions/extract-bill/index.ts ---
CATEGORIES = [
    "electricite", "gaz", "energie_duale", "telecom_mobile", "telecom_internet",
    "assurance_auto", "assurance_habitation", "assurance_sante", "banque", "eau", "autre",
]

# ⚠️ Doit rester le MIROIR EXACT de supabase/functions/extract-bill/index.ts
# (SYSTEM_PROMPT + EXTRACT_TOOL). Toute divergence fausse l'évaluation du KPI #1.
SYSTEM_PROMPT = """Tu es un moteur d'extraction de données de factures pour l'application Fakt.
Ta seule tâche : convertir l'image d'UNE facture en un objet JSON conforme au schéma de l'outil.
RÈGLES ABSOLUES
1. N'invente JAMAIS de valeur. Information absente/illisible/ambiguë -> null.
2. Recopie les montants exactement. Ne calcule un montant que si trivial et justifié, sinon null.
3. Ne traduis pas les noms propres (fournisseur, plan).
NORMALISATION
- Montants : nombre décimal, point décimal, sans symbole, positif ("1 234,56 €" -> 1234.56).
- Dates : ISO YYYY-MM-DD.
- currency : "EUR" par défaut.
- category : déduite des indices (kWh->énergie, Go/forfait->télécom mobile, prime/sinistre->assurance), sinon "autre".
CONFIANCE : chaque champ de confidence reflète ta certitude réelle (0-1), sois honnête.
COHÉRENCE : si total TTC != HT + TVA (à 0.05 près) ou period_end < period_start, signale-le dans extraction_notes."""

SAVE_BILL_TOOL = {
    "name": "save_bill",
    "description": "Enregistre les données extraites de la facture.",
    "input_schema": {
        "type": "object",
        "properties": {
            "schema_version": {"type": "string", "enum": ["1.0"]},
            "document_type": {"type": "string", "enum": ["facture", "echeancier", "releve", "autre"]},
            "category": {"type": "string", "enum": CATEGORIES},
            "provider": {"type": "object"},
            "customer": {"type": "object"},
            "billing": {"type": "object"},
            "contract": {"type": "object"},
            "consumption": {"type": "object"},
            "line_items": {"type": "array"},
            "confidence": {"type": "object"},
            "extraction_notes": {"type": ["string", "null"]},
        },
        "required": ["schema_version", "category", "billing", "confidence"],
    },
}


def call_anthropic(image_b64, media_type, model):
    """Appelle l'API Anthropic en forçant l'outil save_bill. Retourne le dict input."""
    api_key = os.environ.get("ANTHROPIC_API_KEY")
    if not api_key:
        raise RuntimeError("ANTHROPIC_API_KEY manquant dans l'environnement")

    payload = {
        "model": model,
        "max_tokens": 1500,
        "temperature": 0,
        "system": SYSTEM_PROMPT,
        "tools": [SAVE_BILL_TOOL],
        "tool_choice": {"type": "tool", "name": "save_bill"},
        "messages": [{
            "role": "user",
            "content": [
                {"type": "image", "source": {"type": "base64",
                                             "media_type": media_type, "data": image_b64}},
                {"type": "text", "text": "Extrais les données de cette facture via l'outil save_bill."},
            ],
        }],
    }
    req = urllib.request.Request(
        "https://api.anthropic.com/v1/messages",
        data=json.dumps(payload).encode(),
        headers={
            "x-api-key": api_key,
            "anthropic-version": "2023-06-01",
            "content-type": "application/json",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read())
    for block in data.get("content", []):
        if block.get("type") == "tool_use":
            return block["input"]
    raise RuntimeError("Pas de tool_use dans la réponse")


def mock_prediction(case):
    """Recopie l'attendu en prédiction (pour tester la plomberie sans réseau)."""
    exp = case["expected"]
    return {
        "schema_version": "1.0",
        "category": exp.get("category", "autre"),
        "provider": {"name": exp.get("provider_name")},
        "billing": {
            "total_amount_incl_tax": exp.get("total_amount_incl_tax"),
            "period_start": exp.get("period_start"),
            "period_end": exp.get("period_end"),
        },
        "contract": {"plan_name": exp.get("plan_name"),
                     "subscription_monthly": exp.get("subscription_monthly")},
        "consumption": {"energy_kwh": exp.get("energy_kwh"), "data_go": exp.get("data_go")},
        "confidence": {"overall": 0.9, "total_amount": 0.9},
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("golden")
    ap.add_argument("output")
    ap.add_argument("--model", default="claude-sonnet-4-6")
    ap.add_argument("--base-dir", default=".",
                    help="dossier racine des chemins d'image du golden set")
    ap.add_argument("--mock", action="store_true",
                    help="ne pas appeler l'API : génère des prédictions factices")
    args = ap.parse_args()

    with open(args.golden, encoding="utf-8") as f:
        golden = json.load(f)

    predictions, errors = {}, 0
    for case in golden["cases"]:
        cid = case["id"]
        try:
            if args.mock:
                predictions[cid] = mock_prediction(case)
                print(f"[mock] {cid}")
                continue
            img_path = os.path.join(args.base_dir, case["image"])
            with open(img_path, "rb") as imgf:
                raw = imgf.read()
            media_type = mimetypes.guess_type(img_path)[0] or "image/jpeg"
            b64 = base64.b64encode(raw).decode()
            predictions[cid] = call_anthropic(b64, media_type, args.model)
            print(f"[ok]   {cid}")
        except Exception as e:
            errors += 1
            print(f"[ERR]  {cid}: {e}", file=sys.stderr)

    with open(args.output, "w", encoding="utf-8") as f:
        json.dump({"predictions": predictions}, f, ensure_ascii=False, indent=2)

    print(f"\n{len(predictions)} prédictions écrites dans {args.output} "
          f"({errors} erreur(s)).")
    if errors:
        sys.exit(1)


if __name__ == "__main__":
    main()
