-- ============ Surveillance des offres mobiles ============
-- Prix mensuel (coût moyen sur 12 mois) de la meilleure offre équivalente
-- au moment de la comparaison. La tâche d'alertes prévient l'utilisateur
-- seulement si une offre devient moins chère que ce repère, puis le met à jour.
alter table public.bills add column if not exists best_offer_monthly numeric(8,2);
