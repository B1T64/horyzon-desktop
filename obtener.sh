#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Instala o actualiza Horyzon en Ubuntu 26.04:
#   curl -fsSL https://raw.githubusercontent.com/B1T64/horyzon-desktop/main/obtener.sh | bash
# Agrega el PPA de niri y Quickshell, instala datos/paquetes.txt, baja el código a ~/.local/share/horyzon-desktop y lo compila.
# No saca ni cambia el escritorio que ya uses: se elige al iniciar sesión. Dice LISTO o ERROR.
set -euo pipefail
terminar() { echo "$*" >&2; exit 1; }
# Todo adentro de una función: si la descarga se corta a la mitad, no corre nada.
instalar() {
  trap '[ $? = 0 ] || echo ERROR' EXIT
  local origen=${HORYZON_ORIGEN:-https://github.com/B1T64/horyzon-desktop.git} destino=${HORYZON_DESTINO:-$HOME/.local/share/horyzon-desktop} otro
  [ "$(id -u)" != 0 ] || terminar "Corrélo con tu usuario, sin sudo: la contraseña la pide cuando hace falta."
  # shellcheck disable=SC1091
  [ "$(. /etc/os-release && echo "$ID $VERSION_ID $(uname -m)")" = "ubuntu 26.04 x86_64" ] || terminar "Por ahora Horyzon se instala solo en Ubuntu 26.04 de 64 bits (x86)."
  otro=$(readlink "$HOME/.local/bin/horyzon" || true)
  [[ -z $otro || $otro == "$destino"/* ]] || terminar "Horyzon ya está instalado desde ${otro%/bin/horyzon}. Para cambiarlo, primero: ${otro%/bin/horyzon}/instalar.sh sacar"

  echo "1/4  Programas que hacen falta (puede pedirte la contraseña)"
  apt() { sudo env DEBIAN_FRONTEND=noninteractive apt-get -yq -o DPkg::Lock::Timeout=300 "$@" < /dev/null; }
  apt update
  apt install git ca-certificates software-properties-common
  grep -rqs duxlabs/dux-repo /etc/apt/sources.list.d || sudo add-apt-repository -y ppa:duxlabs/dux-repo < /dev/null

  echo "2/4  Horyzon, en $destino"
  if [ -d "$destino/.git" ]; then git -C "$destino" pull -q --ff-only origin HEAD < /dev/null; else git clone -q "$origen" "$destino" < /dev/null; fi
  # shellcheck disable=SC2046
  apt update && apt install $(grep -v '^#' "$destino/datos/paquetes.txt")

  echo "3/4  Compilar (unos minutos)"
  "$destino/construir.sh" < /dev/null | grep -v '^LISTO$' || [ "${PIPESTATUS[0]}" = 0 ]

  echo "4/4  Dejarlo listo para tu usuario"
  "$destino/instalar.sh" < /dev/null | grep -v '^LISTO$' || [ "${PIPESTATUS[0]}" = 0 ]
  echo "Cerrá sesión y, antes de poner la contraseña, elegí «Niri» con la rueda de abajo a la derecha."
  echo "Para sacarlo: $destino/instalar.sh sacar"
  echo LISTO
}
instalar
