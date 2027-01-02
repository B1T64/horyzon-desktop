#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Para sistemas sin paquete de niri (Ubuntu 24.04, Linux Mint 22): instala el niri compilado y su sesión, para elegirla al entrar.
# Toca el sistema y pide la contraseña. Correr después de construir-motor.sh. instalar-niri.sh sacar: lo quita. Dice LISTO o ERROR.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
trap '[ $? = 0 ] && echo LISTO || echo ERROR' EXIT
r=.trabajo/fuentes/niri/resources
# origen destino permisos
lista="bin/niri /usr/local/bin/niri 755
$r/niri-session /usr/local/bin/niri-session 755
$r/niri.desktop /usr/share/wayland-sessions/niri.desktop 644
$r/niri-portals.conf /usr/share/xdg-desktop-portal/niri-portals.conf 644
$r/niri.service /etc/systemd/user/niri.service 644
$r/niri-shutdown.target /etc/systemd/user/niri-shutdown.target 644"
while read -r origen destino permisos; do
  if [ "${1:-}" = sacar ]; then sudo rm -f "$destino" < /dev/null; else sudo install -D -m "$permisos" "$origen" "$destino" < /dev/null; fi
done <<< "$lista"
