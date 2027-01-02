# SPDX-License-Identifier: GPL-3.0-only
# Arrastrar y arrepentirse: Escape con algo en la mano, soltar afuera, soltar donde estaba. Nada tiene que moverse ni quedar colgado.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
capa() { niri msg -j layers | grep -c "\"horyzon-$1\""; }
guardado() { python3 -c "
import json
try: a=json.load(open('$T/config/horyzon/ajustes.json'))
except OSError: a={}
print({k:a.get(k) for k in ('barra','sueltas','fijadas','dockIcono')})"; }
es() { local d; sleep .7; d=$(eval "$2"); if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
tiene() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); WAYLAND_DISPLAY=$H simulador arrastrar "$1" "$2" "$3" "$4" izq "$(($5 * ${HORYZON_LENTO:-1}))" & sleep .9; } # lo que se tiene agarrado se estira igual que las esperas
ventana a A; sleep .6; ventana b B; sleep .6
horyzon mostrar editar; sleep 1.2; A=$(guardado)
tiene 1738 27 500 300 1800; foto 1-en-la-mano; wtype -k Escape; sleep .3; foto 2-escape; wait $!; es "Escape con una pieza en la mano la deja donde estaba" guardado "$A"; es "y no sale de la edición" "capa edicion" 1
horyzon mostrar nada; sleep .4; horyzon mostrar editar; sleep 1
tiene 1738 27 1600 27 100; wait $!; es "soltarla en la misma zona" "echo" ""; foto 3-misma
B=$(guardado); tiene 600 27 600 500 1800; wtype -k Escape; sleep .2; foto 4-barra; wait $!; es "Escape con la barra en la mano la deja donde estaba" guardado "$B"; es "y tampoco sale" "capa edicion" 1; foto 5-barra
lleva 600 27 600 300; sleep .9; [ "$(guardado)" != "$B" ] && echo "bien  y se puede volver a agarrar" || { echo "MAL   la barra quedó trabada"; FALLAS=$((FALLAS+1)); }; wtype -M ctrl -k z -m ctrl
clic 400 300 der; sleep .6; foto 6-catalogo; B=$(guardado); tiene 825 405 960 850 1800; foto 7-del-catalogo; wtype -k Escape; sleep .3; foto 8-catalogo-escape; wait $!; es "Escape con algo del catálogo en la mano no lo agrega" guardado "$B"; es "ni sale" "capa edicion" 1
wtype -k Escape; sleep .3; wtype -k Escape; es "sin nada en la mano, sale" "capa edicion" 0
horyzon mostrar nada; sleep .6
D=$(donde); lleva $(icono 1 2 2 0) 27 960 700; es "un ícono de la barra soltado en el medio de la pantalla" donde "$D"
tiene $(icono 1 2 2 0) 27 400 27 1500; foto 9-icono; wtype -k Escape; wait $!; sleep .5; foto 10-icono; echo "        $(donde)"
echo "fallas: $FALLAS"
