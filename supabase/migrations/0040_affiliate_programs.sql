-- ============ Liens partenaires (affiliation Awin) ============
-- Une ligne par marque acceptée sur Awin : le lien vers son site passe alors par
-- le lien de suivi Awin (commission sans surcoût pour l'utilisateur). Le CLASSEMENT
-- des offres n'en tient jamais compte : seul le lien change. À remplir quand un
-- annonceur accepte la candidature (identifiant annonceur = « awinmid »).
create table if not exists affiliate_programs (
  provider      text primary key,          -- nom exact affiché (ex. « RED by SFR »)
  network       text not null default 'awin',
  merchant_id   text not null,             -- awinmid
  publisher_id  text not null,             -- awinaffid (identifiant éditeur de Valentin)
  active        boolean not null default true,
  note          text,
  updated_at    timestamptz not null default now()
);
alter table affiliate_programs enable row level security;
