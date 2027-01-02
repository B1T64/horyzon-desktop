# encerrado
# SPDX-License-Identifier: GPL-3.0-only
# antes: mkdir -p "$T/falsos"; rm -f "$T/orden"; printf '#!/bin/sh\necho "$*" >> "%s/orden"\n' "$T" > "$T/falsos/systemctl"; chmod +x "$T/falsos/systemctl"; export PATH=$T/falsos:$PATH
# antes: printf '#!/bin/sh\nexec %s "$@"\n' "$HORYZON_MOTOR" > "$T/motor"; printf '#!/bin/sh\necho "$1" >> %s/dibujados; sleep 1; cp %s/fondo/noche.jpg "$1"\n' "$T" "$PWD" > "$T/motor-fondo"; : > "$T/dibujados"; chmod +x "$T"/motor*; export HORYZON_MOTOR=$T/motor
# Mucha gente hace doble clic en todo. Donde va uno, el segundo no puede apagar la PC, cerrar otra ventana ni cerrar lo que recién se abrió.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
[ "$(command -v systemctl)" = "$T/falsos/systemctl" ] || { echo "MAL   el systemctl es el de verdad: no sigo"; return; }
capa() { niri msg -j layers | grep -c "\"horyzon-$1\""; }
# Espera un rato antes de mirar: lo que está mal pasa después del segundo clic.
sigue() { local d; sleep .9; d=$(eval "$2"); if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
doble() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); WAYLAND_DISPLAY=$H simulador mouse "$1" "$2" izq 2; }
ordenes() { grep -c '^poweroff' "$T/orden" 2>/dev/null || true; }

doble 1857 27; sigue "un ícono de la barra deja el panel abierto" "capa control" 1; foto 1-panel; wtype -k Escape; sleep .5
pulsa 1888 27; sleep .8; foto 2-sesion; doble 1780 234; sigue "Apagar no apaga sin preguntar" ordenes 0; foto 3-pregunta
pulsa 1780 234; sigue "y el clic que contesta, sí" ordenes 1
for v in A B C; do ventana org.gnome.Nautilus $v; sleep .6; done; espero "tres ventanas" "A:1 B:1 C:1\* *"
doble $(boton 3 3 0) 26; sigue "la X cierra una sola" a_la_vista 2; foto 4-equis
doble $(boton 1 2 0) 26; sigue "minimizar guarda una sola" a_la_vista 1; foto 5-minimizar
horyzon minimizar; sleep .5; horyzon mostrar nada; sleep .3; D=$(a_la_vista)
DOCK=1047; mover $DOCK 1078; sleep .9; doble $DOCK 1040; sigue "el dock abre el programa una sola vez" a_la_vista $((D+1)); foto 6-dock
for c in uno dos tres cuatro; do simulador copiar "copia $c" & sleep .5; done; horyzon mostrar copiado; sleep .8; foto 7-copiado
doble 1874 121; sleep .9; foto 8-borrada; pulsa 1600 121; sigue "el tacho borra una sola copia" "simulador pegar" "copia tres"
horyzon mostrar ajustes; sleep 1.5; mover 960 224; for i in 1 2 3 4; do simulador rueda -10; done; sleep .6; doble 700 224; sleep 4; foto 7-fondo
sigue "elegir el paisaje que dibuja la PC dibuja uno solo" "grep -c horyzon-fondo/ '$T/dibujados'" 1; wtype -k Escape; sleep .6
# Lo que se aprieta seguido, no: dos clics en la flecha son dos meses.
mes() { python3 -c "
import sys; from PIL import Image, ImageChops
a,b=(Image.open('$T/'+x+'.png').convert('L').crop((690,60,870,100)) for x in sys.argv[1:]); print('igual' if sum(ImageChops.difference(a,b).histogram()[40:])<20 else 'distinto')" "$@"; }
horyzon mostrar avisos; sleep .6; foto 9-mes; pulsa 881 79; sleep .5; pulsa 881 79; sleep .9; mover 1000 400; foto 10-dos-clics
pulsa 750 79; sleep .5; doble 881 79; sleep .9; mover 1000 400; foto 11-doble
sigue "la flecha del calendario avanza dos meses" "mes 10-dos-clics 11-doble" igual; sigue "y se movió" "mes 9-mes 11-doble" distinto
echo "fallas: $FALLAS"
