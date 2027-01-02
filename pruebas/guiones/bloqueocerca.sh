# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Con la pantalla bloqueada la cámara no se acerca, no se mueve ni deja ver nada, aunque ya estuviera cerca o a medio arrastrar.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
S() { WAYLAND_DISPLAY=$H simulador "$@"; }
con_ctrl_super() { wtype -s 60 -M ctrl -P Control_L -M logo -P Super_L -s $(($1 + 400)) -m logo -p Super_L -m ctrl -p Control_L & local w=$!; sleep .5 ${HORYZON_LENTO:+.5}; shift; "$@"; wait $w; }
# Todo menos la hora y el cursor, que cambian solos.
igual() { python3 - "$T/$1.png" "$T/$2.png" <<'P'
import sys
from PIL import Image, ImageChops, ImageDraw
a, b = (Image.open(x).convert('RGB') for x in sys.argv[1:])
for x in a, b: ImageDraw.Draw(x).rectangle((600, 150, 1320, 400), 0)
h = ImageChops.difference(a, b).convert('L').histogram(); print('igual' if sum(h[24:]) < a.width * a.height * .002 else 'distinta')
P
}
debe() { if [ "$2" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
abrir() { wtype prueba; wtype -k Return; sleep 1.5; [ -e "$R/horyzon-bloqueado-$N" ] && debe "se abre con la contraseña" no si; }
for v in A B C D; do ventana p$v $v; sleep .3; done; S mouse 1400 300 izq; sleep 1; foto 0-lejos
horyzon mostrar bloqueo; sleep 1.5; foto 1-bloqueo; abrir
S mouse 1400 300; S mouse 1410 310 med 2; sleep .8; foto 2-cerca; debe "está cerca" "$(igual 0-lejos 2-cerca)" distinta
# Se bloquea mientras el mouse la está arrastrando.
con_ctrl_super 1500 S arrastrar 1500 800 300 300 & sleep .9; horyzon mostrar bloqueo; wait $!; sleep 1.2; foto 3-arrastrando; debe "bloqueada a medio arrastrar: se ve el bloqueo entero" "$(igual 1-bloqueo 3-arrastrando)" igual
S mouse 1400 300; con_ctrl_super 700 S rueda -3; sleep .4; foto 4-rueda; debe "la rueda no acerca" "$(igual 1-bloqueo 4-rueda)" igual
S mouse 950 530; S mouse 960 540 med 2; horyzon acercar; niri msg action toggle-window-zoom; sleep .8; foto 5-doble; debe "ni el doble clic ni las órdenes" "$(igual 1-bloqueo 5-doble)" igual
debe "sigue bloqueada" "$([ -e "$R/horyzon-bloqueado-$N" ] && echo si)" si
abrir; foto 6-abierta; debe "al abrir, se ve todo de lejos" "$(igual 0-lejos 6-abierta)" igual
echo "fallas: $FALLAS"
