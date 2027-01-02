#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Compila el motor, corre las pruebas y deja el programa en bin/. Dice LISTO o ERROR.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
export TMPDIR=$PWD/.trabajo/tmp; mkdir -p "$TMPDIR" bin
version() { # "0.2.0 (3cd2863, 2027-01-01)", "0.2.0 y 12 cambios más (…)" o "sin número (…)"
  local v='sin número' n=0 d; d=$(git describe --tags --long --match 'v[0-9]*' --exclude '*-*' 2>/dev/null) && { v=${d%-*-*}; v=${v#v}; n=${d%-*}; n=${n##*-}; }
  [ "$n" = 0 ] || v="$v y $n cambios más"
  [ -e .git ] && git log -1 --date=short --format="$v (%h, %ad)"
}
# En Ubuntu 24.04 y Linux Mint 22 el cmake y el g++ de siempre son viejos: construir-quickshell.sh deja un cmake nuevo y paquetes-noble.txt trae g++-14.
if [ "$(. /etc/os-release && echo "${UBUNTU_CODENAME:-}")" = noble ]; then export PATH=$PWD/.trabajo/cmake/bin:$PATH CC=gcc-14 CXX=g++-14; fi
raiz=(); pkg-config --exists wayland-client wayland-protocols 2>/dev/null || raiz=(-DHORYZON_SYSROOT="$PWD/.trabajo/sysroot")
if cmake -S nucleo -B .trabajo/obra -G Ninja "${raiz[@]}" >.trabajo/construir.log 2>&1 &&
   nice -n 10 ninja -C .trabajo/obra -j4 >>.trabajo/construir.log 2>&1 &&
   (cd .trabajo/obra && ./pruebas >>../construir.log 2>&1); then
  cp -rT .trabajo/obra/complementos bin/complementos && install -m755 .trabajo/obra/horyzon bin/horyzon && install -m755 .trabajo/obra/horyzon-fondo bin/horyzon-fondo && { version > bin/version || rm -f bin/version; } && echo LISTO
else tail -25 .trabajo/construir.log; echo ERROR; exit 1; fi
