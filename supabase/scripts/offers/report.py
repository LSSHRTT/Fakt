"""Récapitulatif des offres mobiles (lecture seule, via l'API Management Supabase)."""
import json, os, urllib.request

def q(sql):
    req = urllib.request.Request(
        f"https://api.supabase.com/v1/projects/{os.environ['PROJECT_REF']}/database/query",
        data=json.dumps({"query": sql}).encode(), method="POST",
        headers={"Authorization": f"Bearer {os.environ['SUPABASE_ACCESS_TOKEN']}",
                 "content-type": "application/json", "user-agent": "fakt-offers-report"})
    return json.load(urllib.request.urlopen(req))

print("=== Offres actives (les moins chères d'abord, par volume) ===")
for r in q("""select provider, name, monthly_price, promo_months, price_after_promo,
                     coalesce(data_go::text,'illimité') as data, network, commitment_months,
                     checked_at::date as releve
              from market_offers where active and category='telecom_mobile'
              order by data_go nulls first, monthly_price"""):
    promo = f" ({r['promo_months']} mois, puis {r['price_after_promo']} €)" if r["price_after_promo"] else ""
    print(f"{r['data']:>9} Go | {r['monthly_price']:>6} €{promo} | {r['provider']} — {r['name']} | "
          f"{r['network'] or ''} | engagement {r['commitment_months']} | {r['releve']}")

print("\n=== Pages du dernier relevé : offres lues par l'IA ===")
for r in q("""select provider, result from offer_pages where category='telecom_mobile'
              and fetched_at > now() - interval '2 days' order by fetched_at"""):
    res = r["result"] or {}
    print(f"--- {r['provider']} : lues {res.get('read')}, gardées {res.get('kept')}, erreur {res.get('error')}")
    for o in res.get("raw") or []:
        print("    ", json.dumps(o, ensure_ascii=False))
