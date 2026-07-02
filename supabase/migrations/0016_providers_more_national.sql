-- ============ Enrichissement des sources d'offres (vague 3) ============
-- Objectif : couverture nationale « tous les fournisseurs » des catégories
-- switchables. Même règle d'or que 0008/0012 :
--   • noms + sites officiels = FAITS vérifiables ;
--   • `monthly_price` reste NULL (aucun tarif inventé) ;
--   • `offer_label` = descripteur d'offre, pas un prix ;
--   • EAU : toujours pas d'offre « changer » (monopole local) — non seedée,
--     mais la comparaison au prix départemental existe désormais (0015).
-- Idempotent : on conflict (name, category) do update (colonnes d'offre).

-- ---- Électricité ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Vattenfall',   'electricite', 'https://www.vattenfall.fr',     'https://www.vattenfall.fr',     'Élec Éco',              false, 'Site officiel'),
  ('Alpiq',        'electricite', 'https://particuliers.alpiq.fr', 'https://particuliers.alpiq.fr', 'Élec à prix maîtrisé',  false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Gaz ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Gaz de Bordeaux', 'gaz', 'https://www.gazdebordeaux.fr', 'https://www.gazdebordeaux.fr', 'Offres gaz nationales', false, 'Site officiel'),
  ('Dyneff',          'gaz', 'https://www.dyneff.fr',        'https://www.dyneff.fr',        'Gaz naturel',           false, 'Site officiel'),
  ('Butagaz',         'gaz', 'https://www.butagaz.fr',       'https://www.butagaz.fr',       'Gaz naturel & énergie', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Mobile ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Syma Mobile',   'telecom_mobile', 'https://www.symamobile.com',  'https://www.symamobile.com',  'Forfait sans engagement', false, 'Site officiel'),
  ('Auchan Télécom','telecom_mobile', 'https://www.auchantelecom.fr','https://www.auchantelecom.fr','Forfait pas cher',        false, 'Site officiel'),
  ('Réglo Mobile',  'telecom_mobile', 'https://www.reglomobile.fr',  'https://www.reglomobile.fr',  'Forfait E.Leclerc',       false, 'Site officiel'),
  ('Lycamobile',    'telecom_mobile', 'https://www.lycamobile.fr',   'https://www.lycamobile.fr',   'Forfait national + intl', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Internet (zones peu denses incluses) ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Nordnet', 'telecom_internet', 'https://www.nordnet.com', 'https://www.nordnet.com', 'Fibre / satellite (zones rurales)', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Assurance auto ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('AXA',        'assurance_auto', 'https://www.axa.fr',      'https://www.axa.fr',      'Assurance auto',        false, 'Site officiel'),
  ('Allianz',    'assurance_auto', 'https://www.allianz.fr',  'https://www.allianz.fr',  'Assurance auto',        false, 'Site officiel'),
  ('L''olivier', 'assurance_auto', 'https://www.lolivier.fr', 'https://www.lolivier.fr', 'Auto en ligne',         false, 'Site officiel'),
  ('Eurofil',    'assurance_auto', 'https://www.eurofil.com', 'https://www.eurofil.com', 'Auto par Abeille',      false, 'Site officiel'),
  ('Acheel',     'assurance_auto', 'https://www.acheel.com',  'https://www.acheel.com',  'Auto au meilleur prix', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Assurance habitation ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Allianz', 'assurance_habitation', 'https://www.allianz.fr', 'https://www.allianz.fr', 'Habitation', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Complémentaire santé ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Aésio Mutuelle', 'assurance_sante', 'https://www.aesio.fr',     'https://www.aesio.fr',     'Complémentaire santé', false, 'Site officiel'),
  ('SwissLife',      'assurance_sante', 'https://www.swisslife.fr', 'https://www.swisslife.fr', 'Santé individuelle',   false, 'Site officiel'),
  ('Groupama',       'assurance_sante', 'https://www.groupama.fr',  'https://www.groupama.fr',  'Complémentaire santé', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();

-- ---- Banque ----
insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Nickel', 'banque', 'https://nickel.eu', null, 'Compte en bureau de tabac', false, 'Site officiel')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  offer_label = excluded.offer_label, highlight = excluded.highlight,
  source = excluded.source, updated_at = now();
