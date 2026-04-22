#!/bin/bash
# Démarrage JupyterHub en test (Podman / RHEL)
#
# Prérequis :
#   - Podman rootful (pour l'accès au socket et aux mounts système)
#   - Réseau créé : podman network create jupyterhub
#   - Volume créé  : podman volume create jupyterhub-data
#   - Variables d'environnement obligatoires définies (voir ci-dessous)
#
# Variables obligatoires :
#   LDAP_SERVER              ex: ldap://ldap.example.com
#   LDAP_BIND_DN_TEMPLATE    ex: uid={username},ou=users,dc=example,dc=com
#
# Variables optionnelles :
#   NOTEBOOK_IMAGE           (défaut: localhost/jupyterlab:eds-base-notebook_ubuntu-24.04)
#   SHARED_DATA_PATH         Chemin partagé monté dans les notebooks
#   JUPYTERHUB_BASE_URL      (défaut: /)
#   SPAWNER_START_TIMEOUT    (défaut: 120)
#
# Note : DockerSpawner est redirigé vers le socket Podman rootful.
# Le socket Podman RHEL rootful est exposé à /run/podman/podman.sock.
# Activer le socket si nécessaire : systemctl enable --now podman.socket

set -euo pipefail

: "${LDAP_SERVER:?La variable LDAP_SERVER est requise}"
: "${LDAP_BIND_DN_TEMPLATE:?La variable LDAP_BIND_DN_TEMPLATE est requise}"

# IP du bridge jupyterhub pour que les conteneurs enfants joignent le hub
# Podman crée le bridge en 10.89.0.0/24 par défaut ; le host est .1
HUB_CONNECT_IP="${HUB_CONNECT_IP:-$(podman network inspect jupyterhub \
    --format '{{range .Subnets}}{{.Gateway}}{{end}}' 2>/dev/null || echo "10.89.0.1")}"

podman run \
    --detach \
    --name jupyterhub \
    --network jupyterhub \
    --publish 8000:8000 \
    --volume jupyterhub-data:/data \
    --volume /run/podman/podman.sock:/var/run/docker.sock \
    --volume /etc/slurm:/etc/slurm:ro \
    --volume /var/run/munge:/var/run/munge:ro \
    --env LDAP_SERVER="${LDAP_SERVER}" \
    --env LDAP_BIND_DN_TEMPLATE="${LDAP_BIND_DN_TEMPLATE}" \
    --env HUB_CONNECT_IP="${HUB_CONNECT_IP}" \
    --env NOTEBOOK_IMAGE="${NOTEBOOK_IMAGE:-localhost/jupyterlab:eds-base-notebook_ubuntu-24.04}" \
    --env SHARED_DATA_PATH="${SHARED_DATA_PATH:-}" \
    --env JUPYTERHUB_BASE_URL="${JUPYTERHUB_BASE_URL:-/}" \
    --env JUPYTERHUB_NETWORK="jupyterhub" \
    --env SPAWNER_START_TIMEOUT="${SPAWNER_START_TIMEOUT:-120}" \
    localhost/jupyterhub:eds

echo "[INFO] JupyterHub démarré → http://$(hostname):8000${JUPYTERHUB_BASE_URL:-/}"
echo "[INFO] HUB_CONNECT_IP utilisé : ${HUB_CONNECT_IP}"
