import os
import pwd

# =============================================================================
# JupyterHub configuration
# Paramétrable via variables d'environnement pour Docker (prod) et Podman (test)
# =============================================================================

# -----------------------------------------------------------------------------
# Base
# -----------------------------------------------------------------------------

c.JupyterHub.ip = "0.0.0.0"
c.JupyterHub.port = 8000

# Base URL si derrière un reverse proxy (ex: /jupyter)
c.JupyterHub.base_url = os.environ.get("JUPYTERHUB_BASE_URL", "/")

# Persistance : DB SQLite dans le volume monté
c.JupyterHub.db_url = os.environ.get(
    "JUPYTERHUB_DB_URL", "sqlite:////data/jupyterhub.sqlite"
)

# -----------------------------------------------------------------------------
# Authentification LDAP
# -----------------------------------------------------------------------------

c.JupyterHub.authenticator_class = "ldapauthenticator.LDAPAuthenticator"

# Adresse du serveur LDAP (ex: ldap://ldap.example.com ou ldaps://...)
c.LDAPAuthenticator.server_address = os.environ["LDAP_SERVER"]

# Template DN de bind — {username} est remplacé par le login saisi
# Ex : "uid={username},ou=users,dc=example,dc=com"
c.LDAPAuthenticator.bind_dn_template = [os.environ["LDAP_BIND_DN_TEMPLATE"]]

c.LDAPAuthenticator.escape_userdn = False

# Optionnel : restreindre l'accès à un groupe LDAP
# c.LDAPAuthenticator.allowed_groups = [os.environ.get("LDAP_ALLOWED_GROUP", "")]

# Optionnel : recherche DN (si le bind direct ne suffit pas)
# c.LDAPAuthenticator.lookup_dn = True
# c.LDAPAuthenticator.user_search_base = os.environ.get("LDAP_SEARCH_BASE", "")
# c.LDAPAuthenticator.user_attribute = "uid"

# -----------------------------------------------------------------------------
# Spawner (DockerSpawner — fonctionne avec Docker et Podman via socket)
# -----------------------------------------------------------------------------

c.JupyterHub.spawner_class = "dockerspawner.DockerSpawner"

# Image notebook à instancier par utilisateur
c.DockerSpawner.image = os.environ.get(
    "NOTEBOOK_IMAGE",
    "localhost/jupyterlab:eds-base-notebook_ubuntu-24.04",
)

# Réseau Docker/Podman partagé entre JupyterHub et les conteneurs utilisateurs
c.DockerSpawner.network_name = os.environ.get("JUPYTERHUB_NETWORK", "jupyterhub")
c.DockerSpawner.use_internal_ip = True

# IP du hub joignable depuis les conteneurs utilisateurs
# En prod Docker  : nom du service (ex: "jupyterhub")
# En test Podman  : IP de l'hôte sur le réseau jupyterhub (ex: "10.89.0.1")
c.JupyterHub.hub_connect_ip = os.environ.get("HUB_CONNECT_IP", "jupyterhub")

# Volumes montés dans chaque conteneur utilisateur
_slurm_mounts = {
    # Config Slurm du master (lecture seule)
    "/etc/slurm": {"bind": "/etc/slurm", "mode": "ro"},
    # Socket munge du master pour l'authentification Slurm
    "/var/run/munge": {"bind": "/var/run/munge", "mode": "ro"},
}

_data_mount = {}
if os.environ.get("SHARED_DATA_PATH"):
    _data_mount = {
        os.environ["SHARED_DATA_PATH"]: {
            "bind": "/data",
            "mode": "rw",
        }
    }

c.DockerSpawner.volumes = {
    # Home directory de l'utilisateur LDAP monté comme home jovyan
    "/home/{username}": "/home/jovyan",
    **_slurm_mounts,
    **_data_mount,
}

# -----------------------------------------------------------------------------
# Mapping UID/GID LDAP → conteneur
# Le conteneur démarre en root, puis jupyter/docker-stacks recrée l'env
# avec NB_UID/NB_GID (via fix-permissions au démarrage).
# Prérequis : le conteneur JupyterHub doit résoudre les users LDAP (libnss-ldap).
# -----------------------------------------------------------------------------

c.DockerSpawner.extra_create_kwargs = {"user": "root"}


async def pre_spawn_hook(spawner):
    username = spawner.user.name
    try:
        pw = pwd.getpwnam(username)
        spawner.environment["NB_UID"] = str(pw.pw_uid)
        spawner.environment["NB_GID"] = str(pw.pw_gid)
    except KeyError:
        # Utilisateur non résolu localement : laisser les valeurs par défaut
        spawner.log.warning(
            f"Impossible de résoudre l'UID/GID pour {username!r} — "
            "vérifier la config libnss-ldap du conteneur JupyterHub."
        )
    spawner.environment["CHOWN_HOME"] = "yes"
    spawner.environment["GRANT_SUDO"] = "1"


c.Spawner.pre_spawn_hook = pre_spawn_hook

# Timeout de démarrage du conteneur utilisateur (secondes)
c.Spawner.start_timeout = int(os.environ.get("SPAWNER_START_TIMEOUT", "120"))

# Nettoyage automatique des conteneurs arrêtés
c.DockerSpawner.remove = True
