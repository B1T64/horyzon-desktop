# SPDX-License-Identifier: GPL-3.0-only
# antes: M=$T/motor; rm -rf "$M" "$T/muchas"; mkdir -p "$M"; printf '#!/bin/bash\nif [ "$1" = motor ]; then exec "%s" "$@" > >(exec python3 -u pruebas/muchaspantallas.py "%s/muchas"); fi\nexec "%s" "$@"\n' "$HORYZON_MOTOR" "$T" "$HORYZON_MOTOR" > "$M/horyzon"; ln -s "$HORYZON_MOTOR-fondo" "$M/horyzon-fondo"; chmod +x "$M/horyzon"; export HORYZON_MOTOR=$M/horyzon
# La parte de Ajustes: lo que se toca queda a prueba, Escape lo vuelve atrás sin cerrar el panel, y "Dejarla así" lo guarda.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { local d; for i in $(seq 40); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .1; done; if [ "$d" = "$3" ]; then echo "bien  $1: $d"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
escala() { niri msg -j outputs | python3 -c 'import json,sys; print(next(iter(json.load(sys.stdin).values()))["logical"]["scale"])'; }
abierto() { niri msg -j layers | grep -c '"horyzon-ajustes"'; }
guardado() { grep -c '^output' "$T/config/horyzon/niri.kdl"; }
abajo() { mover 960 700; simulador rueda 200; sleep .8; }
CIENTOVEINTICINCO="1084 403" OLVIDAR="1339 233"
horyzon mostrar ajustes; sleep 1.2; abajo; foto 1-seccion
clic $CIENTOVEINTICINCO; es "tocar 125% lo prueba" escala 1.25; sleep 2.5; foto 2-preguntando
wtype -k Escape; es "Escape lo vuelve atrás" escala 1.0; es "y no cierra los ajustes" abierto 1; es "ni guarda nada" guardado 0
sleep .5; clic $CIENTOVEINTICINCO; es "otra vez" escala 1.25; sleep 2; clic 1030 590; es "Dejarla así la guarda" guardado 1; sleep .6; foto 3-guardada
sleep 15; es "y no vuelve sola" escala 1.25; wtype -k Escape; es "sin nada a prueba, Escape cierra" abierto 0
horyzon mostrar ajustes; sleep 1.2; abajo; foto 4-olvidar; clic $OLVIDAR; es "Olvidar: como venía" escala 1.0; sleep 1.5; foto 5-olvidada; wtype -k Escape; sleep .4
touch "$T/muchas"; horyzon mostrar ajustes; sleep 1.2; abajo; foto 6-muchas; wtype -k Escape
echo "fallas: $FALLAS"
