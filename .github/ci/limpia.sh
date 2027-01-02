#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# En un sistema recién creado: el comando de instalación tal cual, abrir el escritorio (salvo con SOLO_INSTALAR), repetir el comando y sacarlo. Como root.
set -euo pipefail
[ -e /.dockerenv ] || { echo "limpia.sh es solo para el contenedor de la CI"; exit 1; }
repo=$(readlink -f "$(dirname "$0")/../..")
apt-get update -q; DEBIAN_FRONTEND=noninteractive apt-get install -yq sudo
useradd -m -s /bin/bash persona; echo 'persona ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/persona
como() { runuser -u persona -- env HOME=/home/persona HORYZON_ORIGEN="$repo" HORYZON_VERSION=HEAD LIBGL_ALWAYS_SOFTWARE=1 HORYZON_LENTO="${HORYZON_LENTO:-2}" GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*' "$@"; }
# HORYZON_VERSION=HEAD: se prueba lo que trae este cambio, no la última versión publicada.
# Por la entrada, igual que con curl: así se nota si algo se come el resto del guion.
como bash < "$repo/obtener.sh" | tee /dev/stderr | tail -1 | grep -qx LISTO
d=/home/persona/.local/share/horyzon-desktop
if [ -z "${SOLO_INSTALAR:-}" ]; then
  # Recién ahora lo que usa la prueba: si a la lista de paquetes le falta algo, tiene que fallar.
  DEBIAN_FRONTEND=noninteractive apt-get install -yq sway foot wtype grim bubblewrap dbus-daemon python3 procps libglib2.0-bin
  install -d -m 1777 /tmp/.X11-unix; install -d -m 700 -o persona -g persona "/run/user/$(id -u persona)"
  como bash "$d/pruebas/probar.sh" pruebas/guiones/instalado.sh | tee /tmp/salida.txt
  grep -q 'motor de ventanas si, interfaz si' /tmp/salida.txt
  if grep -E 'is not installed|^MAL' /tmp/salida.txt; then exit 1; fi
fi
echo "== otra vez, para actualizar"; como bash < "$repo/obtener.sh" | tail -1 | grep -qx LISTO
echo "== sacar"; como "$d/instalar.sh" sacar; [ ! -e /home/persona/.local/bin/horyzon-escritorio ]
echo LISTO
