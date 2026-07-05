-- ============================================================================
-- 0018 — Catalogue de fournisseurs ÉLARGI (couverture nationale France) +
--        catégorie ÉNERGIE DUALE.
-- ----------------------------------------------------------------------------
-- Objectif : sur CHAQUE scan, proposer de vraies alternatives partout en France.
--
-- RÈGLE D'OR (docs/04 §4) : NE JAMAIS inventer de valeur.
--   • Les noms de fournisseurs et sites officiels sont des FAITS (vérifiables).
--   • `monthly_price` reste NULL (aucun tarif inventé ; le pipeline
--     d'affiliation / de sourcing le remplira).
--   • `offer_label` = descripteur d'offre (type), pas un prix.
--   • ⚠️ Les URL doivent être VÉRIFIÉES avant production (disponibilité, marque
--     encore active) : cette migration reflète l'état connu du marché FR 2026.
--
-- Idempotent : `on conflict (name, category) do update`.
-- EAU : volontairement NON seedée (monopole local, pas de changement possible).
-- ============================================================================

-- ---- Électricité (opérateurs supplémentaires, changement libre & gratuit) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Engie',         'electricite', 'https://particuliers.engie.fr', 'https://particuliers.engie.fr', 'Élec Référence / Verte', false, 'Site officiel'),
  ('EkWateur',      'electricite', 'https://www.ekwateur.fr',       'https://www.ekwateur.fr',       'Électricité renouvelable', false, 'Site officiel'),
  ('Vattenfall',    'electricite', 'https://www.vattenfall.fr',     'https://www.vattenfall.fr',     'Élec Éco / Fixe',        false, 'Site officiel'),
  ('Wekiwi',        'electricite', 'https://www.wekiwi.fr',         'https://www.wekiwi.fr',         'Forfait avec remise',    false, 'Site officiel'),
  ('ilek',          'electricite', 'https://www.ilek.fr',           'https://www.ilek.fr',           'Élec verte locale',      false, 'Site officiel'),
  ('Enercoop',      'electricite', 'https://www.enercoop.fr',       null,                            'Élec 100% renouvelable', false, 'Site officiel'),
  ('Sowee',         'electricite', 'https://www.sowee.fr',          'https://www.sowee.fr',          'Offre pilotée (EDF)',    false, 'Site officiel'),
  ('Elmy',          'electricite', 'https://www.elmy.fr',           'https://www.elmy.fr',           'Élec française',         false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Gaz (opérateurs supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Butagaz',       'gaz', 'https://www.butagaz.fr',        'https://www.butagaz.fr',        'Gaz naturel',            false, 'Site officiel'),
  ('Gaz de Bordeaux','gaz','https://www.gazdebordeaux.fr',  'https://www.gazdebordeaux.fr',  'Gaz Ajustable',          false, 'Site officiel'),
  ('Sowee',         'gaz', 'https://www.sowee.fr',          'https://www.sowee.fr',          'Gaz (EDF)',              false, 'Site officiel'),
  ('Wekiwi',        'gaz', 'https://www.wekiwi.fr',         'https://www.wekiwi.fr',         'Gaz forfait remise',     false, 'Site officiel'),
  ('Mint Energie',  'gaz', 'https://www.mint-energie.com',  'https://www.mint-energie.com',  'Gaz Online',             false, 'Site officiel'),
  ('ilek',          'gaz', 'https://www.ilek.fr',           'https://www.ilek.fr',           'Biométhane',             false, 'Site officiel'),
  ('Alterna',       'gaz', 'https://www.alterna-energie.fr','https://www.alterna-energie.fr','Gaz français',           false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Énergie duale (élec + gaz d'un même fournisseur) — NOUVELLE couverture ----
-- Une facture « duale » n'a pas (encore) de référence prix combinée sourcée →
-- pas de comparaison chiffrée, mais on affiche de vraies offres duales.
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('TotalEnergies', 'energie_duale', 'https://www.totalenergies.fr',  'https://www.totalenergies.fr',  'Offre duale élec + gaz', true,  'Site officiel'),
  ('Engie',         'energie_duale', 'https://particuliers.engie.fr', 'https://particuliers.engie.fr', 'Élec + Gaz',             false, 'Site officiel'),
  ('EDF',           'energie_duale', 'https://www.edf.fr',            null,                            'Élec + Gaz',             false, 'Site officiel'),
  ('EkWateur',      'energie_duale', 'https://www.ekwateur.fr',       'https://www.ekwateur.fr',       'Élec + Gaz renouvelables', false, 'Site officiel'),
  ('OHM Énergie',   'energie_duale', 'https://www.ohm-energie.com',   'https://www.ohm-energie.com',   'Élec + Gaz',             false, 'Site officiel'),
  ('Vattenfall',    'energie_duale', 'https://www.vattenfall.fr',     'https://www.vattenfall.fr',     'Élec + Gaz',             false, 'Site officiel'),
  ('Mint Energie',  'energie_duale', 'https://www.mint-energie.com',  'https://www.mint-energie.com',  'Élec + Gaz Online',      false, 'Site officiel'),
  ('ilek',          'energie_duale', 'https://www.ilek.fr',           'https://www.ilek.fr',           'Élec + Gaz verts',       false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Télécom mobile (opérateurs & MVNO nationaux supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Orange',          'telecom_mobile', 'https://www.orange.fr',          'https://www.orange.fr',          'Forfait mobile',        false, 'Site officiel'),
  ('SFR',             'telecom_mobile', 'https://www.sfr.fr',             'https://www.sfr.fr',             'Forfait mobile',        false, 'Site officiel'),
  ('Bouygues Telecom','telecom_mobile', 'https://www.bouyguestelecom.fr', 'https://www.bouyguestelecom.fr', 'Forfait mobile',        false, 'Site officiel'),
  ('La Poste Mobile', 'telecom_mobile', 'https://www.lapostemobile.fr',   'https://www.lapostemobile.fr',   'Forfait sans engagement', false, 'Site officiel'),
  ('NRJ Mobile',      'telecom_mobile', 'https://www.nrjmobile.fr',       'https://www.nrjmobile.fr',       'Forfait Woot / éco',    false, 'Site officiel'),
  ('Auchan Télécom',  'telecom_mobile', 'https://www.auchantelecom.fr',   'https://www.auchantelecom.fr',   'Forfait sans engagement', false, 'Site officiel'),
  ('Cdiscount Mobile','telecom_mobile', 'https://www.cdiscount-mobile.com','https://www.cdiscount-mobile.com','Forfait éco',          false, 'Site officiel'),
  ('Réglo Mobile',    'telecom_mobile', 'https://www.reglomobile.fr',     'https://www.reglomobile.fr',     'Forfait Leclerc',       false, 'Site officiel'),
  ('Syma Mobile',     'telecom_mobile', 'https://www.symamobile.com',     'https://www.symamobile.com',     'Forfait international',  false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Télécom internet (box — acteurs nationaux supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('La Poste Mobile', 'telecom_internet', 'https://www.lapostemobile.fr', 'https://www.lapostemobile.fr', 'Box internet',      false, 'Site officiel'),
  ('Coriolis',        'telecom_internet', 'https://www.coriolis.com',     'https://www.coriolis.com',     'Box fibre',         false, 'Site officiel'),
  ('Nordnet',         'telecom_internet', 'https://www.nordnet.com',      'https://www.nordnet.com',      'Internet satellite/4G', false, 'Site officiel'),
  ('Videofutur',      'telecom_internet', 'https://www.videofutur.fr',    'https://www.videofutur.fr',    'Box fibre',         false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Assurance auto (assureurs & mutuelles nationaux supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('AXA',              'assurance_auto', 'https://www.axa.fr',            'https://www.axa.fr',            'Auto',                false, 'Site officiel'),
  ('Allianz',          'assurance_auto', 'https://www.allianz.fr',        'https://www.allianz.fr',        'Auto',                false, 'Site officiel'),
  ('Matmut',           'assurance_auto', 'https://www.matmut.fr',         'https://www.matmut.fr',         'Auto',                false, 'Site officiel'),
  ('MACIF',            'assurance_auto', 'https://www.macif.fr',          'https://www.macif.fr',          'Auto',                false, 'Site officiel'),
  ('GMF',              'assurance_auto', 'https://www.gmf.fr',            'https://www.gmf.fr',            'Auto',                false, 'Site officiel'),
  ('Groupama',         'assurance_auto', 'https://www.groupama.fr',       'https://www.groupama.fr',       'Auto',                false, 'Site officiel'),
  ('MAAF',             'assurance_auto', 'https://www.maaf.fr',           'https://www.maaf.fr',           'Auto',                false, 'Site officiel'),
  ('L''olivier Assurance','assurance_auto','https://www.lolivier.fr',     'https://www.lolivier.fr',       'Auto en ligne',       false, 'Site officiel'),
  ('Amaguiz',          'assurance_auto', 'https://www.amaguiz.com',       'https://www.amaguiz.com',       'Auto en ligne',       false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Assurance habitation (supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Matmut',           'assurance_habitation', 'https://www.matmut.fr',      'https://www.matmut.fr',      'Habitation',        false, 'Site officiel'),
  ('MACIF',            'assurance_habitation', 'https://www.macif.fr',       'https://www.macif.fr',       'Habitation',        false, 'Site officiel'),
  ('GMF',              'assurance_habitation', 'https://www.gmf.fr',         'https://www.gmf.fr',         'Habitation',        false, 'Site officiel'),
  ('Groupama',         'assurance_habitation', 'https://www.groupama.fr',    'https://www.groupama.fr',    'Habitation',        false, 'Site officiel'),
  ('MAAF',             'assurance_habitation', 'https://www.maaf.fr',        'https://www.maaf.fr',        'Habitation',        false, 'Site officiel'),
  ('Allianz',          'assurance_habitation', 'https://www.allianz.fr',     'https://www.allianz.fr',     'Habitation',        false, 'Site officiel'),
  ('Direct Assurance', 'assurance_habitation', 'https://www.direct-assurance.fr','https://www.direct-assurance.fr','Habitation en ligne', false, 'Site officiel'),
  ('Lemonade',         'assurance_habitation', 'https://www.lemonade.com/fr',null,                          'Habitation digitale', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Assurance santé / mutuelle (supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Aésio Mutuelle',   'assurance_sante', 'https://www.aesio.fr',        'https://www.aesio.fr',        'Complémentaire santé', false, 'Site officiel'),
  ('Apivia',           'assurance_sante', 'https://www.apivia.fr',       'https://www.apivia.fr',       'Santé',                false, 'Site officiel'),
  ('Swiss Life',       'assurance_sante', 'https://www.swisslife.fr',    'https://www.swisslife.fr',    'Santé individuelle',   false, 'Site officiel'),
  ('AXA',              'assurance_sante', 'https://www.axa.fr',          'https://www.axa.fr',          'Santé',                false, 'Site officiel'),
  ('Groupama',         'assurance_sante', 'https://www.groupama.fr',     'https://www.groupama.fr',     'Santé',                false, 'Site officiel'),
  ('La Mutuelle Générale','assurance_sante','https://www.lamutuellegenerale.fr','https://www.lamutuellegenerale.fr','Complémentaire santé', false, 'Site officiel'),
  ('Matmut',           'assurance_sante', 'https://www.matmut.fr',       'https://www.matmut.fr',       'Santé',                false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Banque (banques en ligne / néobanques — frais réduits, supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Nickel',   'banque', 'https://nickel.eu',            null, 'Compte pour tous (buraliste)', false, 'Site officiel'),
  ('bunq',     'banque', 'https://www.bunq.com/fr',      null, 'Compte mobile',                false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();
