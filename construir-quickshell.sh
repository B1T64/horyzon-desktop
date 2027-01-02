#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Para Ubuntu 24.04 y Linux Mint 22, que no tienen paquete de Quickshell y traen un Qt viejo (hace falta 6.6 o más):
# baja Qt, CMake y Quickshell en las versiones de datos/descargas-noble.txt, comprueba sus sumas y compila Quickshell
# en .trabajo/quickshell, donde lo busca "iniciar". No instala nada en el sistema.
# Pide los paquetes de datos/paquetes-noble.txt. Dice LISTO o ERROR.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
trap '[ $? = 0 ] && echo LISTO || echo ERROR' EXIT
lista=$PWD/datos/descargas-noble.txt
t=$PWD/.trabajo; export TMPDIR=$t/tmp; d=$t/descargas; mkdir -p "$TMPDIR" "$d"
while read -r suma url; do
  a=$d/${url##*/}
  echo "$suma  $a" | sha256sum -c --status 2>/dev/null || { curl -fsSL --retry 3 -o "$a" "$url"; echo "$suma  $a" | sha256sum -c --quiet; }
done < <(grep -v '^#' "$lista")
cmake=$t/cmake/bin/cmake q=$t/qt f=$t/fuentes/quickshell
# Se vuelve a extraer todo cuando cambia la lista.
if ! cmp -s "$lista" "$d/extraido"; then
  rm -rf "$d/extraido" "$t/cmake" "$q" "$f"; mkdir -p "$t/cmake" "$q/lib" "$f"
  tar -xzf "$d"/cmake-*.tar.gz -C "$t/cmake" --strip-components=1
  tar -xzf "$d"/4f508be*.tar.gz -C "$f" --strip-components=1
  for a in "$d"/*.7z; do
    case $a in *icu-linux*) en=$q/lib ;; *) en=$q ;; esac
    (cd "$en" && "$cmake" -E tar xf "$a")
  done
  cp "$lista" "$d/extraido"
fi
# GIT_REVISION: el código viene sin git. Sin el informe de caídas: pide cpptrace, que no está en 24.04, e "iniciar" igual lo apaga.
"$cmake" -S "$f" -B "$f/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_COMPILER=g++-14 -DCMAKE_PREFIX_PATH="$q" \
  -DCMAKE_INSTALL_PREFIX="$t/quickshell/usr" -DCMAKE_INSTALL_RPATH="$q/lib" -DCRASH_HANDLER=OFF -DDISTRIBUTOR=Horyzon \
  -DGIT_REVISION=4f508be500dea6e5732cc3d50382a0048b17e7b1
nice -n 15 ninja -C "$f/build" -j"${TAREAS:-4}"
"$cmake" --install "$f/build"
