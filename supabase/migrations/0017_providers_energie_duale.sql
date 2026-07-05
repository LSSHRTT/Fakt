-- ============ Offres énergie duale (élec + gaz sur un même contrat) ============
-- Trou de couverture : les factures duales (très courantes — EDF, Engie…)
-- n'avaient AUCUN provider -> zéro offre affichée au scan. Même règle d'or que
-- 0008/0012/0016 : fournisseurs RÉELS proposant une offre duale, sites
-- officiels, aucun prix inventé.
-- NB : pas de référence market_prices pour la duale (deux énergies sur une
-- facture, pas de métrique unitaire honnête) -> la comparaison reste
-- indisponible avec message explicite, mais les offres s'affichent.
-- Idempotent : on conflict (name, category) do update (colonnes d'offre).

insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('EDF',           'energie_duale', 'https://www.edf.fr',            null,                            'Élec + gaz (offres duales)',  false, 'Site officiel'),
  ('Engie',         'energie_duale', 'https://particuliers.engie.fr', 'https://particuliers.engie.fr', 'Duo élec + gaz',              false, 'Site officiel'),
  ('TotalEnergies', 'energie_duale', 'https://www.totalenergies.fr',  'https://www.totalenergies.fr',  'Offre duale élec + gaz',      true,  'Site officiel'),
  ('EkWateur',      'energie_duale', 'https://www.ekwateur.fr',       'https://www.ekwateur.fr',       'Élec + gaz renouvelables',    false, 'Site officiel'),
  ('Vattenfall',    'energie_duale', 'https://www.vattenfall.fr',     'https://www.vattenfall.fr',     'Élec + gaz Éco',              false, 'Site officiel'),
  ('Wekiwi',        'energie_duale', 'https://wekiwi.fr',             'https://wekiwi.fr',             'Duo digital forfaitisé',      false, 'Site officiel'),
  ('Ilek',          'energie_duale', 'https://ilek.fr',               'https://ilek.fr',               'Élec verte + biométhane',     false, 'Site officiel'),
  ('OHM Énergie',   'energie_duale', 'https://www.ohm-energie.com',   'https://www.ohm-energie.com',   'Duo élec + gaz',              false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();
