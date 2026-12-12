"""Récapitulatif des offres mobiles et box (lecture seule, via l'API Management Supabase)."""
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

print("\n=== Box internet actives (les moins chères d'abord) ===")
for r in q("""select provider, name, monthly_price, promo_months, price_after_promo, tech, speed_mbps, tv,
                     setup_fee, commitment_months, checked_at::date as releve
              from market_offers where active and category='telecom_internet' order by monthly_price"""):
    promo = f" ({r['promo_months']} mois, puis {r['price_after_promo']} €)" if r["price_after_promo"] else ""
    print(f"{r['monthly_price']:>6} €{promo} | {r['provider']} — {r['name']} | {r['tech']} {r['speed_mbps'] or '?'} Mb/s | "
          f"TV {r['tv']} | frais {r['setup_fee']} | engagement {r['commitment_months']} | {r['releve']}")

print("\n=== Pages box du dernier relevé ===")
for r in q("""select provider, result from offer_pages where category='telecom_internet'
              and fetched_at > now() - interval '2 days' order by fetched_at"""):
    res = r["result"] or {}
    print(f"--- {r['provider']} : lues {res.get('read')}, gardées {res.get('kept')}, erreur {res.get('error')}")
    for o in res.get("raw") or []:
        print("    ", json.dumps(o, ensure_ascii=False))

print("\n=== Gaz : offres actives (zone 1, TTC) ===")
for r in q("""select provider, offer, min_kwh, max_kwh, sub_year, kwh_price, price_type, checked_at::date as releve
              from gas_offers where active order by provider, offer, min_kwh"""):
    print(f"{r['provider']} — {r['offer']} | {r['min_kwh']}-{r['max_kwh'] or '∞'} kWh | {r['sub_year']} €/an | "
          f"{r['kwh_price']} €/kWh | {r['price_type'] or ''} | {r['releve']}")

print("\n=== Pages gaz du dernier relevé ===")
for r in q("""select provider, url, result from offer_pages where category='gaz'
              and fetched_at > now() - interval '2 days' order by fetched_at"""):
    res = r["result"] or {}
    print(f"--- {r['provider']} {r['url']} : lues {res.get('read')}, gardées {res.get('kept')}, erreur {res.get('error')}")
    for o in res.get("raw") or []:
        print("    ", json.dumps(o, ensure_ascii=False))
