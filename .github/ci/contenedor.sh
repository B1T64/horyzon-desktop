#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Lo que corre adentro del contenedor de los escenarios, como root: contenedor.sh guiones...
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/../.."
.github/ci/preparar.sh
# bwrap necesita espacios de nombres sin privilegios, que Ubuntu restringe en el anfitrión.
sysctl -w kernel.apparmor_restrict_unprivileged_userns=0 || true
# Hyprland maneja la pantalla virtual él mismo: seatd se la presta al usuario común.
if [ -n "${HORYZON_VKMS:-}" ]; then
  DEBIAN_FRONTEND=noninteractive apt-get install -yq seatd
  chmod a+rw /dev/dri/*
  SEATD_VTBOUND=0 seatd -u prueba -l error & # sin terminal: el contenedor no tiene ninguna
fi
chown -R prueba: .
runuser -u prueba -- env HOME=/home/prueba HORYZON_LENTO="$HORYZON_LENTO" HORYZON_TOPE="$HORYZON_TOPE" \
  HORYZON_PARALELO="$HORYZON_PARALELO" HORYZON_VKMS="${HORYZON_VKMS:-}" .github/ci/escenarios.sh "$@"
