-- ============ Catalogue fournisseurs : compléments et corrections (déc. 2026) ============
-- Ajoute les acteurs majeurs qui manquaient (mutuelles, banques, assureurs,
-- énergie, mobile, box) et corrige les sites morts ou rachetés.
-- RÈGLE D'OR (docs/04 §4) : aucun prix inventé (monthly_price reste NULL).
-- Chaque site a été appelé le 9 déc. 2026 : réponse 200, ou 403 = site actif
-- qui refuse les robots (MAAF, MMA, Hello bank!, Revolut, La Banque Postale,
-- Happ-e, EDF, Lebara). affiliate_url = site officiel (pas encore d'affiliation).
-- Nouvelle colonne `active` : false = fournisseur reconnu sur une facture mais
-- jamais proposé comme alternative (marques disparues, banques traditionnelles,
-- Pro BTP réservé au BTP). compare-bill ne liste que active = true.
-- Idempotent : on conflict (name, category).

alter table providers add column if not exists active boolean not null default true;

insert into providers (name, category, website, affiliate_url, offer_label, highlight, source) values
  ('Harmonie Mutuelle', 'assurance_sante', 'https://www.harmonie-mutuelle.fr', 'https://www.harmonie-mutuelle.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('MGEN', 'assurance_sante', 'https://www.mgen.fr', 'https://www.mgen.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Alan', 'assurance_sante', 'https://alan.com', 'https://alan.com', 'Complémentaire santé en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Malakoff Humanis', 'assurance_sante', 'https://www.malakoffhumanis.com', 'https://www.malakoffhumanis.com', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('AG2R La Mondiale', 'assurance_sante', 'https://www.ag2rlamondiale.fr', 'https://www.ag2rlamondiale.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('April', 'assurance_sante', 'https://www.april.fr', 'https://www.april.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Allianz', 'assurance_sante', 'https://www.allianz.fr', 'https://www.allianz.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('MMA', 'assurance_sante', 'https://www.mma.fr', 'https://www.mma.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Pro BTP', 'assurance_sante', 'https://www.probtp.com', 'https://www.probtp.com', 'Complémentaire santé (BTP)', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Santiane', 'assurance_sante', 'https://www.santiane.fr', 'https://www.santiane.fr', 'Courtier santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Néoliane', 'assurance_sante', 'https://www.neoliane.fr', 'https://www.neoliane.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('MAAF', 'assurance_sante', 'https://www.maaf.fr', 'https://www.maaf.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('MAIF', 'assurance_sante', 'https://www.maif.fr', 'https://www.maif.fr', 'Complémentaire santé', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Boursobank', 'banque', 'https://www.boursobank.com', 'https://www.boursobank.com', 'Banque en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Hello bank!', 'banque', 'https://www.hellobank.fr', 'https://www.hellobank.fr', 'Banque en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Fortuneo', 'banque', 'https://www.fortuneo.fr', 'https://www.fortuneo.fr', 'Banque en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Monabanq', 'banque', 'https://www.monabanq.com', 'https://www.monabanq.com', 'Banque en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Revolut', 'banque', 'https://www.revolut.com/fr-FR', 'https://www.revolut.com/fr-FR', 'Néobanque', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('N26', 'banque', 'https://n26.com/fr-fr', 'https://n26.com/fr-fr', 'Néobanque', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('BforBank', 'banque', 'https://www.bforbank.com', 'https://www.bforbank.com', 'Banque en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('La Banque Postale', 'banque', 'https://www.labanquepostale.fr', 'https://www.labanquepostale.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Société Générale', 'banque', 'https://particuliers.sg.fr', 'https://particuliers.sg.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('BNP Paribas', 'banque', 'https://mabanque.bnpparibas', 'https://mabanque.bnpparibas', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Crédit Agricole', 'banque', 'https://www.credit-agricole.fr', 'https://www.credit-agricole.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('LCL', 'banque', 'https://www.lcl.fr', 'https://www.lcl.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Caisse d''Épargne', 'banque', 'https://www.caisse-epargne.fr', 'https://www.caisse-epargne.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Banque Populaire', 'banque', 'https://www.banquepopulaire.fr', 'https://www.banquepopulaire.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Crédit Mutuel', 'banque', 'https://www.creditmutuel.fr', 'https://www.creditmutuel.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('CIC', 'banque', 'https://www.cic.fr', 'https://www.cic.fr', 'Banque traditionnelle', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('MMA', 'assurance_auto', 'https://www.mma.fr', 'https://www.mma.fr', 'Assurance auto', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Generali', 'assurance_auto', 'https://www.generali.fr', 'https://www.generali.fr', 'Assurance auto', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('L''olivier Assurance', 'assurance_auto', 'https://www.lolivier.fr', 'https://www.lolivier.fr', 'Assurance auto en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('April', 'assurance_auto', 'https://www.april.fr', 'https://www.april.fr', 'Assurance auto', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Crédit Agricole Assurances', 'assurance_auto', 'https://www.credit-agricole.fr', 'https://www.credit-agricole.fr', 'Assurance auto', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('MMA', 'assurance_habitation', 'https://www.mma.fr', 'https://www.mma.fr', 'Assurance habitation', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Generali', 'assurance_habitation', 'https://www.generali.fr', 'https://www.generali.fr', 'Assurance habitation', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Leocare', 'assurance_habitation', 'https://leocare.eu', 'https://leocare.eu', 'Assurance habitation en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Acheel', 'assurance_habitation', 'https://www.acheel.com', 'https://www.acheel.com', 'Assurance habitation en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Hiscox', 'assurance_habitation', 'https://www.hiscox.fr', 'https://www.hiscox.fr', 'Assurance habitation', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('OHM Énergie', 'electricite', 'https://ohm-energie.com', 'https://ohm-energie.com', 'Électricité', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Happ-e by Engie', 'electricite', 'https://www.happ-e.fr', 'https://www.happ-e.fr', 'Électricité en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Primeo Énergie', 'electricite', 'https://www.primeo-energie.fr', 'https://www.primeo-energie.fr', 'Électricité', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Gazel Énergie', 'electricite', 'https://gazelenergie.fr', 'https://gazelenergie.fr', 'Électricité', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Urban Solar Energy', 'electricite', 'https://www.urbansolarenergy.fr', 'https://www.urbansolarenergy.fr', 'Électricité verte', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Alterna', 'electricite', 'https://www.alterna-energie.fr', 'https://www.alterna-energie.fr', 'Électricité française', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Alterna', 'energie_duale', 'https://www.alterna-energie.fr', 'https://www.alterna-energie.fr', 'Électricité + gaz', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('OHM Énergie', 'gaz', 'https://ohm-energie.com', 'https://ohm-energie.com', 'Gaz naturel', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Happ-e by Engie', 'gaz', 'https://www.happ-e.fr', 'https://www.happ-e.fr', 'Gaz en ligne', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Octopus Energy', 'gaz', 'https://octopusenergy.fr', 'https://octopusenergy.fr', 'Gaz naturel', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('EDF', 'gaz', 'https://particulier.edf.fr', 'https://particulier.edf.fr', 'Gaz naturel', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Plenitude', 'gaz', 'https://www.eniplenitude.fr', 'https://www.eniplenitude.fr', 'Gaz naturel', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Primeo Énergie', 'gaz', 'https://www.primeo-energie.fr', 'https://www.primeo-energie.fr', 'Gaz naturel', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Prixtel', 'telecom_mobile', 'https://www.prixtel.com', 'https://www.prixtel.com', 'Forfait ajustable', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Coriolis Mobile', 'telecom_mobile', 'https://www.coriolis.com', 'https://www.coriolis.com', 'Forfait mobile', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('YouPrice', 'telecom_mobile', 'https://www.youprice.fr', 'https://www.youprice.fr', 'Forfait mobile', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Lebara', 'telecom_mobile', 'https://www.lebara.fr', 'https://www.lebara.fr', 'Forfait mobile', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('Sosh', 'telecom_internet', 'https://www.sosh.fr', 'https://www.sosh.fr', 'Box internet', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('RED by SFR', 'telecom_internet', 'https://www.red-by-sfr.fr', 'https://www.red-by-sfr.fr', 'Box internet', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('B&You', 'telecom_internet', 'https://www.bouyguestelecom.fr/offres-internet/bbox-fit', 'https://www.bouyguestelecom.fr/offres-internet/bbox-fit', 'Box internet (Bbox)', false, 'Site officiel (vérifié le 2026-12-09)'),
  ('K-Net', 'telecom_internet', 'https://www.k-net.fr', 'https://www.k-net.fr', 'Box internet (fibre)', false, 'Site officiel (vérifié le 2026-12-09)')
on conflict (name, category) do update set
  website = excluded.website, affiliate_url = excluded.affiliate_url,
  source = excluded.source, updated_at = now();

-- ---- Corrections : sites déplacés ----
update providers set website = 'https://www.bouyguestelecom.fr', affiliate_url = 'https://www.bouyguestelecom.fr', updated_at = now()
 where name = 'B&You' and category = 'telecom_mobile';                  -- b-and-you.fr ne répond plus
update providers set website = 'https://leocare.eu', affiliate_url = 'https://leocare.eu', updated_at = now()
 where name = 'Leocare';                                                -- leocare.fr ne répond plus
update providers set website = 'https://www.cdiscount.com/cdiscount-mobile/v-164-0.html',
       affiliate_url = 'https://www.cdiscount.com/cdiscount-mobile/v-164-0.html', updated_at = now()
 where name = 'Cdiscount Mobile';                                       -- ancienne adresse morte

-- ---- Non proposés (active = false) ----
update providers set active = false, updated_at = now()
 where (category = 'banque' and offer_label = 'Banque traditionnelle')
    or (name = 'Pro BTP' and category = 'assurance_sante');

-- ---- Marques disparues : on garde la ligne (factures existantes) mais on ne
--      les propose plus. ----
update providers set active = false, affiliate_url = null, source = 'Marque reprise par Alterna (vattenfall.fr redirige vers alterna-energie.fr, déc. 2026)', updated_at = now()
 where name = 'Vattenfall';
update providers set active = false, affiliate_url = null, source = 'Marque fermée (amaguiz.com redirige vers groupama.fr, déc. 2026)', updated_at = now()
 where name = 'Amaguiz';
update providers set active = false, affiliate_url = null, source = 'Site injoignable (wekiwi.fr, déc. 2026) : à revérifier', updated_at = now()
 where name = 'Wekiwi';
