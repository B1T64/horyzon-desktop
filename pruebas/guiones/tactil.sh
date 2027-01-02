# SPDX-License-Identifier: GPL-3.0-only
# antes: mkdir -p "$T/aparatos"; echo "E:ID_INPUT_TOUCHPAD=1" > "$T/aparatos/c13:70"; export HORYZON_APARATOS=$T/aparatos
# Una notebook de mentira: el panel táctil sale en Ajustes, de fábrica tocar es hacer clic, y lo elegido queda escrito y niri lo acepta.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { local d; for i in $(seq 40); do d=$(eval "$2"); [[ $d == "$3" ]] && break; sleep .15; done; if [[ $d == "$3" ]]; then echo "bien  $1: $d"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
ajusta() { python3 -c 'import socket,sys; s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.sendall(sys.argv[2].encode()+b"\n")' "$R/horyzon-$N.sock" "{\"hace\":\"ajustar\",\"parche\":$1}"; }
E=$T/config/horyzon/entrada.kdl
es "de fábrica, tocar es clic" "grep -o 'touchpad {.*}' niri/horyzon.kdl" "touchpad { tap; natural-scroll; dwt; }"
es "y no se escribe nada de más" "grep -c touchpad '$E'" 0
ajusta '{"tactil":{"tocar":false,"velocidad":0.5}}'
es "lo elegido queda escrito, y lo demás como venía" "grep -o 'touchpad {.*}; }' '$E'" "touchpad { accel-speed 0.50; natural-scroll; dwt; }; }"
es "y niri lo acepta" "niri validate -c '$T/niri.kdl' > /dev/null 2>&1 && echo si" si
horyzon mostrar ajustes; sleep 1.2; mover 960 600; for i in $(seq 9); do simulador rueda 3 > /dev/null 2>&1; sleep .1; done; sleep .6; foto 1-ajustes
ajusta '{"tactil":null}'; es "olvidado, no queda nada" "grep -c touchpad '$E'" 0
echo "fallas: $FALLAS"
