#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Instala o actualiza Horyzon en Ubuntu 26.04 o Linux Mint 27:
#   curl -fsSL https://raw.githubusercontent.com/B1T64/horyzon-desktop/main/obtener.sh | bash
# Baja la última versión publicada (la etiqueta vN.N más alta); si no hay ninguna, lo último de main. Otra, para probar: HORYZON_VERSION=main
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
ultima() { # solo números: una v0.3.0-rc1 es para probar y no le llega a nadie solo
  local v; v=$(en ls-remote --tags --refs origin 'v[0-9]*' | sed -n 's|.*refs/tags/\(v[0-9][0-9.]*\)$|\1|p' | sort -V | tail -1) || return # si no contesta no se sabe cuál es: no se baja otra cosa
  # Con su nombre de los dos lados, para que quede anotada acá. Git no acepta una que ya tenías y ahora apunta a otra cosa.
  [ -z "$v" ] && echo HEAD || echo "refs/tags/$v:refs/tags/$v"
}
# Todo adentro de una función: si la descarga se corta a la mitad, no corre nada.
instalar() {
  antes= tenida=refs/horyzon/tenida destino=${HORYZON_DESTINO:-$HOME/.local/share/horyzon-desktop}
  trap restos EXIT
  local origen=${HORYZON_ORIGEN:-https://github.com/B1T64/horyzon-desktop.git} anterior=refs/horyzon/anterior tenia= otro
  [ "$(id -u)" != 0 ] || terminar "Corrélo con tu usuario, sin sudo: la contraseña la pide cuando hace falta."
  # shellcheck disable=SC1091
  # La base y no el nombre: Mint 27 usa los paquetes de Ubuntu 26.04, y el PPA los hace para esa base.
  [ "$(. /etc/os-release && echo "${UBUNTU_CODENAME:-} $(uname -m)")" = "resolute x86_64" ] || terminar "Por ahora Horyzon se instala solo en Ubuntu 26.04 y Linux Mint 27, de 64 bits (x86)."
  otro=$(readlink "$HOME/.local/bin/horyzon" || true)
  [[ -z $otro || $otro == "$destino"/* ]] || terminar "Horyzon ya está instalado desde ${otro%/bin/horyzon}. Para cambiarlo, primero: ${otro%/bin/horyzon}/instalar.sh sacar"

  # Un .git sin ninguna versión es una descarga que se cortó: se sigue en el mismo lugar.
  if [ -d "$destino/.git" ] && en rev-parse -q --verify HEAD > /dev/null 2>&1; then
    # Dura lo que dura la actualización: si ya está, la otra vez se cortó, y la que andaba es esa.
    en rev-parse -q --verify $tenida > /dev/null || en update-ref $tenida HEAD
    tenia=$(en rev-parse $tenida)
  fi
  if [ "${1:-}" = volver ]; then
    [ -n "$tenia" ] && en rev-parse -q --verify $anterior > /dev/null || terminar "No hay una versión anterior."
    antes=$tenia; en reset -q --keep $anterior
  else bajar; fi

  echo "3/4  Compilar (unos minutos)"
  "$destino/construir.sh" < /dev/null | grep -v '^LISTO$' || [ "${PIPESTATUS[0]}" = 0 ]
  antes= # desde acá el programa ya es el nuevo, y el código tiene que ser el mismo

  echo "4/4  Dejarlo listo para tu usuario"
  "$destino/instalar.sh" < /dev/null | grep -v '^LISTO$' || [ "${PIPESTATUS[0]}" = 0 ]
  [ -z "$tenia" ] || [ "$tenia" = "$(en rev-parse HEAD)" ] || en update-ref $anterior "$tenia"
  en update-ref -d $tenida
  echo "Quedó Horyzon $(cat "$destino/bin/version" 2> /dev/null || echo "sin número")."
  # Lo de la versión que acaba de entrar: el primer título de la lista y lo que tiene abajo.
  [ -z "$tenia" ] || [ "$tenia" = "$(en rev-parse HEAD)" ] || [ "${1:-}" = volver ] || awk '/^## /{n++} n==1' "$destino/CAMBIOS.md" 2> /dev/null || true
  echo "Cerrá sesión y, antes de poner la contraseña, elegí «Niri»: en Ubuntu, con la rueda de abajo a la derecha; en Mint, con el ícono a la derecha de tu nombre."
  ! en rev-parse -q --verify $anterior > /dev/null || echo "Para volver a la versión anterior: $destino/obtener.sh volver"
  echo "Para sacarlo: $destino/instalar.sh sacar"
  echo LISTO
}
bajar() {
  echo "1/4  Programas que hacen falta (puede pedirte la contraseña)"
  apt() { sudo env DEBIAN_FRONTEND=noninteractive apt-get -yq -o DPkg::Lock::Timeout=300 "$@" < /dev/null; }
  apt update
  apt install git ca-certificates

  echo "2/4  Horyzon, en $destino"
  if [ ! -d "$destino/.git" ] || ! en remote get-url origin > /dev/null 2>&1; then
    [ -z "$(find "$destino" -mindepth 1 -maxdepth 1 ! -name .git 2> /dev/null)" ] || terminar "En $destino ya hay otra cosa."
    git init -q -b main "$destino" 2> /dev/null; en remote add origin "$origen"
  fi
  local cual=${HORYZON_VERSION:-}
  [ -n "$cual" ] || cual=$(ultima)
  en fetch -q --update-shallow origin "$cual" # --update-shallow: la CI baja de una copia recortada
  antes=$tenia
  # Solo para adelante: quien ya tiene algo más nuevo que la última publicada se queda con eso.
  if [ -n "$tenia" ]; then en merge -q --ff-only 'FETCH_HEAD^{commit}'; else en reset -q --hard 'FETCH_HEAD^{commit}'; fi
  grep -rqs duxlabs/dux-repo /etc/apt/sources.list.d || sudo install -m644 "$destino/datos/duxlabs-ubuntu-dux-repo-resolute.sources" /etc/apt/sources.list.d/ < /dev/null
  # shellcheck disable=SC2046
  apt update && apt install $(grep -v '^#' "$destino/datos/paquetes.txt")
}
instalar "$@"; exit # todo en un renglón: al actualizarse, este archivo cambia mientras corre
