# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; printf '[Desktop Entry]\nType=Application\nName=Quetzal\nIcon=calculator\nExec=foot -a quetzal -T N sleep 90\n' > "$T/datos/applications/quetzal.desktop"
# Cerrar una ventana con el mouse: desde el panel del clic derecho, con el clic del medio, desde el buscador, a la fuerza si no responde y con un juego a pantalla completa.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
hay() { niri msg -j windows | python3 -c "import json,sys; print(*sorted(w['title'] for w in json.load(sys.stdin)))"; }
hasta() { local d; for i in $(seq 30); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
CERRAR="370 214"
ventana pA A; sleep .5; ventana pB B; sleep .5; ventana pC C; sleep .9
pulsa $(icono 1 1 3 0) 26 der; sleep .7; foto 1-panel; pulsa $CERRAR; hasta "el panel es de la ventana señalada, no de la que está en uso" hay "B C"
sleep .4; hasta "y se va solo al cerrarla" "niri msg -j layers | grep -c horyzon-acomodar" 0
pulsa $(icono 1 1 2 0) 26 medio; hasta "clic del medio en un ícono" hay "C"
foot -a pD -T D sleep 90 > /dev/null 2>&1 & D=$!; sleep .9; kill -STOP $D
pulsa $(icono 1 2 2 0) 26 der; sleep .7; pulsa $CERRAR; sleep 1.5; foto 2-noresponde; hasta "una que no responde sigue" hay "C D"; pulsa $CERRAR; hasta "y se la puede forzar" hay "C"
ventana quetzal N; sleep .9; horyzon mostrar buscador quetzal; sleep .9; foto 3-buscador; pulsa 800 315 der; sleep .6; foto 3-menu; pulsa 860 $((315+6+34*2+17)); hasta "desde el buscador" hay "C"
foot -F -a org.vinegarhq.Sober -T Sober sleep 90 > /dev/null 2>&1 & sleep 1.2; foto 4-juego; super; sleep .9; foto 5-vista
pulsa $(icono 1 2 2 0) 26 der; sleep .8; foto 6-juego-panel; pulsa $CERRAR; hasta "un juego a pantalla completa, desde la vista de ventanas" hay "C"
echo "fallas: $FALLAS"
