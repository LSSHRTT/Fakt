# Remettre en marche les alertes intelligentes (notifications push)

État au 9 décembre 2026, sur le nouveau compte Supabase (`uwdmdgzjbkxhxyrwpjqe`) :
- les tâches `generate-smart-alerts-hourly` (toutes les heures) et `dispatch-smart-alerts` (toutes les 5 minutes) échouent à chaque passage, parce que l'adresse du projet n'est pas dans le coffre-fort (Vault) ;
- le Vault est vide, et aucun des secrets ci-dessous n'existe dans Edge Functions → Secrets.

Résultat : aucune alerte intelligente n'est créée et aucune notification push ne part.

Ces valeurs sont des secrets : tu les crées toi-même et tu ne les envoies à personne, Claude compris.

---

## Étapes 1 et 2 : le coffre-fort (Vault) — FAIT le 9 déc.

Claude a créé dans le Vault, via le SQL Editor :
- `project_url` = `https://uwdmdgzjbkxhxyrwpjqe.supabase.co` (pas un secret : c'est l'adresse publique du projet) ;
- `smart_alerts_cron_secret` = une valeur aléatoire **tirée par la base elle-même** (`gen_random_bytes(32)`) : personne ne l'a vue ni tapée.

## Étape 3 : recopier le secret partagé dans Edge Functions

1. Supabase → **Integrations** → **Vault** → onglet **Secrets** → ligne `smart_alerts_cron_secret` → bouton pour **révéler** la valeur, puis copie-la.
2. Supabase → **Edge Functions** → **Secrets** → **Add new secret** :

| Nom | Valeur |
|---|---|
| `SMART_ALERTS_CRON_SECRET` | la valeur copiée à l'étape 1, exactement la même |

Avec les étapes 2 et 3, les alertes sont de nouveau **créées** (visibles dans l'app). Pour qu'elles arrivent aussi en **notification push sur l'iPhone**, il faut l'étape 4.

## Étape 4 : la clé Apple pour les notifications (APNs)

1. Va sur developer.apple.com → **Certificates, Identifiers & Profiles** → **Keys** → bouton **+**.
2. Donne-lui un nom (par exemple « MyFakt Push »), coche **Apple Push Notifications service (APNs)**, puis **Continue** et **Register**.
3. **Télécharge le fichier `.p8`.** Apple ne le propose qu'**une seule fois** : garde-le en lieu sûr.
4. Note le **Key ID** affiché sur la page de la clé (10 caractères).
5. Ton **Team ID** se trouve dans **Membership details** (10 caractères aussi).

Puis, dans Supabase → **Edge Functions** → **Secrets**, ajoute :

| Nom | Valeur |
|---|---|
| `APNS_KEY_ID` | le Key ID de la clé |
| `APNS_TEAM_ID` | ton Team ID |
| `APNS_PRIVATE_KEY` | tout le contenu du fichier `.p8`, ouvert avec le Bloc-notes, y compris les lignes `-----BEGIN PRIVATE KEY-----` et `-----END PRIVATE KEY-----` |
| `APNS_BUNDLE_ID` | `com.valentindelaunay.fakt` |
| `APNS_ENVIRONMENT` | `production` (vaut aussi pour TestFlight) |

`FIREBASE_SERVICE_ACCOUNT_JSON` ne sert que pour Android : inutile pour l'instant.

## Étape 5 : vérifier

Attends 5 à 10 minutes, puis lance dans le SQL Editor :

```sql
select j.jobname, d.status, left(d.return_message, 120) as message, d.start_time
from cron.job_run_details d join cron.job j using (jobid)
where j.jobname in ('generate-smart-alerts-hourly', 'dispatch-smart-alerts')
order by d.start_time desc limit 6;
```

Les dernières lignes doivent indiquer `succeeded`. Ce statut veut seulement dire que l'appel est parti. Pour être sûr que tout fonctionne, il faut une notification réellement reçue sur un iPhone avec le build TestFlight.
