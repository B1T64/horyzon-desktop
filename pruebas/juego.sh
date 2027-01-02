# SPDX-License-Identifier: GPL-3.0-only
# Un juego de mentira a pantalla completa (Wayland y X11): nada aparece encima ni le saca el teclado, los avisos se guardan, la pantalla no se bloquea sola y al salir vuelve todo.
# Para no esperar, los minutos de bloqueo se cuentan como segundos.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
si() { if [[ $2 == $3 ]]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
hasta() { local i d; for i in $(seq 40); do d=$(eval "$2"); [[ $d == $3 ]] && break; sleep .15; done; si "$1" "$d" "$3"; }
# ¿Se ve algo que no sea el juego (verde puro)? Sin contar la franja del medio, que se mueve, ni el puntero.
encima() { WAYLAND_DISPLAY=$H grim -t ppm - | python3 -c "
import sys; d=sys.stdin.buffer.read()[-1920*1080*3:]; f=1920*3; v=b'\0\xff\0'
n=sum(f//3-d[y*f:(y+1)*f].count(v) for y in list(range(0,400))+list(range(680,1080)))
print('nada' if n<1500 else f'algo de {n} puntos')"; }
capas() { niri msg -j layers | python3 -c "import json,sys; print(' '.join(c['namespace'] for c in json.load(sys.stdin) if c['layer']=='Overlay'))"; }
bloqueada() { [ -e "$R/horyzon-bloqueado-$N" ] && echo si || echo no; }
chat="hola equipo, voy por la izquierda! 123"
codigos=$(python3 -c "import sys; t=sys.argv[1]; u=list(dict.fromkeys(t)); print(*(9+u.index(c) for c in t))" "$chat") # wtype numera las teclas según aparecen
X=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$')
J=$T/juego-$modo.txt; DISPLAY=$X python3 pruebas/juego_falso.py steam_app_1 $modo > "$J" 2>&1 & P=$!
hasta "$modo: ocupa toda la pantalla" "tail -1 '$J'" "cuadros * 1920x1080"; si "$modo: y la tuvo desde el principio" "$(grep otra "$J")" ""; hasta "$modo: no se ve nada encima" encima nada
avisar Chat mail-unread-symbolic "Un mensaje" "hola"; sleep .6; si "$modo: un aviso no aparece" "$(encima) $(capas)" "nada "
simulador mouse 960 1079; sleep .6; si "$modo: el dock no sale al llevar el mouse abajo" "$(encima)" nada; simulador mouse 960 1; sleep .4; si "$modo: ni nada arriba" "$(encima)" nada
wtype -s 100 -d 12 "$chat" -s 100; hasta "$modo: lo que se escribe en el chat llega entero" "sed -n 's/^tecla //p' '$J' | xargs" "$codigos"
sleep 6.5; si "$modo: jugando sin tocar el teclado ni el mouse, la pantalla no se bloquea" "$(bloqueada)" no; foto $modo
[ "$(bloqueada)" = si ] && { wtype -s 200 prueba -k Return; sleep 1.2; }
niri msg action focus-workspace-down; sleep .6; avisar Chat mail-unread-symbolic "Otro mensaje" "hola"; hasta "$modo: al salir, los avisos se ven" capas "*emergentes*"; foto $modo-afuera
niri msg action focus-workspace-up; hasta "$modo: al volver, otra vez solo el juego" encima nada
si "$modo: y tiene el teclado" "$(grep teclado "$J" | tail -1)" "teclado si"; echo "        $(tail -1 "$J")"; kill $P
sleep 5.5; si "sin el juego sí se bloquea sola" "$(bloqueada)" si
echo "fallas: $FALLAS"
