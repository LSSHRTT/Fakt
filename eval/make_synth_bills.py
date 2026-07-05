#!/usr/bin/env python3
"""
Génère un golden set SYNTHÉTIQUE : de fausses factures françaises réalistes
(mise en page crédible, montants cohérents) avec leur vérité terrain annotée.

Pourquoi synthétique ? Aucune donnée personnelle -> images committables et
utilisables en CI (contrairement aux vraies factures, gitignorées). Couvre les
catégories qui manquaient au golden set : eau, banque, énergie duale, santé,
échéancier (énergie sans kWh), internet, habitation, mobile.

Usage :
    python eval/make_synth_bills.py
    -> eval/synth/*.png + eval/golden_set_synth.json

Évaluation (plomberie sans réseau) :
    python eval/run_extraction.py eval/golden_set_synth.json out.json --mock
Évaluation LIVE (nécessite GEMINI_API_KEY) :
    python eval/run_extraction.py eval/golden_set_synth.json preds.json --base-dir eval
    python eval/evaluate.py eval/golden_set_synth.json preds.json --gate 0.9
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(ROOT, "synth")
W, H = 1240, 1754  # ~A4 150 dpi

INK = (28, 34, 44)
GREY = (110, 120, 132)
LINE = (208, 214, 222)


def font(name, size):
    return ImageFont.truetype(rf"C:\Windows\Fonts\{name}", size)


F_BRAND = font("arialbd.ttf", 54)
F_TITLE = font("arialbd.ttf", 40)
F_H = font("arialbd.ttf", 28)
F_BODY = font("arial.ttf", 27)
F_SMALL = font("arial.ttf", 22)
F_TOTAL = font("arialbd.ttf", 38)


def eur(v):
    return f"{v:,.2f} €".replace(",", " ").replace(".", ",")


def render_bill(spec):
    img = Image.new("RGB", (W, H), (255, 255, 255))
    d = ImageDraw.Draw(img)

    # Bandeau fournisseur
    d.rectangle([0, 0, W, 130], fill=spec["accent"])
    d.text((60, 36), spec["provider"], font=F_BRAND, fill=(255, 255, 255))
    tw = d.textlength(spec["doc_type_label"], font=F_H)
    d.text((W - 60 - tw, 50), spec["doc_type_label"], font=F_H, fill=(255, 255, 255))

    # Métadonnées (gauche) + client (droite)
    y = 180
    for k, v in spec["meta"]:
        d.text((60, y), k, font=F_SMALL, fill=GREY)
        d.text((360, y), v, font=F_BODY, fill=INK)
        y += 44
    cy = 180
    for line in ["M. Jean DUPONT", "12 rue des Lilas", "49000 ANGERS"]:
        d.text((820, cy), line, font=F_BODY, fill=INK)
        cy += 40

    # Titre
    y = max(y, cy) + 40
    d.text((60, y), spec["title"], font=F_TITLE, fill=INK)
    y += 80

    # Tableau des lignes
    d.line([60, y, W - 60, y], fill=INK, width=3)
    d.text((70, y + 12), "Détail", font=F_H, fill=INK)
    tw = d.textlength("Montant TTC", font=F_H)
    d.text((W - 70 - tw, y + 12), "Montant TTC", font=F_H, fill=INK)
    y += 62
    d.line([60, y, W - 60, y], fill=LINE, width=2)
    for label, sub, amount in spec["lines"]:
        y += 22
        d.text((70, y), label, font=F_BODY, fill=INK)
        if amount is not None:
            a = eur(amount)
            d.text((W - 70 - d.textlength(a, font=F_BODY), y), a, font=F_BODY, fill=INK)
        if sub:
            y += 36
            d.text((70, y), sub, font=F_SMALL, fill=GREY)
        y += 44
        d.line([60, y, W - 60, y], fill=LINE, width=1)

    # Bloc total
    y += 46
    d.rounded_rectangle([60, y, W - 60, y + 110], radius=14, outline=spec["accent"], width=4)
    d.text((85, y + 34), spec["total_label"], font=F_H, fill=INK)
    a = eur(spec["total"])
    d.text((W - 90 - d.textlength(a, font=F_TOTAL), y + 28), a, font=F_TOTAL, fill=spec["accent"])
    y += 140
    if spec.get("vat_note"):
        d.text((60, y), spec["vat_note"], font=F_SMALL, fill=GREY)
        y += 40
    for note in spec.get("notes", []):
        d.text((60, y), note, font=F_SMALL, fill=GREY)
        y += 36

    # Pied de page
    d.line([60, H - 110, W - 60, H - 110], fill=LINE, width=2)
    d.text((60, H - 90), spec["footer"], font=F_SMALL, fill=GREY)

    return img


# ---------------------------------------------------------------------------
# Spécifications des 8 factures (montants COHÉRENTS, annotés dans `expected`).
# ---------------------------------------------------------------------------
BILLS = [
    {
        "id": "synth_eau_veolia_001",
        "spec": {
            "provider": "VEOLIA EAU", "accent": (0, 106, 168),
            "doc_type_label": "FACTURE", "title": "Facture d'eau et d'assainissement",
            "meta": [("N° de facture", "F-2026-088412"), ("Date d'émission", "05/07/2026"),
                     ("Période", "du 01/01/2026 au 30/06/2026"), ("Contrat", "C-778-90231")],
            "lines": [
                ("Abonnement eau potable (part fixe)", None, 24.00),
                ("Consommation eau potable", "58 m³ × 2,31 €/m³", 133.98),
                ("Assainissement collectif", "58 m³ × 2,42 €/m³", 140.36),
                ("Redevances agence de l'eau", None, 21.50),
            ],
            "total_label": "Montant à payer TTC", "total": 319.84,
            "vat_note": "dont TVA (5,5 % et 10 %) : 16,45 €",
            "notes": ["Prélèvement automatique le 20/07/2026."],
            "footer": "Veolia Eau — Service client : 09 69 32 35 29 — www.eau.veolia.fr",
        },
        "expected": {"category": "eau", "provider_name": "Veolia",
                     "total_amount_incl_tax": 319.84,
                     "period_start": "2026-01-01", "period_end": "2026-06-30",
                     "water_m3": 58},
    },
    {
        "id": "synth_banque_bnp_001",
        "spec": {
            "provider": "BNP PARIBAS", "accent": (0, 128, 96),
            "doc_type_label": "RELEVÉ ANNUEL", "title": "Récapitulatif annuel des frais bancaires",
            "meta": [("Compte", "N° 30004 00512 00021547896"), ("Date d'édition", "15/01/2026"),
                     ("Période", "du 01/01/2025 au 31/12/2025")],
            "lines": [
                ("Cotisation carte Visa Premier", None, 134.00),
                ("Frais de tenue de compte", None, 30.00),
                ("Commissions d'intervention", "3 opérations", 22.50),
            ],
            "total_label": "Total des frais perçus en 2025", "total": 186.50,
            "notes": ["Document établi en application de l'article L.314-7 du Code monétaire et financier."],
            "footer": "BNP Paribas — SA au capital de 2 468 663 292 € — bnpparibas.fr",
        },
        "expected": {"category": "banque", "provider_name": "BNP Paribas",
                     "total_amount_incl_tax": 186.50,
                     "period_start": "2025-01-01", "period_end": "2025-12-31"},
    },
    {
        "id": "synth_duale_engie_001",
        "spec": {
            "provider": "ENGIE", "accent": (0, 170, 255),
            "doc_type_label": "FACTURE", "title": "Facture d'électricité et de gaz naturel",
            "meta": [("N° de facture", "10442896350"), ("Date d'émission", "03/06/2026"),
                     ("Période", "du 01/05/2026 au 31/05/2026"), ("Offre", "Duo Énergie Garantie")],
            "lines": [
                ("Électricité — abonnement", None, 13.60),
                ("Électricité — consommation", "245 kWh × 0,1935 €/kWh", 47.41),
                ("Gaz naturel — abonnement", None, 9.80),
                ("Gaz naturel — consommation", "890 kWh × 0,1082 €/kWh", 96.30),
            ],
            "total_label": "Montant à payer TTC", "total": 167.11,
            "vat_note": "dont TVA : 21,04 €",
            "notes": ["Prélèvement automatique le 15/06/2026."],
            "footer": "ENGIE — SA au capital de 2 435 285 011 € — particuliers.engie.fr",
        },
        "expected": {"category": "energie_duale", "provider_name": "Engie",
                     "total_amount_incl_tax": 167.11,
                     "period_start": "2026-05-01", "period_end": "2026-05-31",
                     "plan_name": "Duo Énergie Garantie"},
    },
    {
        "id": "synth_sante_harmonie_001",
        "spec": {
            "provider": "HARMONIE MUTUELLE", "accent": (226, 0, 116),
            "doc_type_label": "APPEL DE COTISATION", "title": "Complémentaire santé — appel de cotisation",
            "meta": [("N° adhérent", "A-2298-56104"), ("Date d'émission", "25/05/2026"),
                     ("Période", "du 01/06/2026 au 30/06/2026"), ("Garantie", "Santé Essentiel 2")],
            "lines": [
                ("Cotisation complémentaire santé", "1 adulte", 54.30),
            ],
            "total_label": "Montant à régler", "total": 54.30,
            "notes": ["Cotisation exonérée de TVA (art. 261 C du CGI).",
                      "Prélèvement le 05/06/2026."],
            "footer": "Harmonie Mutuelle — mutuelle soumise au livre II du Code de la mutualité",
        },
        "expected": {"category": "assurance_sante", "provider_name": "Harmonie Mutuelle",
                     "total_amount_incl_tax": 54.30,
                     "period_start": "2026-06-01", "period_end": "2026-06-30",
                     "subscription_monthly": 54.30},
    },
    {
        "id": "synth_echeancier_edf_001",
        "spec": {
            "provider": "EDF", "accent": (0, 84, 160),
            "doc_type_label": "ÉCHÉANCIER", "title": "Échéancier de mensualisation — électricité",
            "meta": [("N° de contrat", "1-89B-455210"), ("Date d'édition", "10/07/2026"),
                     ("Période couverte", "du 01/08/2026 au 30/06/2027"), ("Offre", "Tarif Bleu")],
            "lines": [
                ("Mensualité (prélevée le 5 de chaque mois)", "11 mensualités d'août 2026 à juin 2027", 95.00),
                ("Facture de régularisation", "juillet 2027, selon consommation réelle", None),
            ],
            "total_label": "Montant prélevé chaque mois", "total": 95.00,
            "notes": ["Vos mensualités sont calculées d'après votre consommation estimée.",
                      "Aucun relevé de consommation sur ce document."],
            "footer": "EDF — SA au capital de 2 084 365 041 € — edf.fr",
        },
        "expected": {"category": "electricite", "provider_name": "EDF",
                     "total_amount_incl_tax": 95.00,
                     "subscription_monthly": 95.00,
                     "plan_name": "Tarif Bleu"},
    },
    {
        "id": "synth_box_free_001",
        "spec": {
            "provider": "FREE", "accent": (204, 0, 0),
            "doc_type_label": "FACTURE", "title": "Facture Freebox",
            "meta": [("N° de facture", "F20260601-8845123"), ("Date d'émission", "01/06/2026"),
                     ("Période", "du 01/06/2026 au 30/06/2026"), ("Identifiant Freebox", "fbx87542201")],
            "lines": [
                ("Abonnement Freebox Pop", "Internet fibre + TV + téléphonie", 29.99),
                ("Option multi-TV", None, 1.99),
            ],
            "total_label": "Montant à payer TTC", "total": 31.98,
            "vat_note": "dont TVA (10 % et 20 %) : 5,05 €",
            "footer": "Free SAS — 8 rue de la Ville-l'Évêque, 75008 Paris — free.fr",
        },
        "expected": {"category": "telecom_internet", "provider_name": "Free",
                     "total_amount_incl_tax": 31.98,
                     "period_start": "2026-06-01", "period_end": "2026-06-30",
                     "subscription_monthly": 29.99, "plan_name": "Freebox Pop"},
    },
    {
        "id": "synth_mrh_maif_001",
        "spec": {
            "provider": "MAIF", "accent": (200, 16, 46),
            "doc_type_label": "AVIS D'ÉCHÉANCE", "title": "Assurance habitation — avis d'échéance",
            "meta": [("N° de sociétaire", "2 456 789 K"), ("Date d'édition", "20/07/2026"),
                     ("Période de garantie", "du 01/09/2026 au 31/08/2027"),
                     ("Logement assuré", "Appartement T3 — 49000 Angers")],
            "lines": [
                ("Cotisation assurance habitation", "Formule confort, responsabilité civile incluse", 232.85),
                ("Taxe attentats", None, 6.50),
                ("Taxes d'assurance", None, 7.37),
            ],
            "total_label": "Cotisation annuelle TTC", "total": 246.72,
            "notes": ["À défaut de résiliation, votre contrat est reconduit automatiquement (loi Chatel)."],
            "footer": "MAIF — société d'assurance mutuelle à cotisations variables — maif.fr",
        },
        "expected": {"category": "assurance_habitation", "provider_name": "MAIF",
                     "total_amount_incl_tax": 246.72,
                     "period_start": "2026-09-01", "period_end": "2027-08-31"},
    },
    {
        "id": "synth_mobile_sosh_001",
        "spec": {
            "provider": "SOSH", "accent": (255, 102, 0),
            "doc_type_label": "FACTURE", "title": "Facture mobile",
            "meta": [("N° de facture", "S2026-06-4471820"), ("Date d'émission", "02/06/2026"),
                     ("Période", "du 01/06/2026 au 30/06/2026"), ("N° de ligne", "06 12 34 56 78")],
            "lines": [
                ("Forfait Sosh 40 Go", "Appels/SMS/MMS illimités + 40 Go", 11.99),
            ],
            "total_label": "Montant à payer TTC", "total": 11.99,
            "vat_note": "dont TVA (20 %) : 2,00 €",
            "footer": "Sosh — une marque d'Orange SA — sosh.fr",
        },
        "expected": {"category": "telecom_mobile", "provider_name": "Sosh",
                     "total_amount_incl_tax": 11.99,
                     "period_start": "2026-06-01", "period_end": "2026-06-30",
                     "subscription_monthly": 11.99, "data_go": 40,
                     "plan_name": "Forfait Sosh 40 Go"},
    },
]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    cases = []
    for b in BILLS:
        img = render_bill(b["spec"])
        path = os.path.join(OUT_DIR, b["id"] + ".png")
        img.save(path, optimize=True)
        cases.append({
            "id": b["id"],
            "category": b["expected"]["category"],
            "image": f"synth/{b['id']}.png",
            "source": "facture SYNTHÉTIQUE générée (make_synth_bills.py) — aucune donnée personnelle",
            "expected": b["expected"],
        })
        print(f"{b['id']}.png")

    golden = {
        "_comment": ("Golden set SYNTHÉTIQUE (généré par make_synth_bills.py). Factures fictives "
                     "réalistes, montants cohérents, zéro donnée personnelle -> committable et "
                     "utilisable en CI. Complète (ne remplace pas) les vraies factures annotées."),
        "cases": cases,
    }
    out = os.path.join(ROOT, "golden_set_synth.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(golden, f, ensure_ascii=False, indent=2)
    print(f"\n{len(cases)} cas -> {out}")


if __name__ == "__main__":
    main()
