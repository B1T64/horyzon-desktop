#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# ¿Alcanzan el niri y el Quickshell de esta PC? A los más viejos les faltan cosas que Horyzon usa. Si no alcanzan, lo dice y termina con 1.
alcanza() { # nombre programa mínima
  local hay; hay=$("$2" --version 2> /dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1)
  [ -n "$hay" ] || { echo "No pude saber qué versión de $1 hay; Horyzon necesita la $3 o una más nueva."; return 1; }
  [ "$(printf '%s\n' "$3" "$hay" | sort -V | head -1)" = "$3" ] || { echo "Hay $1 $hay y Horyzon necesita la $3 o una más nueva. Actualizalo y repetí el comando."; return 1; }
}
mal=0
if command -v niri > /dev/null; then alcanza niri niri 26.12 || mal=1; else echo "Falta instalar niri"; fi
if command -v quickshell > /dev/null; then alcanza Quickshell quickshell 0.3.0 || mal=1
elif [ ! -x "$(dirname "$(readlink -f "$0")")/.trabajo/quickshell/usr/bin/quickshell" ]; then echo "Falta instalar Quickshell"; fi
exit $mal
