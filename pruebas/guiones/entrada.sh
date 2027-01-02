# SPDX-License-Identifier: GPL-3.0-only
# antes: mkdir -p "$T/config/horyzon"; echo 'input { keyboard { xkb { layout "de"; }; }; }' > "$T/config/horyzon/pc.kdl"
# Mouse y teclado desde Ajustes. Qué teclado quedó lo dice niri; del mouse se mira lo escrito y que niri lo acepte: en la pantalla de mentira no hay uno de verdad.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { local d; for i in $(seq 40); do d=$(eval "$2"); [[ $d == "$3" ]] && break; sleep .15; done; if [[ $d == "$3" ]]; then echo "bien  $1: $d"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
teclado() { niri msg -j keyboard-layouts | python3 -c 'import json,sys; k=json.load(sys.stdin); print(k["names"][k["current_idx"]])'; }
pedir() { python3 -c 'import os,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.sendall(sys.argv[2].encode()+b"\n")' "$R/horyzon-$N.sock" "$1"; }
ajusta() { pedir "{\"hace\":\"ajustar\",\"parche\":$1}"; }
E=$T/config/horyzon/entrada.kdl
es "sin tocar nada manda pc.kdl" teclado German; es "y no se escribe nada para niri" "grep -c '^input' '$E'" 0
ajusta '{"teclado":{"idioma":"latam","variante":""}}'; es "elegido en Ajustes, gana" teclado "Spanish (Latin American)"
ajusta '{"teclado":{"idioma":"es","variante":"dvorak"}}'; es "con una variante" teclado "Spanish (Dvorak)"
ajusta '{"teclado":{"idioma":"us\"; } spawn \"x","variante":""}}'; es "un nombre inventado no entra" teclado German
ajusta '{"teclado":null}'; es "olvidado, vuelve a mandar pc.kdl" teclado German
ajusta '{"mouse":{"velocidad":0.25,"aceleracion":false,"ruedaAlReves":true,"zurdo":true}}'
es "el mouse queda escrito" "grep -o 'mouse {.*' '$E'" 'mouse { accel-speed 0.25; accel-profile "flat"; natural-scroll; left-handed; }; }'
es "y niri lo acepta" "niri validate -c '$T/niri.kdl' > /dev/null 2>&1 && echo si" si
horyzon mostrar ajustes; sleep 1.2; mover 960 600; for i in $(seq 9); do simulador rueda 3 > /dev/null 2>&1; sleep .1; done; sleep .6; foto 1-mouse
pulsa 1180 792; sleep .3; wtype -d 30 "spanish latin"; sleep .8; foto 2-buscado # el buscador, como lo usa una persona
pulsa 700 845; es "buscado y elegido con el mouse" teclado "Spanish (Latin American)"; sleep 1.5; foto 3-elegido
ajusta '{"mouse":null}'; es "olvidado, no queda nada" "grep -c 'mouse {' '$E'" 0
echo "fallas: $FALLAS"
