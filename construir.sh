#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Compila el motor, corre las pruebas y deja el programa en bin/. Dice LISTO o ERROR.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
export TMPDIR=$PWD/.trabajo/tmp; mkdir -p "$TMPDIR" bin
raiz=(); pkg-config --exists wayland-client wayland-protocols 2>/dev/null || raiz=(-DHORYZON_SYSROOT="$PWD/.trabajo/sysroot")
if cmake -S nucleo -B .trabajo/obra -G Ninja "${raiz[@]}" >.trabajo/construir.log 2>&1 &&
   nice -n 10 ninja -C .trabajo/obra -j4 >>.trabajo/construir.log 2>&1 &&
   (cd .trabajo/obra && ./pruebas >>../construir.log 2>&1); then
  cp -rT .trabajo/obra/complementos bin/complementos && install -m755 .trabajo/obra/horyzon bin/horyzon && install -m755 .trabajo/obra/horyzon-fondo bin/horyzon-fondo && echo LISTO
else tail -25 .trabajo/construir.log; echo ERROR; exit 1; fi
