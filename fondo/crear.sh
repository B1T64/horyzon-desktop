#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Vuelve a hacer las seis fotos de repuesto (las que van si no hay placa de video, y mientras se dibuja la de la sesión). Pide construir.sh antes.
set -eu
aca=$(cd "$(dirname "$0")" && pwd); obra="$aca/../.trabajo/fondos"; mkdir -p "$obra"
# nombre, hora (UTC) en Buenos Aires y nubes: el mismo lugar durante un día, y una noche con la Vía Láctea.
while read -r n h e; do
  HORYZON_DIBUJO="$aca/dibujo" "$aca/../bin/horyzon-fondo" "$obra/foto.ppm" ancho=2560 alto=1440 muestras=40 descanso=0 semilla=21 lugar=3 aves=0 lat=-34.6 lon=-58.4 cuando="$(date -u -d "$h" +%s)" $e </dev/null
  ffmpeg -v error -y -i "$obra/foto.ppm" -q:v 3 -pix_fmt yuvj444p "$aca/$n.jpg" </dev/null
done <<X
dia 2026-10-14T18:00 nubes=1
tarde 2026-10-14T21:10 nubes=1
puesta 2026-10-14T21:45 nubes=1
arrebol 2026-10-14T22:00 nubes=1
crepusculo 2026-10-14T22:17 nubes=1
noche 2026-08-15T00:30 nubes=0
X
