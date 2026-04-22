#!/bin/bash
# Démarrage standalone du notebook eds-base-notebook (dev / test sans JupyterHub)
# Usage : ./local/run-eds-base-nb.sh [docker|podman]
#
# Optionnel :
#   SLURM_MOUNTS=1   Monte /etc/slurm et /var/run/munge depuis le host (défaut: 0)

set -euo pipefail

RUNTIME="${1:-docker}"
SLURM_MOUNTS="${SLURM_MOUNTS:-0}"

SLURM_ARGS=()
if [[ "${SLURM_MOUNTS}" == "1" ]]; then
    SLURM_ARGS+=(
        --volume /etc/slurm:/etc/slurm:ro
        --volume /var/run/munge:/var/run/munge:ro
    )
    echo "[INFO] Mounts Slurm activés"
fi

${RUNTIME} run \
    --rm \
    --interactive \
    --tty \
    --publish 8888:8888 \
    "${SLURM_ARGS[@]}" \
    localhost/jupyterlab:eds-base-notebook_ubuntu-24.04-local
