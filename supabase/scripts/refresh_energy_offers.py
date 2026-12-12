"""Importe les offres d'électricité du comparateur officiel (Médiateur national de l'énergie).

Source : jeu « Offres de fourniture d'électricité relevées chaque semaine (particuliers) »,
data.gouv.fr, Licence Ouverte 2.0. On garde le dernier relevé, réseau Enedis (95 % des
foyers), et on remplace les lignes précédentes. Rien n'est écrit si le fichier paraît
incomplet (moins de 500 lignes ou moins de 10 fournisseurs).
Variables : SUPABASE_ACCESS_TOKEN, PROJECT_REF.
"""
import csv
import io
import json
import os
import sys
import urllib.request

URL = "https://boncourant.fr/data/offres-fourniture-electricite/offres-particuliers.csv"
PROJECT_REF = os.environ.get("PROJECT_REF", "uwdmdgzjbkxhxyrwpjqe")


def num(v: str):
    v = (v or "").strip().replace(",", ".")
    try:
        return float(v) if v else None
    except ValueError:
        return None


def sql_str(s) -> str:
    return "null" if s is None else "'" + str(s).replace("'", "''") + "'"


def sql_num(n) -> str:
    return "null" if n is None else repr(n)


def rows_for_latest(text: str):
    rows = list(csv.DictReader(io.StringIO(text)))
    if not rows:
        return None, []
    last = max(r["date_releve"] for r in rows)
    keep = []
    for r in rows:
        if r["date_releve"] != last or r["reseau"] != "enedis":
            continue
        sub = num(r["abonnement_mensuel_ttc_eur"])
        kva = num(r["puissance_kva"])
        if sub is None or kva is None or r["option"] not in ("base", "hp_hc"):
            continue
        base, hp, hc = num(r["prix_kwh_base_ttc_eur"]), num(r["prix_kwh_hp_ttc_eur"]), num(r["prix_kwh_hc_ttc_eur"])
        if r["option"] == "base" and base is None:
            continue
        if r["option"] == "hp_hc" and (hp is None or hc is None):
            continue
        # prix aberrants : on écarte la ligne
        if any(p is not None and not 0.05 < p < 1 for p in (base, hp, hc)) or not 0 < sub < 400:
            continue
        keep.append(r | {"_sub": sub, "_kva": int(kva), "_base": base, "_hp": hp, "_hc": hc})
    return last, keep


def run_sql(sql: str) -> None:
    req = urllib.request.Request(
        f"https://api.supabase.com/v1/projects/{PROJECT_REF}/database/query",
        data=json.dumps({"query": sql}).encode(),
        headers={"Authorization": f"Bearer {os.environ['SUPABASE_ACCESS_TOKEN']}", "Content-Type": "application/json",
                 "User-Agent": "myfakt-energy-offers"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=120) as r:
        r.read()


def main() -> int:
    req = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=180) as r:
        text = r.read().decode("utf-8")
    last, rows = rows_for_latest(text)
    providers = {r["fournisseur"] for r in rows}
    print(f"Relevé du {last} : {len(rows)} offres Enedis, {len(providers)} fournisseurs")
    if len(rows) < 500 or len(providers) < 10:
        print("Fichier incomplet : rien n'est écrit, les offres précédentes restent.")
        return 1
    for i in range(0, len(rows), 800):
        values = ",\n".join(
            "(" + ", ".join([
                sql_str(r["fournisseur"]), sql_str(r["offre"]), str(r["_kva"]), sql_str(r["option"]),
                sql_str(r["type_prix"] or None), "true" if r["offre_verte"] == "true" else "false",
                sql_num(num(r["part_verte_pct"]) and int(num(r["part_verte_pct"]))),
                sql_num(r["_sub"]), sql_num(r["_base"]), sql_num(r["_hp"]), sql_num(r["_hc"]),
                sql_num(num(r["trv_abonnement_mensuel_ttc_eur"])), sql_num(num(r["trv_prix_kwh_base_ttc_eur"])),
                sql_num(num(r["trv_prix_kwh_hp_ttc_eur"])), sql_num(num(r["trv_prix_kwh_hc_ttc_eur"])),
                sql_str(last),
            ]) + ")"
            for r in rows[i:i + 800]
        )
        run_sql(
            "insert into energy_offers (provider, offer, kva, option, price_type, green, green_pct, sub_month, "
            "kwh_base, kwh_hp, kwh_hc, trv_sub_month, trv_kwh_base, trv_kwh_hp, trv_kwh_hc, surveyed_on) values\n"
            + values + ";"
        )
    # Une fois le nouveau relevé écrit en entier, on retire les anciens (et un éventuel double import).
    run_sql(f"delete from energy_offers where energy = 'electricite' and (surveyed_on < {sql_str(last)} "
            f"or imported_at < (select max(imported_at) - interval '10 minutes' from energy_offers where energy = 'electricite'));")
    print("Offres écrites.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
