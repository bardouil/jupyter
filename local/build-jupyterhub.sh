#!/bin/bash
# Build de l'image JupyterHub
# Usage : ./local/build-jupyterhub.sh [docker|podman]
#
# Par défaut utilise docker. Passer "podman" pour les tests locaux RHEL.

set -euo pipefail

RUNTIME="${1:-docker}"

echo "[INFO] Build JupyterHub avec ${RUNTIME}"

${RUNTIME} build \
    -f jupyterhub/Dockerfile \
    -t localhost/jupyterhub:eds \
    jupyterhub/
