---
name: calcul-colab
description: Fait tourner les calculs lourds sur Google Colab au lieu de la session (rendu 3D Blender, vidéo longue, IA, transcription). À utiliser avant tout calcul de plus de 10 minutes, ou quand l'utilisateur parle de Colab ou de carte graphique.
---

# Calculs lourds sur Google Colab

Règle de l'utilisateur, pour tous ses projets : les rendus 3D et les calculs gourmands vont sur Google Colab, pas dans la session. Il débute : lui parler simplement, en français.

## Quel outil
- **Session cloud ou terminal** : `google-colab-cli`, outil officiel de Google (github.com/googlecolab/google-colab-cli). C'est le cas courant.
- **Claude sur l'ordinateur de l'utilisateur** : `colab-mcp`, officiel aussi. Il ouvre un onglet Colab dans son navigateur et lui parle par `localhost`, donc il ne peut pas marcher dans le cloud. Avec son accord : `claude mcp add --scope user colab-mcp -- uvx git+https://github.com/googlecolab/colab-mcp` puis redémarrer Claude Code. Jamais `pip install colab-mcp` : le paquet PyPI de ce nom n'est pas de Google.

## Installer et connecter (une fois par session cloud)
```bash
uv tool install google-colab-cli==0.8.1 --with keyrings.alt
PY=$(uv tool dir 2>/dev/null)/google-colab-cli/bin/python
$PY <dossier de ce skill>/scripts/connexion.py etat
```
Si « PAS CONNECTÉ » : `connexion.py lien`, donner l'adresse à l'utilisateur. Il choisit son compte Google (l'écran dit « Google Auth Library », c'est normal), accepte, et recopie ici le code affiché. Puis `connexion.py code '<code>'`. Le code sert une seule fois. Ne jamais demander de mot de passe. Première fois sur Colab : il doit ouvrir colab.research.google.com et accepter les conditions.
Le jeton reste dans cette machine : ni dans le dépôt, ni dans une variable d'environnement. `connexion.py oublier` l'efface.

## Calculer
```bash
export PYTHON_KEYRING_BACKEND=keyrings.alt.file.PlaintextKeyring
colab new -s travail --gpu T4
colab exec -s travail --timeout 0 -f script.py      # --timeout : secondes sans rien afficher avant abandon (30 par défaut)
colab download -s travail /content/resultat.mp4 ./resultat.mp4
colab stop -s travail                               # TOUJOURS, même après une erreur
```
- Calcul long : le lancer en arrière-plan sur la machine (`subprocess.Popen(..., start_new_session=True)`), revenir voir toutes les 15 s, rapporter les résultats au fur et à mesure. La machine peut disparaître à tout moment : écrire des calculs qui reprennent où ils s'étaient arrêtés.
- Vérifier la carte graphique au début (`nvidia-smi`), mesurer sur quelques images, puis annoncer une durée. Pas de durée promise avant la mesure.
- Projet Fakt : tout est déjà écrit dans `marketing/pub3d/colab/` (`rendu.py`, `machine.py`).

## Limites de la version gratuite
- La carte graphique n'est pas garantie. Refus (erreur 400, 503) : réessayer plus tard ou calculer dans la session, et le dire.
- Interdits par Colab en gratuit : `colab ssh` et tout contrôle à distance de ce type. Interdits partout : plusieurs comptes pour dépasser les limites, héberger des fichiers.
- Ne jamais acheter d'unités ni lancer `colab pay` sans accord écrit de l'utilisateur.
- N'y envoyer que du public ou de l'inventé. Jamais de document personnel (vraie facture, voix brute), de clé ou de mot de passe.
