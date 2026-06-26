#!/usr/bin/env python3
"""
Harnais d'évaluation de l'extraction Fakt (docs/01 §7).

Compare les sorties du moteur d'extraction (contrat v1.0) à un golden set
annoté à la main, et calcule les métriques clés — la plus importante étant
l'exactitude du montant TTC.

Usage :
    python3 evaluate.py golden_set.example.json predictions.example.json
    python3 evaluate.py golden.json preds.json --amount-tol 0.01 --gate 0.95

Sortie : rapport lisible + code retour non nul si le KPI montant passe sous le
seuil --gate (utile en CI pour bloquer une régression de prompt).
"""
import argparse
import json
import sys
from datetime import date


# ---------- Accès tolérant aux champs (prédiction = contrat v1.0) ----------
def get(pred, path, default=None):
    cur = pred
    for key in path.split("."):
        if not isinstance(cur, dict) or key not in cur:
            return default
        cur = cur[key]
    return cur


def norm_provider(name):
    return (name or "").strip().lower()


def amounts_match(expected, predicted, tol):
    if expected is None:
        return predicted is None
    if predicted is None:
        return False
    return abs(float(expected) - float(predicted)) <= tol


def values_equal(expected, predicted):
    """Égalité tolérante pour champs non monétaires (nombres ~ , texte casefold)."""
    if expected is None:
        return predicted is None
    if isinstance(expected, (int, float)) and isinstance(predicted, (int, float)):
        return abs(expected - predicted) <= max(0.01, abs(expected) * 0.001)
    return str(expected).strip().casefold() == str(predicted).strip().casefold()


# ---------- Évaluation ----------
def evaluate(golden, predictions, amount_tol, review_threshold):
    cases = golden["cases"]
    rows, totals = [], {
        "n": 0, "amount_ok": 0, "amount_evaluable": 0,
        "provider_ok": 0, "category_ok": 0,
        "period_ok": 0, "period_evaluable": 0,
        "needs_review": 0, "missing_pred": 0,
    }
    by_cat = {}

    for case in cases:
        cid = case["id"]
        exp = case["expected"]
        pred = predictions.get(cid)
        totals["n"] += 1
        cat = exp.get("category", "?")
        c = by_cat.setdefault(cat, {"n": 0, "amount_ok": 0, "amount_evaluable": 0})
        c["n"] += 1

        if pred is None:
            totals["missing_pred"] += 1
            rows.append((cid, cat, "—", "PREDICTION MANQUANTE"))
            continue

        # Montant (KPI #1)
        exp_amount = exp.get("total_amount_incl_tax")
        pred_amount = get(pred, "billing.total_amount_incl_tax")
        amt_ok = amounts_match(exp_amount, pred_amount, amount_tol)
        if exp_amount is not None:
            totals["amount_evaluable"] += 1
            c["amount_evaluable"] += 1
            if amt_ok:
                totals["amount_ok"] += 1
                c["amount_ok"] += 1

        # Fournisseur
        prov_ok = norm_provider(exp.get("provider_name")) == norm_provider(get(pred, "provider.name"))
        totals["provider_ok"] += int(prov_ok)

        # Catégorie
        cat_ok = exp.get("category") == pred.get("category")
        totals["category_ok"] += int(cat_ok)

        # Période
        if exp.get("period_start") is not None or exp.get("period_end") is not None:
            totals["period_evaluable"] += 1
            per_ok = (values_equal(exp.get("period_start"), get(pred, "billing.period_start"))
                      and values_equal(exp.get("period_end"), get(pred, "billing.period_end")))
            totals["period_ok"] += int(per_ok)

        # needs_review (confiance faible)
        conf_amount = get(pred, "confidence.total_amount", 1.0)
        if conf_amount < review_threshold:
            totals["needs_review"] += 1

        flags = []
        if not amt_ok and exp_amount is not None:
            flags.append(f"montant {pred_amount}≠{exp_amount}")
        if not prov_ok:
            flags.append("fournisseur")
        if not cat_ok:
            flags.append(f"catégorie={pred.get('category')}")
        status = "OK" if not flags else "ERREUR: " + ", ".join(flags)
        rows.append((cid, cat, "review" if conf_amount < review_threshold else "", status))

    return rows, totals, by_cat


def pct(num, den):
    return (100.0 * num / den) if den else 0.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("golden")
    ap.add_argument("predictions")
    ap.add_argument("--amount-tol", type=float, default=0.01,
                    help="tolérance absolue sur le montant (€), défaut 0.01")
    ap.add_argument("--review-threshold", type=float, default=0.6,
                    help="seuil de confidence.total_amount sous lequel = needs_review")
    ap.add_argument("--gate", type=float, default=None,
                    help="exactitude montant minimale (0-1) ; sinon code retour 1")
    args = ap.parse_args()

    with open(args.golden, encoding="utf-8") as f:
        golden = json.load(f)
    with open(args.predictions, encoding="utf-8") as f:
        predictions = json.load(f)["predictions"]

    rows, t, by_cat = evaluate(golden, predictions, args.amount_tol, args.review_threshold)

    print(f"\nFakt — Rapport d'évaluation extraction   ({date.today().isoformat()})")
    print("=" * 64)
    print(f"{'ID':<22}{'Catégorie':<18}{'Flag':<8}Résultat")
    print("-" * 64)
    for cid, cat, flag, status in rows:
        print(f"{cid:<22}{cat:<18}{flag:<8}{status}")

    print("\nMÉTRIQUES GLOBALES")
    print("-" * 64)
    amt_acc = pct(t["amount_ok"], t["amount_evaluable"]) / 100
    print(f"  Exactitude MONTANT (KPI #1) : {t['amount_ok']}/{t['amount_evaluable']} "
          f"= {amt_acc*100:.1f}%")
    print(f"  Exactitude fournisseur      : {pct(t['provider_ok'], t['n']):.1f}%")
    print(f"  Exactitude catégorie        : {pct(t['category_ok'], t['n']):.1f}%")
    print(f"  Exactitude période          : {pct(t['period_ok'], t['period_evaluable']):.1f}%")
    print(f"  Taux needs_review           : {pct(t['needs_review'], t['n']):.1f}%")
    if t["missing_pred"]:
        print(f"  ⚠️  Prédictions manquantes   : {t['missing_pred']}")

    print("\nEXACTITUDE MONTANT PAR CATÉGORIE")
    print("-" * 64)
    for cat, c in sorted(by_cat.items()):
        print(f"  {cat:<22}{c['amount_ok']}/{c['amount_evaluable']} "
              f"= {pct(c['amount_ok'], c['amount_evaluable']):.1f}%")

    if args.gate is not None:
        print("\n" + "=" * 64)
        if amt_acc < args.gate:
            print(f"❌ ÉCHEC : exactitude montant {amt_acc*100:.1f}% < seuil {args.gate*100:.1f}%")
            sys.exit(1)
        print(f"✅ OK : exactitude montant {amt_acc*100:.1f}% ≥ seuil {args.gate*100:.1f}%")
    print()


if __name__ == "__main__":
    main()
