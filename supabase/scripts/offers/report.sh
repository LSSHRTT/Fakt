#!/usr/bin/env bash
# Récapitulatif des offres mobiles actives (et des pages du dernier relevé) — lecture seule.
set -euo pipefail
q() {
  curl -s -X POST "https://api.supabase.com/v1/projects/${PROJECT_REF}/database/query" \
    -H "Authorization: Bearer ${SUPABASE_ACCESS_TOKEN}" -H "content-type: application/json" \
    --data "$(python3 -c 'import json,sys; print(json.dumps({"query": sys.argv[1]}))' "$1")"
}
echo "=== Offres actives (les moins chères d'abord) ==="
q "select provider, name, monthly_price, promo_months, price_after_promo,
          coalesce(data_go::text,'illimité') as data, network, commitment_months, checked_at::date as releve
   from market_offers where active and category='telecom_mobile'
   order by data_go nulls first, monthly_price" \
 | python3 -c '
import json,sys
for r in json.load(sys.stdin):
    promo = f" ({r[\"promo_months\"]} mois, puis {r[\"price_after_promo\"]} €)" if r["price_after_promo"] else ""
    print(f"{r[\"data\"]:>9} Go | {r[\"monthly_price\"]:>6} €{promo} | {r[\"provider\"]} — {r[\"name\"]} | {r[\"network\"] or \"\"} | engagement {r[\"commitment_months\"]} | {r[\"releve\"]}")'
echo
echo "=== Pages du dernier relevé : offres lues par l'IA et écartées ==="
q "select provider, result from offer_pages
   where category='telecom_mobile' and fetched_at > now() - interval '2 days' order by fetched_at" \
 | python3 -c '
import json,sys
for r in json.load(sys.stdin):
    res = r["result"] or {}
    print(f"--- {r[\"provider\"]} : lues {res.get(\"read\")}, gardées {res.get(\"kept\")}, erreur {res.get(\"error\")}")
    for o in res.get("raw") or []:
        print("    ", json.dumps(o, ensure_ascii=False))'
