# SPDX-License-Identifier: GPL-3.0-only
# antes: export QSG_RENDER_LOOP=threaded; sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['barra']['derecha'].remove('sistema'); json.dump(a,open(f,'w'))"
# Íconos en la bandeja: aparecen, responden a los tres botones, abren su menú y se van cuando se cierra el programa.
. pruebas/comun.sh
si() { if [ "$2" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
llego() { local i; for i in $(seq 30); do [ -s "$T/bandeja.txt" ] && break; sleep .15; done; si "$1" "$(tail -1 "$T/bandeja.txt")" "$2"; : > "$T/bandeja.txt"; }
lugar() { WAYLAND_DISPLAY=$H grim -t ppm -g "1660,14 62x26" - | md5sum; } # donde van los íconos
mudo() { local i; for i in $(seq 20); do [ "$(lugar)" = "$1" ] && break; sleep .15; done; lugar; }
: > "$T/bandeja.txt"; mover 960 600; sleep .4; for k in 1 2 3 4 5 6 7 8 9 10; do echo "   $k $(lugar)"; [ $k = 1 ] && foto 0-vacio; sleep .3; done; vacio=$(lugar)
python3 pruebas/bandeja_falsa.py uno mail-unread-symbolic >> "$T/bandeja.txt" 2>&1 & B1=$!
sleep 1.2; foto 1-uno
clic 1709 27; llego "clic" "uno clic"
clic 1709 27 med; llego "clic del medio" "uno clic del medio"
clic 1709 27 der; sleep .8; foto 2-menu; clic 1701 78; llego "elegir en su menú" "uno menú: Silenciar"
python3 pruebas/bandeja_falsa.py dos folder-symbolic solomenu >> "$T/bandeja.txt" 2>&1 & B2=$!
sleep 1.2; clic 1673 27; sleep .8; foto 3-dos; clic 1665 53; llego "uno que solo tiene menú lo abre con el clic común" "dos menú: Abrir"
kill $B1 $B2; mover 960 600; si "al cerrarse los programas se van los íconos" "$(mudo "$vacio")" "$vacio"; foto 4-nada
echo "fallas: $FALLAS"
