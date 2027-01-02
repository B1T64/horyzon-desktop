#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Lo que en Ubuntu 24.04 y Linux Mint 22 no viene en paquetes: compila Quickshell y niri e instala la sesión de niri.
# Lo corre obtener.sh antes de construir.sh. Toca el sistema y pide la contraseña. Dice LISTO o ERROR.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
trap '[ $? = 0 ] && echo LISTO || echo ERROR' EXIT
# Para compartir la pantalla. Sin los recomendados: con ellos viene medio GNOME y otro gestor de entrada.
dpkg -s xdg-desktop-portal-gnome > /dev/null 2>&1 ||
  sudo env DEBIAN_FRONTEND=noninteractive apt-get -yq -o DPkg::Lock::Timeout=300 install --no-install-recommends xdg-desktop-portal-gnome < /dev/null
echo "     También se compilan Quickshell y niri: baja 2 GB y la primera vez tarda más de una hora."
./construir-quickshell.sh
./construir-motor.sh
./instalar-niri.sh
