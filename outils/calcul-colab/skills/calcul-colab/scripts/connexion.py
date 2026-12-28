"""Connecte google-colab-cli au compte Google de l'utilisateur, avec les droits minimum : Colab seulement (ni Google Drive, ni Google Cloud).
À lancer avec le Python de l'outil :  $(uv tool dir)/google-colab-cli/bin/python connexion.py etat | lien | code <code> | oublier
« lien » écrit l'adresse à ouvrir ; Google y affiche un code à usage unique, inutilisable sans la clé gardée ici ; « code » termine la connexion."""
import json,os,sys
from importlib import resources
os.umask(0o077); os.environ['PYTHON_KEYRING_BACKEND']='keyrings.alt.file.PlaintextKeyring'
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from colab_cli import auth
DROITS=['openid','https://www.googleapis.com/auth/userinfo.email','https://www.googleapis.com/auth/colaboratory']
ATTENTE=os.path.expanduser('~/.config/colab-cli/connexion_en_cours.json')

def flux(**k):
    f=InstalledAppFlow.from_client_config(json.loads(resources.files('colab_cli').joinpath('oauth_config.json').read_text()),DROITS,**k)
    f.redirect_uri=auth.REMOTE_REDIRECT_URI; return f

def etat():
    t=auth._get_token_from_keyring()
    if not t: return print('PAS CONNECTÉ')
    c=Credentials.from_authorized_user_info(json.loads(t))
    try: c.valid or c.refresh(Request())
    except Exception as e: return print('CONNEXION EXPIRÉE :',e)
    auth._save_token_to_keyring(c.to_json()); print('CONNECTÉ')

def lien():
    f=flux(); u,_=f.authorization_url(prompt='consent',token_usage='remote'); os.makedirs(os.path.dirname(ATTENTE),exist_ok=True)
    json.dump({'cle':f.code_verifier},open(ATTENTE,'w')); print(u)

def code(c):
    if not os.path.exists(ATTENTE): sys.exit('Aucune connexion en cours : relancer « lien ».')
    f=flux(code_verifier=json.load(open(ATTENTE))['cle'],autogenerate_code_verifier=False); f.oauth2session.scope=None
    try: t=f.fetch_token(code=c.strip())
    except Exception as e: sys.exit(f'Code refusé par Google ({e}) : relancer « lien ».')
    f.oauth2session.scope=t.get('scope'); manque=[d for d in DROITS if d.endswith('colaboratory') and d not in (f.credentials.scopes or [])]
    if manque: sys.exit('Le droit « Colab » n’a pas été coché : relancer « lien » et tout cocher.')
    auth._save_token_to_keyring(f.credentials.to_json()); os.remove(ATTENTE); print('CONNECTÉ')

def oublier(): print('Effacé' if auth.clear_oauth_token() else 'Rien à effacer')

if __name__=='__main__':
    a=sys.argv[1:] or ['etat']; {'etat':etat,'lien':lien,'code':code,'oublier':oublier}[a[0]](*a[1:])
