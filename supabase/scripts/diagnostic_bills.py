"""Diagnostic (lecture seule) des dernières factures télécom analysées : ce que l'IA a lu.
N'affiche ni nom, ni adresse, ni numéro de contrat : seulement les champs utiles à la comparaison."""
import json, os, urllib.request

def q(sql):
    req = urllib.request.Request(
        f"https://api.supabase.com/v1/projects/{os.environ['PROJECT_REF']}/database/query",
        data=json.dumps({"query": sql}).encode(), method="POST",
        headers={"Authorization": f"Bearer {os.environ['SUPABASE_ACCESS_TOKEN']}",
                 "content-type": "application/json", "user-agent": "fakt-diagnostic"})
    return json.load(urllib.request.urlopen(req))

N = int(os.environ.get("NB", "8"))
rows = q(f"""select id, created_at::date as le, category, provider_raw_name, plan_name, subscription_monthly,
                    total_amount_incl_tax, data_go, data_unlimited, period_start, period_end,
                    raw_extraction->'consumption' as conso, raw_extraction->'line_items' as lignes,
                    raw_extraction->'contract' as contrat, extraction_notes, confidence_overall
             from bills where category in ('telecom_mobile','telecom_internet')
             order by created_at desc limit {N}""")
for r in rows:
    print("=" * 100)
    for k in ("le", "category", "provider_raw_name", "plan_name", "subscription_monthly", "total_amount_incl_tax",
              "data_go", "data_unlimited", "period_start", "period_end", "confidence_overall", "extraction_notes"):
        print(f"{k:>22} : {r.get(k)}")
    print(f"{'contrat':>22} : {json.dumps(r.get('contrat'), ensure_ascii=False)}")
    print(f"{'conso':>22} : {json.dumps(r.get('conso'), ensure_ascii=False)}")
    for li in (r.get("lignes") or []):
        print(f"{'':>22}   · {li.get('label')} : {li.get('amount')}")
