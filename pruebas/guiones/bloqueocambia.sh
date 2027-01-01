# SPDX-License-Identifier: GPL-3.0-only
# antes: export HORYZON_INTERFAZ=$T/copia/interfaz; rm -rf "$T/copia"; mkdir -p "$T/copia"; cp -r interfaz "$T/copia/"; for d in fondo datos bin; do ln -sfn "$PWD/$d" "$T/copia/$d"; done
# Si cambian los archivos de la interfaz con la pantalla bloqueada (una actualización), sigue bloqueada. La marca no alcanza para saberlo: se mira la pantalla.
. pruebas/comun.sh
igual() { python3 - "$T/$1.png" "$T/$2.png" <<'P'
import sys
from PIL import Image, ImageChops, ImageDraw
a, b = (Image.open(x).convert('RGB') for x in sys.argv[1:])
for x in a, b: ImageDraw.Draw(x).rectangle((600, 150, 1320, 400), 0) # la hora cambia sola
h = ImageChops.difference(a, b).convert('L').histogram(); print('igual' if sum(h[24:]) < a.width * a.height * .002 else 'distinta')
P
}
debe() { if [ "$2" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
foto 0-abierta; horyzon mostrar bloqueo; sleep 1.5; foto 1-bloqueo; debe "se bloqueó" "$(igual 0-abierta 1-bloqueo)" distinta
for f in servicios/Tema servicios/Motor seguridad/Bloqueo; do echo "// cambio" >> "$T/copia/interfaz/$f.qml"; done; sleep 4; foto 2-cambiada; debe "cambiaron los archivos y sigue bloqueada" "$(igual 1-bloqueo 2-cambiada)" igual
kill -9 "$(interfaz)"; sleep 3.5; foto 3-revivida; debe "y si después se cae, también" "$(igual 1-bloqueo 3-revivida)" igual
wtype -s 200 prueba -k Return; sleep 1.5; foto 4-abierta; debe "con la contraseña se abre" "$(igual 1-bloqueo 4-abierta)" distinta
echo "fallas: $FALLAS"
