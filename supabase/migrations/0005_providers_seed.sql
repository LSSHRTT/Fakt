-- ============ Seed providers — recommandations de changement ============
-- compare-bill (recommendProvider) cherche un provider avec affiliate_url non null,
-- par catégorie. On fournit les principaux fournisseurs FR par catégorie.
-- affiliate_url : pour le MVP on met le site officiel (lien neutre, vérifié).
--   → Remplacer par de vrais liens d'affiliation (programmes partenaires) avant la prod.
--   Ne JAMAIS inventer une URL d'affiliation.

insert into providers (name, category, website, affiliate_url) values
  -- Électricité
  ('EDF',             'electricite',     'https://www.edf.fr',                 null),
  ('TotalEnergies',   'electricite',     'https://www.totalenergies.fr',       'https://www.totalenergies.fr'),
  ('Mint Energie',    'electricite',     'https://www.mint-energie.com',       'https://www.mint-energie.com'),
  ('Octopus Energy',  'electricite',     'https://octopusenergy.fr',           'https://octopusenergy.fr'),
  -- Gaz
  ('Engie',           'gaz',             'https://particuliers.engie.fr',       'https://particuliers.engie.fr'),
  ('TotalEnergies',   'gaz',             'https://www.totalenergies.fr',       'https://www.totalenergies.fr'),
  ('EkWateur',        'gaz',             'https://www.ekwateur.fr',            'https://www.ekwateur.fr'),
  -- Télécom mobile
  ('Free Mobile',     'telecom_mobile',  'https://mobile.free.fr',             'https://mobile.free.fr'),
  ('RED by SFR',      'telecom_mobile',  'https://red-by-sfr.fr',              'https://red-by-sfr.fr'),
  ('B&You',           'telecom_mobile',  'https://www.b-and-you.fr',           'https://www.b-and-you.fr'),
  ('Sosh',            'telecom_mobile',  'https://www.sosh.fr',                'https://www.sosh.fr'),
  -- Télécom internet
  ('Free',            'telecom_internet','https://free.fr',                    'https://free.fr'),
  ('SFR',             'telecom_internet','https://www.sfr.fr',                 'https://www.sfr.fr'),
  ('Orange',          'telecom_internet','https://www.orange.fr',              'https://www.orange.fr'),
  ('Bouygues Telecom','telecom_internet','https://www.bouyguestelecom.fr',     'https://www.bouyguestelecom.fr'),
  -- Assurances
  ('MAIF',            'assurance_auto',  'https://www.maif.fr',               'https://www.maif.fr'),
  ('Direct Assurance','assurance_auto',  'https://www.direct-assurance.fr',    'https://www.direct-assurance.fr'),
  ('Leocare',         'assurance_auto',  'https://www.leocare.fr',            'https://www.leocare.fr'),
  ('AXA',             'assurance_habitation','https://www.axa.fr',            'https://www.axa.fr'),
  ('MAIF',            'assurance_habitation','https://www.maif.fr',           'https://www.maif.fr')
on conflict (name, category) do nothing;
