# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Las ventanas se achican para entrar todas; el doble clic de la rueda acerca y aleja, Ctrl+Súper con el mouse solo mueve, y los clics caen donde se ve.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .5
ventana a A; quedo "una sola: todo el ancho" "A:1.1/1896 "
ventana b B; quedo "dos: la mitad cada una" "A:1.1/942 B:2.1/942 "
ventana c C; quedo "tres" "A:1.1/942 B:2.1/942 C:2.2/942 "
ventana d D; quedo "cuatro: en cuadros" "A:1.1/942 B:1.2/942 C:2.1/942 D:2.2/942 "; espero "y seguís en la nueva" "*D:1\* | 1 *"; sleep .4; foto 1-cuatro
# El teclado simulado sostiene Ctrl+Súper mientras el mouse hace lo suyo.
con_ctrl_super() { wtype -s 60 -M ctrl -P Control_L -M logo -P Super_L -s $(($1 + 400)) -m logo -p Super_L -m ctrl -p Control_L & local w=$!; sleep .5 ${HORYZON_LENTO:+.5}; shift; "$@"; wait $w; }
# Cuánto se parecen dos fotos, y qué se ve: el color del borde del foco dice dónde está cada ventana.
igual() { python3 - "$T/$1.png" "$T/$2.png" <<'P'
import sys
from PIL import Image, ImageChops
a,b=(Image.open(x).convert('RGB').crop((0,60,1920,1000)) for x in sys.argv[1:]); d=ImageChops.difference(a,b).convert('L'); h=d.histogram(); print('igual' if sum(h[24:])<a.width*a.height*.01 else 'distinta')
P
}
debe() { if [ "$2" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
S() { WAYLAND_DISPLAY=$H simulador "$@"; }
S mouse 1400 300; con_ctrl_super 500 S mouse 1410 310 izq; con_ctrl_super 900 S arrastrar 600 500 1500 500; sleep .5; foto 2-lejos; debe "de lejos, Ctrl+Súper y mantenido no acerca" "$(igual 1-cuatro 2-lejos)" igual
S mouse 1400 300; con_ctrl_super 700 S rueda -3; sleep .5; foto 2-rueda; debe "ni la rueda" "$(igual 1-cuatro 2-rueda)" igual
dos() { S mouse 1400 300; S mouse 1410 310 med 2; sleep .8; }
dos; foto 2-cerca; debe "el doble clic de la rueda, sí" "$(igual 1-cuatro 2-cerca)" distinta
espero "sin abrir la vista" "*C:1\** | 1 *, vista false"
con_ctrl_super 700 S rueda 2; sleep .5; foto 2-menos; debe "ya cerca, la rueda con Ctrl+Súper ajusta" "$(igual 2-cerca 2-menos)" distinta; con_ctrl_super 700 S rueda -2; sleep .5
S mouse 990 300; sleep .3; S mouse 1000 310 izq; sleep .4; espero "un clic cae en lo que se ve ahí" "*C:1\** | 1 *"
con_ctrl_super 900 S arrastrar 300 500 1500 500; sleep .5; foto 3-corrida; debe "arrastrar mueve el escritorio" "$(igual 2-cerca 3-corrida)" distinta
espero "sin mover ninguna ventana" "*C:1\** | 1 *"; quedo "siguen en su lugar" "A:1.1/942 B:1.2/942 C:2.1/942 D:2.2/942 "
super -k Left; sleep .6; foto 4-foco; debe "con las flechas va a la otra ventana" "$(igual 3-corrida 4-foco)" distinta
con_ctrl_super 500 S mouse 960 540 izq; sleep .5; foto 5-clic; debe "un clic sin mover no aleja" "$(igual 4-foco 5-clic)" igual
con_ctrl_super 700 S rueda 9; sleep .5; super -k Right; sleep .6; foto 6-lejos; debe "y la rueda para el otro lado, aleja" "$(igual 1-cuatro 6-lejos)" igual
quedo "todo en su lugar" "A:1.1/942 B:1.2/942 C:2.1/942 D:2.2/942 "
dos; foto 7-rueda; debe "acerca otra vez" "$(igual 6-lejos 7-rueda)" distinta
niri msg action focus-workspace 2; sleep .6; niri msg action focus-workspace 1; sleep .6; foto 8-volvio; debe "cambiar de escritorio la deja como siempre" "$(igual 6-lejos 8-volvio)" igual
dos; horyzon mostrar buscador; sleep .8; foto 9-buscador; wtype -k Escape; sleep .5
foto 10-fin; debe "abrir el buscador la aleja" "$(igual 6-lejos 10-fin)" igual
niri msg action close-window --id "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['title']=='B'))")"; quedo "cerrar una: las otras crecen" "A:1.1/942 C:2.1/942 D:2.2/942 "
S mouse 1400 300; sleep 1; foto 11-tres; S mouse 1410 310 med 2; sleep .8; foto 12-doble; debe "doble clic de la rueda acerca en los cuadros" "$(igual 11-tres 12-doble)" distinta
S mouse 950 530; S mouse 960 540 med 2; sleep .8; foto 13-doble; debe "y otro aleja" "$(igual 11-tres 13-doble)" igual
horyzon acomodar lado; quedo "elegís una al lado de la otra" "A:1.1/624 C:2.1/624 D:3.1/624 "; ventana e E; quedo "y la siguiente respeta esa forma" "A:1.1/465 C:2.1/465 D:*.1/465 E:*.1/465 "
super v; sleep .5; echo "        flotando: $(planta)"
echo "fallas: $FALLAS"
