#!/bin/bash
# Démarrage JupyterLab standalone sur le nœud master (test SLURM)
#
# Prérequis :
#   - Podman installé et fonctionnel (rootless ou rootful selon config munge)
#   - Image construite : localhost/jupyterlab:eds-base-notebook_ubuntu-24.04
#   - Démon munge actif sur le host : systemctl status munge
#
# Usage :
#   ./local/run-jupyterlab-master.sh
#
# Variables optionnelles :
#   PORT              Port d'écoute (défaut: 8888)
#   NOTEBOOK_DIR      Répertoire monté comme home dans le conteneur (défaut: $HOME)
#   IMAGE             Image à utiliser

set -euo pipefail

PORT="${PORT:-8888}"
NOTEBOOK_DIR="${NOTEBOOK_DIR:-${HOME}}"
IMAGE="${IMAGE:-localhost/jupyterlab:eds-base-notebook_ubuntu-24.04-local}"

# Vérification munge
if [[ ! -S /var/run/munge/munge.socket.2 ]]; then
    echo "[WARN] Socket munge introuvable (/var/run/munge/munge.socket.2)"
    echo "[WARN] Les commandes SLURM risquent d'échouer (authentification munge)"
    echo "[WARN] Lancer : systemctl start munge"
fi

echo "[INFO] Démarrage JupyterLab sur http://$(hostname):${PORT}"
echo "[INFO] Répertoire de travail : ${NOTEBOOK_DIR}"

podman run \
    --rm \
    --interactive \
    --tty \
    --name jupyterlab-master \
    --publish "${PORT}:8888" \
    --volume "${NOTEBOOK_DIR}:/home/jovyan/work:z" \
    --volume /etc/slurm:/etc/slurm:ro \
    --volume /var/run/munge:/var/run/munge:ro \
    --env JUPYTER_ENABLE_LAB=yes \
    "${IMAGE}"
