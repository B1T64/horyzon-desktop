# SPDX-License-Identifier: GPL-3.0-only
# a mano: necesita el grupo de memoria que le da pruebas/memoria.sh
# Aviso de poca memoria. La presión es de verdad, pero de un grupo propio con tope de 300 MB: la PC no se entera. Cuánta queda es de mentira.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
[ -n "$HORYZON_PRESION" ] || { echo "salteado: va con pruebas/memoria.sh"; echo "fallas: 0"; return; }
python3 -c "import ctypes,time; ctypes.CDLL(None).prctl(15,b'gordo'); b=bytearray(b'x')*(150<<20); time.sleep(70)" & G=$!
queda() { printf 'MemTotal: 10485760 kB\nMemAvailable: %s kB\n' "$1" > "$T/meminfo"; }
avisos() { niri msg -j layers | python3 -c "import json,sys; print(sum(c['namespace']=='horyzon-emergentes' for c in json.load(sys.stdin)))"; }
si() { [ "$2" = "$3" ] && echo "bien  $1" || { echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); }; }; FALLAS=0
: > "$T/apretar"; sleep 5
si "el grupo de prueba espera por memoria de verdad" "$(awk '/^some/{split($5,a,"="); print (a[2]>400000)}' "$HORYZON_PRESION")" 1
si "si queda bastante, no molesta" "$(avisos)" 0
python3 pruebas/juego_falso.py steam_app_1 > "$T/juego.txt" 2>&1 & J=$!; for i in $(seq 40); do grep -q 1920x1080 "$T/juego.txt" && break; sleep .2; done; sleep .5
queda 700000; sleep 5; si "jugando tampoco, aunque quede poca" "$(avisos)" 0; kill $J; sleep .5
for i in $(seq 30); do [ "$(avisos)" = 1 ] && break; sleep .2; done; sleep .6; foto 1-aviso
si "con poca, avisa" "$(avisos)" 1
pulsa 1637 139; for i in $(seq 20); do kill -0 $G 2>/dev/null || break; sleep .2; done
si "el botón cierra lo que más ocupa" "$(kill -0 $G 2>/dev/null && echo vive || echo cerrado)" cerrado
sleep 3; si "y no insiste enseguida, aunque siga faltando" "$(avisos)" 0; foto 2-cerrado
echo "fallas: $FALLAS"
