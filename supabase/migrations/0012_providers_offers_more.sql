-- ============ Enrichissement des sources d'offres (vague 2) ============
-- Ajoute davantage de fournisseurs RÉELS (sites officiels vérifiés) pour couvrir
-- plus largement chaque catégorie switchable. Même règle d'or que 0008 :
--   • noms + sites officiels = FAITS vérifiables ;
--   • `monthly_price` reste NULL (aucun tarif inventé — rempli plus tard par le
--     pipeline d'affiliation/rafraîchissement) ;
--   • `offer_label` = descripteur d'offre, pas un prix.
--   • EAU : toujours pas d'offre « changer » (monopole local) — non seedée.
-- Idempotent : on conflict (name, category) do update (colonnes d'offre).

-- ---- Électricité (offres de marché supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Engie',       'electricite', 'https://particuliers.engie.fr', 'https://particuliers.engie.fr', 'Élec Énergie Garantie',        false, 'Site officiel'),
  ('Ilek',        'electricite', 'https://ilek.fr',               'https://ilek.fr',               'Élec verte française',         false, 'Site officiel'),
  ('Wekiwi',      'electricite', 'https://wekiwi.fr',             'https://wekiwi.fr',             'Offre digitale forfaitisée',   false, 'Site officiel'),
  ('Elmy',        'electricite', 'https://elmy.fr',               'https://elmy.fr',               'Élec verte au juste prix',     false, 'Site officiel'),
  ('Enercoop',    'electricite', 'https://www.enercoop.fr',       'https://www.enercoop.fr',       'Coopérative 100% renouvelable',false, 'Site officiel'),
  ('Iberdrola',   'electricite', 'https://www.iberdrola.fr',      'https://www.iberdrola.fr',      'Élec verte',                   false, 'Site officiel'),
  ('EkWateur',    'electricite', 'https://www.ekwateur.fr',       'https://www.ekwateur.fr',       'Élec renouvelable',            false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Gaz (offres supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Ilek',        'gaz', 'https://ilek.fr',    'https://ilek.fr',    'Biométhane français', false, 'Site officiel'),
  ('Wekiwi',      'gaz', 'https://wekiwi.fr',  'https://wekiwi.fr',  'Gaz forfaitisé',      false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Télécom mobile (les 3 grands + MVNO supplémentaires) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Orange',           'telecom_mobile', 'https://www.orange.fr',           'https://www.orange.fr',           'Forfait Orange',            false, 'Site officiel'),
  ('SFR',              'telecom_mobile', 'https://www.sfr.fr',              'https://www.sfr.fr',              'Forfait SFR',               false, 'Site officiel'),
  ('Bouygues Telecom', 'telecom_mobile', 'https://www.bouyguestelecom.fr',  'https://www.bouyguestelecom.fr',  'Forfait Sensation',         false, 'Site officiel'),
  ('La Poste Mobile',  'telecom_mobile', 'https://www.lapostemobile.fr',    'https://www.lapostemobile.fr',    'Forfait sans engagement',   false, 'Site officiel'),
  ('NRJ Mobile',       'telecom_mobile', 'https://www.nrjmobile.fr',        'https://www.nrjmobile.fr',        'Forfait sans engagement',   false, 'Site officiel'),
  ('Cdiscount Mobile', 'telecom_mobile', 'https://cdiscountmobile.cdiscount.com', 'https://cdiscountmobile.cdiscount.com', 'Forfait pas cher',    false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Assurance auto (mutuelles/assureurs historiques) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Matmut',   'assurance_auto', 'https://www.matmut.fr',   'https://www.matmut.fr',   'Assurance auto', false, 'Site officiel'),
  ('Macif',    'assurance_auto', 'https://www.macif.fr',    'https://www.macif.fr',    'Assurance auto', false, 'Site officiel'),
  ('GMF',      'assurance_auto', 'https://www.gmf.fr',      'https://www.gmf.fr',      'Assurance auto', false, 'Site officiel'),
  ('Groupama', 'assurance_auto', 'https://www.groupama.fr', 'https://www.groupama.fr', 'Assurance auto', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Assurance habitation ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Matmut',   'assurance_habitation', 'https://www.matmut.fr',      'https://www.matmut.fr',      'Habitation',        false, 'Site officiel'),
  ('Macif',    'assurance_habitation', 'https://www.macif.fr',       'https://www.macif.fr',       'Habitation',        false, 'Site officiel'),
  ('GMF',      'assurance_habitation', 'https://www.gmf.fr',         'https://www.gmf.fr',         'Habitation',        false, 'Site officiel'),
  ('Groupama', 'assurance_habitation', 'https://www.groupama.fr',    'https://www.groupama.fr',    'Habitation',        false, 'Site officiel'),
  ('Lemonade', 'assurance_habitation', 'https://www.lemonade.com/fr',null,                          'MRH digitale',      false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Assurance santé / mutuelle (compléments) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Matmut', 'assurance_sante', 'https://www.matmut.fr', 'https://www.matmut.fr', 'Complémentaire santé', false, 'Site officiel'),
  ('Macif',  'assurance_sante', 'https://www.macif.fr',  'https://www.macif.fr',  'Complémentaire santé', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();
