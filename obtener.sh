#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Instala o actualiza Horyzon en Ubuntu 26.04:
#   curl -fsSL https://raw.githubusercontent.com/B1T64/horyzon-desktop/main/obtener.sh | bash
# Agrega el PPA de niri y Quickshell, instala datos/paquetes.txt, baja el código a ~/.local/share/horyzon-desktop y lo compila.
# Si la versión nueva no compila, queda la que andaba. Para volver a la anterior, sin internet: ~/.local/share/horyzon-desktop/obtener.sh volver
# No saca ni cambia el escritorio que ya uses: se elige al iniciar sesión. Dice LISTO o ERROR.
set -euo pipefail
terminar() { echo "$*" >&2; exit 1; }
en() { git -C "$destino" "$@" < /dev/null; }
restos() { # al salir
  local c=$?
  [ $c != 0 ] || return 0
  # --keep: lo que hayas cambiado a mano no se pierde.
  [ -z "$antes" ] || { en reset -q --keep "$antes" && en update-ref -d $tenida && echo "Quedó la versión que ya tenías."; }
  echo ERROR
}
# Todo adentro de una función: si la descarga se corta a la mitad, no corre nada.
instalar() {
  antes= tenida=refs/horyzon/tenida destino=${HORYZON_DESTINO:-$HOME/.local/share/horyzon-desktop}
  trap restos EXIT
  local origen=${HORYZON_ORIGEN:-https://github.com/B1T64/horyzon-desktop.git} anterior=refs/horyzon/anterior tenia otro
  [ "$(id -u)" != 0 ] || terminar "Corrélo con tu usuario, sin sudo: la contraseña la pide cuando hace falta."
  # shellcheck disable=SC1091
  [ "$(. /etc/os-release && echo "$ID $VERSION_ID $(uname -m)")" = "ubuntu 26.04 x86_64" ] || terminar "Por ahora Horyzon se instala solo en Ubuntu 26.04 de 64 bits (x86)."
  otro=$(readlink "$HOME/.local/bin/horyzon" || true)
  [[ -z $otro || $otro == "$destino"/* ]] || terminar "Horyzon ya está instalado desde ${otro%/bin/horyzon}. Para cambiarlo, primero: ${otro%/bin/horyzon}/instalar.sh sacar"

  # Un .git sin nada adentro es una descarga que se cortó: se sigue en el mismo lugar.
  if [ -d "$destino/.git" ] && en rev-parse -q --verify HEAD > /dev/null 2>&1; then
    # Dura lo que dura la actualización: si ya está, la otra vez se cortó, y la que andaba es esa.
    en rev-parse -q --verify $tenida > /dev/null || en update-ref $tenida HEAD
    tenia=$(en rev-parse $tenida)
  fi
  if [ "${1:-}" = volver ]; then
    [ -n "${tenia:-}" ] && en rev-parse -q --verify $anterior > /dev/null || terminar "No hay una versión anterior."
    antes=$tenia; en reset -q --keep $anterior
  else bajar; fi

  echo "3/4  Compilar (unos minutos)"
  "$destino/construir.sh" < /dev/null | grep -v '^LISTO$' || [ "${PIPESTATUS[0]}" = 0 ]
  antes= # desde acá el programa ya es el nuevo, y el código tiene que ser el mismo

  echo "4/4  Dejarlo listo para tu usuario"
  "$destino/instalar.sh" < /dev/null | grep -v '^LISTO$' || [ "${PIPESTATUS[0]}" = 0 ]
  [ -z "${tenia:-}" ] || [ "$tenia" = "$(en rev-parse HEAD)" ] || en update-ref $anterior "$tenia"
  en update-ref -d $tenida
  echo "Cerrá sesión y, antes de poner la contraseña, elegí «Niri» con la rueda de abajo a la derecha."
  ! en rev-parse -q --verify $anterior > /dev/null || echo "Para volver a la versión anterior: $destino/obtener.sh volver"
  echo "Para sacarlo: $destino/instalar.sh sacar"
  echo LISTO
}
bajar() {
  echo "1/4  Programas que hacen falta (puede pedirte la contraseña)"
  apt() { sudo env DEBIAN_FRONTEND=noninteractive apt-get -yq -o DPkg::Lock::Timeout=300 "$@" < /dev/null; }
  apt update
  apt install git ca-certificates software-properties-common
  grep -rqs duxlabs/dux-repo /etc/apt/sources.list.d || sudo add-apt-repository -y ppa:duxlabs/dux-repo < /dev/null

  echo "2/4  Horyzon, en $destino"
  [ -n "${tenia:-}" ] || { git init -q -b main "$destino" 2> /dev/null; en remote get-url origin > /dev/null 2>&1 || en remote add origin "$origen"; }
  antes=${tenia:-}; en pull -q --ff-only --update-shallow origin HEAD # la última: la CI baja de una copia recortada
  # shellcheck disable=SC2046
  apt update && apt install $(grep -v '^#' "$destino/datos/paquetes.txt")
}
instalar "$@"; exit # todo en un renglón: al actualizarse, este archivo cambia mientras corre
