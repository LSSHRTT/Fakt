-- ============ Étend `providers` + enrichit massivement les sources ============
-- Objectif : proposer « les meilleures offres du moment » sur CHAQUE scan, même
-- quand l'utilisateur est déjà bien placé (compare-bill renvoie désormais les
-- offres quelle que soit l'économie — cf. _shared/comparison.ts:selectBestOffers).
--
-- Règle d'or (docs/04 §4) : NE JAMAIS inventer de valeur.
--   • Les noms de fournisseurs et sites officiels sont des FAITS (vérifiables).
--   • `monthly_price` reste NULL tant qu'un prix n'est pas sourcé/rafraîchi
--     (le pipeline d'affiliation le remplira) — on n'invente aucun tarif.
--   • `offer_label` est un DESCRIPTEUR d'offre (type de forfait), pas un prix.
--
-- Honnêteté produit :
--   • EAU = monopole local (régie/délégataire imposé par la commune). On ne peut
--     PAS en changer -> aucune offre « changer » pour l'eau (providers non seedés
--     en tant qu'offres switchables). On garde la catégorie pour l'analyse seule.
--   • On ne pousse une offre que là où le changement est réel et gratuit.

-- ---- Colonnes d'offre (idempotent) ----
alter table providers add column if not exists offer_label   text;
alter table providers add column if not exists monthly_price numeric(12,2);
alter table providers add column if not exists highlight     boolean not null default false;
alter table providers add column if not exists source        text;
alter table providers add column if not exists updated_at    timestamptz not null default now();

-- ---- Électricité (offres de marché, changement libre et gratuit) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('EDF',              'electricite', 'https://www.edf.fr',            null,                              'Tarif Bleu / offres marché', false, 'Site officiel'),
  ('TotalEnergies',    'electricite', 'https://www.totalenergies.fr',  'https://www.totalenergies.fr',    'Offre Verte / Heures Éco',   false, 'Site officiel'),
  ('Mint Energie',     'electricite', 'https://www.mint-energie.com',  'https://www.mint-energie.com',    'Online & Green',             false, 'Site officiel'),
  ('Octopus Energy',   'electricite', 'https://octopusenergy.fr',      'https://octopusenergy.fr',        'Éco-conso / Eco',            false, 'Site officiel'),
  ('OHM Énergie',      'electricite', 'https://www.ohm-energie.com',   'https://www.ohm-energie.com',     'Petite Conso / Classique',   false, 'Site officiel'),
  ('Alterna',          'electricite', 'https://www.alterna-energie.fr','https://www.alterna-energie.fr',  'Électricité 100% française', false, 'Site officiel'),
  ('La Bellenergie',   'electricite', 'https://labellenergie.fr',      'https://labellenergie.fr',        'Prudence / Constance',       false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Gaz ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Engie',            'gaz', 'https://particuliers.engie.fr', 'https://particuliers.engie.fr', 'Gaz Énergie Garantie', false, 'Site officiel'),
  ('TotalEnergies',    'gaz', 'https://www.totalenergies.fr',  'https://www.totalenergies.fr',  'Offre Gaz Vert',       false, 'Site officiel'),
  ('EkWateur',         'gaz', 'https://www.ekwateur.fr',       'https://www.ekwateur.fr',       'Gaz renouvelable',     false, 'Site officiel'),
  ('Vattenfall',       'gaz', 'https://www.vattenfall.fr',     'https://www.vattenfall.fr',     'Gaz Éco',              false, 'Site officiel'),
  ('OHM Énergie',      'gaz', 'https://www.ohm-energie.com',   'https://www.ohm-energie.com',   'Gaz Classique',        false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Télécom mobile (forfaits — changement gratuit, portabilité RIO) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Free Mobile',      'telecom_mobile', 'https://mobile.free.fr',        'https://mobile.free.fr',        'Forfait 5G data XXL',   true,  'Site officiel'),
  ('RED by SFR',       'telecom_mobile', 'https://red-by-sfr.fr',         'https://red-by-sfr.fr',         'Forfait sans engagement', false, 'Site officiel'),
  ('B&You',            'telecom_mobile', 'https://www.b-and-you.fr',      'https://www.b-and-you.fr',      'Forfait sans engagement', false, 'Site officiel'),
  ('Sosh',             'telecom_mobile', 'https://www.sosh.fr',           'https://www.sosh.fr',           'Forfait Sosh',          false, 'Site officiel'),
  ('Prixtel',          'telecom_mobile', 'https://www.prixtel.com',       'https://www.prixtel.com',       'Forfait ajustable',     false, 'Site officiel'),
  ('YouPrice',         'telecom_mobile', 'https://www.youprice.fr',       'https://www.youprice.fr',       'Le First / Le Smart',   false, 'Site officiel'),
  ('Lebara',           'telecom_mobile', 'https://www.lebara.fr',         'https://www.lebara.fr',         'Forfait national + intl', false, 'Site officiel'),
  ('Coriolis',         'telecom_mobile', 'https://www.coriolis.com',      'https://www.coriolis.com',      'Forfait sans engagement', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Télécom internet (box fibre/ADSL) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Free',             'telecom_internet', 'https://free.fr',                 'https://free.fr',                 'Freebox Pop / Ultra',  true,  'Site officiel'),
  ('SFR',              'telecom_internet', 'https://www.sfr.fr',              'https://www.sfr.fr',              'Box Fibre',            false, 'Site officiel'),
  ('Orange',           'telecom_internet', 'https://www.orange.fr',           'https://www.orange.fr',           'Livebox Fibre',        false, 'Site officiel'),
  ('Bouygues Telecom', 'telecom_internet', 'https://www.bouyguestelecom.fr',  'https://www.bouyguestelecom.fr',  'Bbox Fibre',           false, 'Site officiel'),
  ('RED by SFR',       'telecom_internet', 'https://red-by-sfr.fr',           'https://red-by-sfr.fr',           'Box sans engagement',  false, 'Site officiel'),
  ('Sosh',             'telecom_internet', 'https://www.sosh.fr',             'https://www.sosh.fr',             'Boîte Sosh Fibre',     false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Assurance auto ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('MAIF',             'assurance_auto', 'https://www.maif.fr',            'https://www.maif.fr',            'Assurance auto',        false, 'Site officiel'),
  ('Direct Assurance', 'assurance_auto', 'https://www.direct-assurance.fr','https://www.direct-assurance.fr','Auto en ligne',         false, 'Site officiel'),
  ('Leocare',          'assurance_auto', 'https://www.leocare.fr',         'https://www.leocare.fr',         'Auto 100% mobile',      false, 'Site officiel'),
  ('Lovys',            'assurance_auto', 'https://lovys.com',              'https://lovys.com',              'Auto flexible',         false, 'Site officiel'),
  ('Lemonade',         'assurance_auto', 'https://www.lemonade.com/fr',    null,                             'Assurance digitale',    false, 'Site officiel'),
  ('Ornikar Assurance','assurance_auto', 'https://www.ornikar.com',        'https://www.ornikar.com',        'Auto jeunes conducteurs', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Assurance habitation ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('MAIF',             'assurance_habitation', 'https://www.maif.fr',         'https://www.maif.fr',         'Habitation',            false, 'Site officiel'),
  ('AXA',              'assurance_habitation', 'https://www.axa.fr',          'https://www.axa.fr',          'Habitation',            false, 'Site officiel'),
  ('Luko',             'assurance_habitation', 'https://www.luko.eu',         'https://www.luko.eu',         'MRH 100% en ligne',     false, 'Site officiel'),
  ('Leocare',          'assurance_habitation', 'https://www.leocare.fr',      'https://www.leocare.fr',      'Habitation mobile',     false, 'Site officiel'),
  ('Lovys',            'assurance_habitation', 'https://lovys.com',           'https://lovys.com',           'Habitation flexible',   false, 'Site officiel'),
  ('Acheel',           'assurance_habitation', 'https://www.acheel.com',      'https://www.acheel.com',      'MRH au meilleur prix',  false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Assurance santé / mutuelle (changement libre, résiliation infra-annuelle) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Alan',             'assurance_sante', 'https://alan.com',                'https://alan.com',                'Mutuelle 100% en ligne', true,  'Site officiel'),
  ('April',            'assurance_sante', 'https://www.april.fr',            'https://www.april.fr',            'Santé modulable',        false, 'Site officiel'),
  ('Harmonie Mutuelle','assurance_sante', 'https://www.harmonie-mutuelle.fr','https://www.harmonie-mutuelle.fr','Complémentaire santé',   false, 'Site officiel'),
  ('MGEN',             'assurance_sante', 'https://www.mgen.fr',             'https://www.mgen.fr',             'Complémentaire santé',   false, 'Site officiel'),
  ('Malakoff Humanis', 'assurance_sante', 'https://www.malakoffhumanis.com', 'https://www.malakoffhumanis.com', 'Santé individuelle',     false, 'Site officiel'),
  ('Direct Assurance', 'assurance_sante', 'https://www.direct-assurance.fr', 'https://www.direct-assurance.fr', 'Santé en ligne',         false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- ---- Banque (frais de tenue de compte — banques en ligne souvent gratuites) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('BoursoBank',       'banque', 'https://www.boursobank.com',   'https://www.boursobank.com',   'Compte sans frais de tenue', true,  'Site officiel'),
  ('Fortuneo',         'banque', 'https://www.fortuneo.fr',      'https://www.fortuneo.fr',      'Compte + CB gratuite',       false, 'Site officiel'),
  ('Hello bank!',      'banque', 'https://www.hellobank.fr',     'https://www.hellobank.fr',     'Hello One (0 frais)',        false, 'Site officiel'),
  ('Monabanq',         'banque', 'https://www.monabanq.com',     'https://www.monabanq.com',     'Compte tout inclus',         false, 'Site officiel'),
  ('BforBank',         'banque', 'https://www.bforbank.com',     'https://www.bforbank.com',     'Compte en ligne',            false, 'Site officiel'),
  ('Revolut',          'banque', 'https://www.revolut.com/fr',   null,                            'Compte Standard gratuit',    false, 'Site officiel'),
  ('N26',              'banque', 'https://n26.com/fr-fr',        null,                            'Compte Standard gratuit',    false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, offer_label = excluded.offer_label,
  highlight = excluded.highlight, source = excluded.source, updated_at = now();

-- NB : catégorie `eau` volontairement NON seedée en offres (monopole local, pas
--      de changement possible). L'app affiche l'analyse mais ne propose pas de
--      « changer de fournisseur d'eau ».
