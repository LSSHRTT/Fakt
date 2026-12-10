# Sons des vidéos

Règle (Valentin, 10 déc.) : toutes les vidéos et contenus utilisent désormais
- **Openverse** (https://api.openverse.org/v1/) pour la **musique** : licences CC0 de préférence (aucune mention obligatoire) ; en CC BY, créditer l'auteur dans la légende.
- **Earshot** (https://github.com/Leonxlnx/earshot) pour les **bruitages** (whoosh, impacts, pops, ticks, notifications…). Les sons générés sont libres d'usage.
- Plus de musique synthétisée maison (`make_music.py` n'est plus utilisé).

## Installation (une fois par session)
```bash
pip install "earshot @ git+https://github.com/Leonxlnx/earshot"
pip install librosa   # pour `earshot measure` et l'analyse du tempo
```
Openverse sans compte : ~quelques requêtes par minute (erreur 429 « throttled » → attendre).
Recherche : `https://api.openverse.org/v1/audio/?q=<mots>&license=cc0,by&page_size=20`.

## Crédits par vidéo
| Vidéo | Musique | Licence | Source |
|---|---|---|---|
| VIDEO_testeurs_android.mp4 | « Free EDM Song », Seth_Makes_Sounds (extrait 34,2 s → 55,5 s, accéléré 123 → 128 BPM) | CC0 1.0 | https://freesound.org/people/Seth_Makes_Sounds/sounds/657804 |

Bruitages Earshot de `sfx/` : whoosh/fast, whoosh/deep, whoosh/long, slam/title, boom/deep, glitch/short, thump/appear, tick/soft, ui_pop/soft, notify/knock, send/swoosh, keyboard/desktop, camera/shutter.

Version sans musique (pour ajouter un son tendance dans l'app) : `python3 sound/mix_testeurs.py --sans-musique`.
Mixage : `python3 sound/mix_testeurs.py` (depuis `marketing/tiktok/`), puis ffmpeg avec la vidéo muette et `loudnorm=I=-13:TP=-1`.
