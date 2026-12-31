#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Vuelve a dibujar los fondos (unos 6 minutos con dos núcleos). Hace falta solo si cambia horizonte.cpp.
set -eu
aca=$(cd "$(dirname "$0")" && pwd); obra="$aca/../.trabajo/fondos"; mkdir -p "$obra"
g++ -std=c++23 -O3 -march=native -ffast-math -Wall -Wextra "$aca/horizonte.cpp" -o "$obra/horizonte"
# nombre, grados del sol sobre el horizonte, luz
printf '%s\n' 'dia 38 2.6' 'tarde 7 1.7' 'puesta 1.2 1.25' 'arrebol -2 1.25' 'crepusculo -5 1.1' 'noche -9 .5' | xargs -P2 -L1 sh -c '
  HILOS=1 nice -n 19 "$1/horizonte" 2560 1440 "$3" "$1/$2.ppm" 8 "$4"
  ffmpeg -v error -y -i "$1/$2.ppm" -q:v 3 -pix_fmt yuvj444p "$0/$2.jpg" </dev/null; rm "$1/$2.ppm"; echo "$2 listo"' "$aca" "$obra"
