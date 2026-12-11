#!/usr/bin/env python3
"""
Orchestrateur du golden set : fait tourner le moteur d'extraction sur chaque
facture annotée et produit un fichier predictions.json prêt pour evaluate.py.

Il rejoue le MÊME prompt et le MÊME outil structuré que l'Edge Function
extract-bill (docs/01), afin que l'évaluation reflète le comportement réel.

Chaque cas du golden set doit pointer vers une image :
    { "id": "...", "image": "images/edf_001.jpg", "category": "...", "expected": {...} }

Usage :
    export GEMINI_API_KEY=...         # clé Google AI Studio (aistudio.google.com)
    python3 run_extraction.py golden_set.json predictions.json
    python3 run_extraction.py golden_set.json predictions.json --model gemini-2.0-flash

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
# (SYSTEM_PROMPT + GEMINI_SCHEMA). Toute divergence fausse l'évaluation du KPI #1.
SYSTEM_PROMPT = """Tu es un moteur d'extraction de données de factures pour l'application Fakt.
Ta seule tâche : convertir l'image d'UNE facture en un objet JSON conforme au schéma demandé.
RÈGLES ABSOLUES
1. N'invente JAMAIS de valeur. Information absente/illisible/ambiguë -> null.
2. Recopie les montants exactement. Ne calcule un montant que si trivial et justifié, sinon null.
3. Ne traduis pas les noms propres (fournisseur, plan).
NORMALISATION
- Montants : nombre décimal, point décimal, sans symbole, positif ("1 234,56 €" -> 1234.56).
- Dates : ISO YYYY-MM-DD.
- currency : "EUR" par défaut.
CATÉGORISATION — choisis avec détermination, "autre" est un DERNIER recours :
- electricite : électricité seule (kWh, abonnement élec ; EDF, TotalEnergies, Engie élec, Octopus, ekWateur, Enercoop, Mint, Vattenfall, Alpiq, Ohm Énergie, Ilek…).
- gaz : gaz seul (kWh PCS, GRDF ; Engie, Gaz de Bordeaux…).
- energie_duale : UNE facture combinant électricité ET gaz.
- telecom_mobile : forfait mobile seul (Go, appels/SMS ; Orange, SFR, Bouygues, Free Mobile, Sosh, RED, B&You, Prixtel, YouPrice, Lebara, Syma, NRJ Mobile…).
- telecom_internet : box internet/fibre/ADSL, ou facture combinée box+mobile (Livebox, Freebox, Bbox, SFR Box…).
- assurance_auto : assurance d'un véhicule (auto, moto, scooter).
- assurance_habitation : assurance du logement / multirisque habitation (locataire ou propriétaire).
- assurance_sante : mutuelle / complémentaire santé (Harmonie, MGEN, Alan, Aésio, Malakoff Humanis, April…).
- banque : frais bancaires — relevé/récapitulatif annuel des frais, cotisation carte, tenue de compte (BNP, Crédit Agricole, Société Générale, CIC, Caisse d'Épargne, Banque Postale, BoursoBank, Fortuneo…).
- eau : eau / assainissement (m³ ; Veolia, Suez, SAUR, régie des eaux…).
- autre : SEULEMENT si rien ci-dessus ne convient (loyer, crèche, e-commerce, artisan…).
Indices : le nom/logo du fournisseur suffit souvent. Un échéancier ou un avis d'échéance appartient à la catégorie du service facturé (échéancier EDF -> electricite, avis d'échéance MAIF habitation -> assurance_habitation).
- document_type : "echeancier" pour un plan de mensualités, "releve" pour un relevé (ex. frais bancaires), sinon "facture".
CONFIANCE : chaque champ de confidence reflète ta certitude réelle (0-1), sois honnête.
COHÉRENCE : si total TTC != HT + TVA (à 0.05 près) ou period_end < period_start, signale-le dans extraction_notes."""

def _nul(t, **extra):
    return {"type": t, "nullable": True, **extra}

# Schéma de sortie JSON forcée (controlled generation Gemini) — miroir du contrat v1.0.
GEMINI_SCHEMA = {
    "type": "OBJECT",
    "properties": {
        "schema_version": {"type": "STRING", "enum": ["1.0"]},
        "document_type": {"type": "STRING", "enum": ["facture", "echeancier", "releve", "autre"]},
        "category": {"type": "STRING", "enum": CATEGORIES},
        "provider": {"type": "OBJECT", "properties": {"name": _nul("STRING"), "raw_name": _nul("STRING")}},
        "customer": {"type": "OBJECT", "properties": {
            "name": _nul("STRING"), "postal_code": _nul("STRING"), "contract_number": _nul("STRING")}},
        "billing": {"type": "OBJECT", "properties": {
            "currency": {"type": "STRING"}, "total_amount_incl_tax": _nul("NUMBER"),
            "total_amount_excl_tax": _nul("NUMBER"), "vat_amount": _nul("NUMBER"),
            "issue_date": _nul("STRING"), "due_date": _nul("STRING"),
            "period_start": _nul("STRING"), "period_end": _nul("STRING")}},
        "contract": {"type": "OBJECT", "properties": {
            "plan_name": _nul("STRING"), "subscription_monthly": _nul("NUMBER"),
            "engagement_end_date": _nul("STRING"),
            "option_type": _nul("STRING", enum=["base", "heures_creuses", "autre"])}},
        "consumption": {"type": "OBJECT", "properties": {
            "energy_kwh": _nul("NUMBER"), "data_go": _nul("NUMBER"), "unit_price_kwh": _nul("NUMBER"),
            "water_m3": _nul("NUMBER"), "data_unlimited": _nul("BOOLEAN")}},
        "line_items": {"type": "ARRAY", "items": {"type": "OBJECT", "properties": {
            "label": {"type": "STRING"}, "amount": {"type": "NUMBER"}}}},
        "confidence": {"type": "OBJECT", "properties": {
            "overall": {"type": "NUMBER"}, "total_amount": {"type": "NUMBER"},
            "provider": {"type": "NUMBER"}, "period": {"type": "NUMBER"}}},
        "extraction_notes": _nul("STRING"),
    },
    "required": ["schema_version", "document_type", "category", "provider", "customer",
                 "billing", "contract", "consumption", "confidence"],
}


def call_gemini(image_b64, media_type, model):
    """Appelle l'API Gemini (Google AI Studio) en sortie JSON forcée. Retourne le dict extrait."""
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        raise RuntimeError("GEMINI_API_KEY manquant dans l'environnement")

    payload = {
        "system_instruction": {"parts": [{"text": SYSTEM_PROMPT}]},
        "contents": [{
            "role": "user",
            "parts": [
                {"inline_data": {"mime_type": media_type, "data": image_b64}},
                {"text": "Extrais les données de cette facture au format JSON demandé."},
            ],
        }],
        "generationConfig": {
            "temperature": 0,
            "responseMimeType": "application/json",
            "responseSchema": GEMINI_SCHEMA,
        },
    }
    url = (f"https://generativelanguage.googleapis.com/v1beta/models/{model}"
           f":generateContent?key={api_key}")
    req = urllib.request.Request(
        url, data=json.dumps(payload).encode(),
        headers={"content-type": "application/json"}, method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read())
    parts = data.get("candidates", [{}])[0].get("content", {}).get("parts", [])
    if not parts or "text" not in parts[0]:
        raise RuntimeError("Réponse Gemini vide")
    return json.loads(parts[0]["text"])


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
        "consumption": {"energy_kwh": exp.get("energy_kwh"), "data_go": exp.get("data_go"),
                        "water_m3": exp.get("water_m3")},
        "confidence": {"overall": 0.9, "total_amount": 0.9},
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("golden")
    ap.add_argument("output")
    ap.add_argument("--model", default="gemini-2.0-flash")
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
            predictions[cid] = call_gemini(b64, media_type, args.model)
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
