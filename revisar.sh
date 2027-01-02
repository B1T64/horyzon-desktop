#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# ¿Alcanza el Quickshell de esta PC? Con uno más viejo faltan cosas que Horyzon usa. Si no alcanza, lo dice y termina con 1.
minima=0.3.0
q=$(command -v quickshell) || { [ -x "$(dirname "$(readlink -f "$0")")/.trabajo/quickshell/usr/bin/quickshell" ] || echo "Falta instalar Quickshell"; exit 0; }
hay=$("$q" --version 2> /dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1)
[ -n "$hay" ] || { echo "No pude saber qué versión de Quickshell hay; Horyzon necesita la $minima o una más nueva."; exit 1; }
[ "$(printf '%s\n' "$minima" "$hay" | sort -V | head -1)" = "$minima" ] || { echo "Hay Quickshell $hay y Horyzon necesita la $minima o una más nueva. Actualizalo y repetí el comando."; exit 1; }
