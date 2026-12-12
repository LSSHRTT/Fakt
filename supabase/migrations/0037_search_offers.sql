-- ============ « Trouver une offre » (recherche sans facture) ============
-- 1) Réponses de l'utilisateur gardées pour la recherche suivante (Go, kWh,
--    jeune conducteur…). Données facultatives, mentionnées dans la page
--    Confidentialité. Écrites uniquement par la fonction search-offers.
alter table public.profiles add column if not exists search_profile jsonb;

-- 2) Page « jeune conducteur » officielle de chaque assureur. On ne propose à un
--    jeune conducteur QUE les assureurs dont la page dédiée a été vérifiée
--    (réponse HTTP 200 ou résultat de recherche officiel, le 2026-12-12).
alter table public.providers add column if not exists young_driver_url text;

update public.providers p set young_driver_url = v.url
from (values
  ('Matmut',                     'https://www.matmut.fr/assurance/auto/profil/jeune-conducteur'),
  ('AXA',                        'https://www.axa.fr/particuliers/vehicules-mobilite/assurance-auto/assurance-jeune-conducteur.html'),
  ('Allianz',                    'https://www.allianz.fr/assurance-particulier/vehicules/assurance-auto/conseils-pratiques/jeune-permis.html'),
  ('Direct Assurance',           'https://www.direct-assurance.fr/assurance-auto/jeune-conducteur/'),
  ('GMF',                        'https://www.gmf.fr/assurances-jeunes/assurance-auto-jeune-conducteur'),
  ('Macif',                      'https://www.macif.fr/assurance/particuliers/assurance-auto-moto-scooter/assurance-automobile/assurance-jeune-conducteur'),
  ('MACIF',                      'https://www.macif.fr/assurance/particuliers/assurance-auto-moto-scooter/assurance-automobile/assurance-jeune-conducteur'),
  ('L''olivier Assurance',       'https://www.lolivier.fr/assurance-auto/jeune-conducteur'),
  ('Crédit Agricole Assurances', 'https://www.credit-agricole.fr/particulier/assurances/auto-2-roues/assurance-jeune-conducteur.html'),
  ('Ornikar Assurance',          'https://www.ornikar.com/assurance-auto')
) as v(name, url)
where p.category = 'assurance_auto' and p.name = v.name;
