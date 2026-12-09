# Remettre en marche les alertes intelligentes (notifications push)

État au 9 décembre 2026, sur le nouveau compte Supabase (`uwdmdgzjbkxhxyrwpjqe`) :
- les tâches `generate-smart-alerts-hourly` (toutes les heures) et `dispatch-smart-alerts` (toutes les 5 minutes) échouent à chaque passage, parce que l'adresse du projet n'est pas dans le coffre-fort (Vault) ;
- le Vault est vide, et aucun des secrets ci-dessous n'existe dans Edge Functions → Secrets.

Résultat : aucune alerte intelligente n'est créée et aucune notification push ne part.

Ces valeurs sont des secrets : tu les crées toi-même et tu ne les envoies à personne, Claude compris.

---

## Étape 1 : le secret partagé des tâches planifiées

Il sert à vérifier que c'est bien la tâche planifiée qui appelle les fonctions, et pas n'importe qui. La **même valeur** doit aller à deux endroits (étapes 2 et 3).

Génère une valeur aléatoire dans PowerShell. La commande la copie directement dans le presse-papiers, sans l'afficher :

```powershell
-join ((48..57) + (65..90) + (97..122) | Get-Random -Count 48 | ForEach-Object { [char]$_ }) | Set-Clipboard
```

## Étape 2 : le coffre-fort (Vault) de la base

Supabase → **SQL Editor** → nouvelle requête. Colle ceci, remplace `COLLE_ICI_LE_SECRET` par la valeur de l'étape 1, puis clique sur **Run** :

```sql
select vault.create_secret('https://uwdmdgzjbkxhxyrwpjqe.supabase.co', 'project_url');
select vault.create_secret('COLLE_ICI_LE_SECRET', 'smart_alerts_cron_secret');
```

Pour vérifier (seuls les noms s'affichent, pas les valeurs) :

```sql
select name from vault.secrets order by name;
```

Tu dois voir `project_url` et `smart_alerts_cron_secret`.

Ensuite, efface la requête de l'éditeur pour que le secret n'y reste pas enregistré.

## Étape 3 : Edge Functions → Secrets

Supabase → **Edge Functions** → **Secrets** → **Add new secret** :

| Nom | Valeur |
|---|---|
| `SMART_ALERTS_CRON_SECRET` | la **même** valeur qu'à l'étape 1 |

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
