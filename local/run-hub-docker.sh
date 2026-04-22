#!/bin/bash
# Démarrage JupyterHub en production (Docker)
#
# Prérequis :
#   - Réseau "jupyterhub" créé : docker network create jupyterhub
#   - Volume de persistance créé : docker volume create jupyterhub-data
#   - Variables d'environnement obligatoires définies (voir ci-dessous)
#
# Variables obligatoires :
#   LDAP_SERVER              ex: ldap://ldap.example.com
#   LDAP_BIND_DN_TEMPLATE    ex: uid={username},ou=users,dc=example,dc=com
#
# Variables optionnelles :
#   NOTEBOOK_IMAGE           (défaut: localhost/jupyterlab:eds-base-notebook_ubuntu-24.04)
#   SHARED_DATA_PATH         Chemin partagé monté dans les notebooks (ex: /data/projects)
#   JUPYTERHUB_BASE_URL      (défaut: /)
#   SPAWNER_START_TIMEOUT    (défaut: 120)

set -euo pipefail

: "${LDAP_SERVER:?La variable LDAP_SERVER est requise}"
: "${LDAP_BIND_DN_TEMPLATE:?La variable LDAP_BIND_DN_TEMPLATE est requise}"

docker run \
    --detach \
    --name jupyterhub \
    --restart unless-stopped \
    --network jupyterhub \
    --publish 8000:8000 \
    --volume jupyterhub-data:/data \
    --volume /var/run/docker.sock:/var/run/docker.sock \
    --volume /etc/slurm:/etc/slurm:ro \
    --volume /var/run/munge:/var/run/munge:ro \
    --env LDAP_SERVER="${LDAP_SERVER}" \
    --env LDAP_BIND_DN_TEMPLATE="${LDAP_BIND_DN_TEMPLATE}" \
    --env HUB_CONNECT_IP="jupyterhub" \
    --env NOTEBOOK_IMAGE="${NOTEBOOK_IMAGE:-localhost/jupyterlab:eds-base-notebook_ubuntu-24.04}" \
    --env SHARED_DATA_PATH="${SHARED_DATA_PATH:-}" \
    --env JUPYTERHUB_BASE_URL="${JUPYTERHUB_BASE_URL:-/}" \
    --env SPAWNER_START_TIMEOUT="${SPAWNER_START_TIMEOUT:-120}" \
    localhost/jupyterhub:eds

echo "[INFO] JupyterHub démarré → http://$(hostname):8000${JUPYTERHUB_BASE_URL:-/}"
