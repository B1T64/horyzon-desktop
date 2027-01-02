# SPDX-License-Identifier: GPL-3.0-only
# niri: pruebas/monitores/lanzar
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; export HORYZON_EXTENSION=3200x1080
# Dos monitores de mentira, segunda parte: paneles, dock, un juego en cada uno y el bloqueo.
. pruebas/encerrado.sh || exit 1
. pruebas/monitores/comun.sh
# Lo que se ve en el primero donde va el dock.
abajo() { local d; d=$(timeout 5 grim -g "760,1000 400x60" -t ppm - | md5sum | cut -c1-8); [ "$d" = d41d8cd9 ] && echo "sin foto" || echo "$d"; }
avisos() { avisar Chat mail-unread-symbolic "$1" hola; sleep .7; capa horyzon-emergentes; }
for m in 2 1; do niri msg action focus-monitor headless-$m; sleep .2; horyzon mostrar buscador; hasta "el buscador sale en el monitor $m, donde se está" "capa horyzon-buscador" $m; sleep .4; wtype -k Escape; hasta "y se cierra" "capa horyzon-buscador" ""; done
simulador mouse 3060 20; clic 3070 26; sleep .6; foto 1-panel; si "tocar la barra del segundo abre ahí, aunque se esté en el primero" "$(niri msg -j layers | python3 -c "import json,sys; print(*[c['output'][-1]+c['namespace'] for c in json.load(sys.stdin) if c['layer']=='Overlay'])")" "2horyzon-*"; wtype -k Escape; sleep .4
niri msg action focus-monitor headless-1; ventana pA A; hasta "una ventana en el primero" reparto "1:A 2:"; sleep .8; mover 400 400; a=$(abajo); foto 2-dock-en-1
niri msg action focus-monitor headless-2; sleep .8; foto 3-dock-en-2; si "al pasar al segundo, vacío, el dock no tapa la ventana del primero" "$(abajo)" "$a"
python3 pruebas/juego_falso.py steam_app_1 > "$T/juego.txt" 2>&1 & P=$!
hasta "juego en el segundo: lo ocupa entero" "tail -1 '$T/juego.txt'" "cuadros * 1280x853"; si "los avisos no salen encima" "$(avisos uno)" ""; foto 4-juego-en-2
niri msg action focus-monitor headless-1; niri msg action focus-workspace-down; sleep .3; ventana pB B; sleep .8; niri msg action focus-monitor headless-2; sleep .5; si "abrir algo en el otro monitor y volver al juego: siguen sin salir" "$(avisos otro)" ""; foto 4b-juego-vuelto; kill $P; sleep 6.5
niri msg action focus-monitor headless-1; sleep .5; si "sin juego, en el primero los avisos salen" "$(avisos dos)" 1; sleep 6.5
python3 pruebas/juego_falso.py steam_app_1 > "$T/juego.txt" 2>&1 & P=$!
hasta "juego en el primero: lo ocupa entero" "tail -1 '$T/juego.txt'" "cuadros * 1920x1080"; si "los avisos no salen encima" "$(avisos tres)" ""; kill $P; sleep .6
horyzon mostrar bloqueo; sleep 1.5; foto 5-bloqueado
wtype -s 200 prueba -k Return; sleep 1.2; si "se desbloquea" "$([ -e "$R/horyzon-bloqueado-$N" ] && echo no || echo si)" si
echo "fallas: $FALLAS"
