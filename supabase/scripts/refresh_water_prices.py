#!/usr/bin/env python3
"""Prix de l'eau par département depuis les fichiers officiels SISPEA (OFB).

Remplace l'API Hub'Eau « Indicateurs des services », fermée le 10 sept. 2026.
Les fichiers « Détail tarifaire » de l'observatoire SISPEA donnent, service par
service : le département, la population desservie et le prix TTC au m³ pour
120 m³ (D102.0 eau potable, D204.0 assainissement collectif).

Prix d'un département = moyenne pondérée par la population des services
(eau potable) + idem (assainissement collectif). Mêmes garde-fous que
_shared/water_prices.ts : composante 0,2–8 €/m³, total 1–12 €/m³, au moins
3 services. Rien n'est écrit si moins de 50 départements sont fiables.

Lancé chaque mois par .github/workflows/water-prices.yml (trop lourd pour une
Edge Function : ~30 Mo de fichiers Excel). Sans SUPABASE_ACCESS_TOKEN, affiche
le résultat sans rien écrire.

Usage : python3 refresh_water_prices.py [--dry-run]
"""
import datetime as dt
import json
import os
import sys
import urllib.error
import urllib.request

import xlrd

BASE = "https://www.services.eaufrance.fr/documents/tarifsDescriptions"
PROJECT_REF = os.environ.get("PROJECT_REF", "uwdmdgzjbkxhxyrwpjqe")
COMPONENT = (0.2, 8.0)
TOTAL = (1.0, 12.0)
MIN_SERVICES = 3
MIN_DEPTS = 50


def dept_code(raw: str) -> str | None:
    """'001' -> '01', '02A'/'02B' -> '20', '971' -> '97' (comme deptFromCommune)."""
    s = str(raw).strip().upper()
    if len(s) == 3 and s[0] == "0":
        s = s[1:]
    if s in ("2A", "2B"):
        return "20"
    if s.startswith("97") or s.startswith("98"):
        return "97"
    return s if len(s) == 2 and s.isdigit() else None


def download(name: str) -> bytes | None:
    req = urllib.request.Request(f"{BASE}/{name}", headers={"User-Agent": "Mozilla/5.0"})
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            data = r.read()
    except urllib.error.URLError as e:
        print(f"  {name} : indisponible ({e})")
        return None
    if not data.startswith(b"\xd0\xcf\x11\xe0"):  # en-tête d'un .xls
        print(f"  {name} : pas un fichier Excel")
        return None
    return data


def weighted_means(data: bytes, indicator: str) -> dict[str, float]:
    book = xlrd.open_workbook(file_contents=data, on_demand=True)
    sheet = book.sheet_by_name("Détail tarifaire")
    head = sheet.row_values(0)
    i_dept = 0
    i_val = head.index(indicator)
    i_pop = next(i for i, h in enumerate(head) if str(h).startswith("Pop de l'entité"))
    acc: dict[str, list[float]] = {}
    for r in range(1, sheet.nrows):
        row = sheet.row_values(r)
        dept = dept_code(row[i_dept])
        try:
            value = float(row[i_val])
        except (TypeError, ValueError):
            continue
        if not dept or not COMPONENT[0] <= value <= COMPONENT[1]:
            continue
        try:
            pop = float(row[i_pop]) if row[i_pop] not in ("", None) else 1.0
        except (TypeError, ValueError):
            pop = 1.0
        pop = max(pop, 1.0)
        a = acc.setdefault(dept, [0.0, 0.0, 0])
        a[0] += value * pop
        a[1] += pop
        a[2] += 1
    return {d: a[0] / a[1] for d, a in acc.items() if a[2] >= MIN_SERVICES}


def prices_for(year: int) -> dict[str, float] | None:
    print(f"Exercice {year} :")
    aep = download(f"tarifs_AEP_{year}.xls")
    ac = download(f"tarifs_AC_{year}.xls")
    if not aep or not ac:
        return None
    eau = weighted_means(aep, "D102.0")
    assainissement = weighted_means(ac, "D204.0")
    out = {}
    for dept, e in eau.items():
        a = assainissement.get(dept)
        if a is None:
            continue
        total = round(e + a, 2)
        if TOTAL[0] <= total <= TOTAL[1]:
            out[dept] = total
    print(f"  {len(out)} départements fiables")
    return out if len(out) >= MIN_DEPTS else None


def run_sql(sql: str) -> None:
    token = os.environ["SUPABASE_ACCESS_TOKEN"]
    req = urllib.request.Request(
        f"https://api.supabase.com/v1/projects/{PROJECT_REF}/database/query",
        data=json.dumps({"query": sql}).encode(),
        method="POST",
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        print(f"Écriture : HTTP {r.status}")


def main() -> int:
    dry = "--dry-run" in sys.argv or not os.environ.get("SUPABASE_ACCESS_TOKEN")
    this_year = dt.date.today().year
    for year in (this_year, this_year - 1, this_year - 2):
        prices = prices_for(year)
        if prices:
            break
    else:
        print("Aucun exercice exploitable : rien d'écrit.")
        return 1

    today = dt.date.today().isoformat()
    source = (f"SISPEA (OFB), fichiers « Détail tarifaire » {year} : D102.0 + D204.0, "
              f"moyenne pondérée par la population des services du département (auto, {today})")
    values = ",\n".join(
        f"  ('eau', '{d}', 'unit_price_m3', {p:.2f}, null, '{today}', '{source}')"
        for d, p in sorted(prices.items())
    )
    sql = (
        "begin;\n"
        "delete from market_prices where category = 'eau' and metric = 'unit_price_m3' "
        "and region_code <> 'FR';\n"
        "insert into market_prices (category, region_code, metric, avg_value, p25_value, valid_from, source) values\n"
        f"{values};\n"
        "commit;"
    )
    sample = ", ".join(f"{d}: {prices[d]}" for d in ("75", "13", "49", "33", "69") if d in prices)
    print(f"Exercice {year}, {len(prices)} départements. Exemples : {sample}")
    if dry:
        print("Mode essai : rien d'écrit.")
        return 0
    run_sql(sql)
    return 0


if __name__ == "__main__":
    sys.exit(main())
