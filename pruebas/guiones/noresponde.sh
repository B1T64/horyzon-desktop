# SPDX-License-Identifier: GPL-3.0-only
# Ventanas que no se cierran: a los 5 segundos sale un aviso con Forzar y Esperar, solo si el programa está colgado.
# Uno que pregunta si guardar no cuenta. Nada se fuerza solo, y en X11 se cierra el programa de esa ventana y ningún otro.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
hay() { niri msg -j windows | python3 -c "import json,sys; print(*sorted(w['title'] for w in json.load(sys.stdin)))"; }
id() { niri msg -j windows | python3 -c "import json,sys; print(next((w['id'] for w in json.load(sys.stdin) if w['title']==sys.argv[1]),''))" "$1"; }
cerrar() { niri msg action close-window --id "$(id "$1")"; }
vivo() { [ -n "$(ps -o pid= -p "$1" 2>/dev/null)" ] && echo vivo || echo cerrado; }
es() { if [ "$2" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
hasta() { local d; for i in $(seq 60); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; es "$1" "$d" "$3"; }
avisos() { niri msg -j layers | grep -o '"horyzon-emergentes"' | wc -l; }
abre() { local que=$1; shift; python3 "pruebas/$que.py" "$@" > "$T/$1.txt" 2>&1 & P=$!; for i in $(seq 40); do [ -n "$(id "$1")" ] && break; sleep .15; done; sleep .4; }
terco() { abre terco "$@"; }
FORZAR="1618 155" ESPERAR="1687 155" # los botones del aviso, con tres renglones de texto
# Los 5 segundos del programa son de reloj: estas esperas no se alargan en una máquina lenta, como las demás.
reloj() { command sleep "$1"; }
ESPERA=6.5
export DISPLAY=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$')

for x in "" x11; do n=${x:-wayland}
  terco "Uno$x" $x; A=$P; terco "Dos$x" $x; B=$P
  cerrar "Uno$x"; reloj $ESPERA; foto "$n-pregunta"
  es "$n: pregunta si guardar y no sale el aviso" "$(grep -c pregunta "$T/Uno$x.txt") $(avisos)" "1 0"
  kill -STOP $A; cerrar "Uno$x"; reloj 3.5; es "$n: a los 3 segundos todavía no" "$(avisos)" 0
  hasta "$n: colgado, sale el aviso" avisos 1; sleep .8; foto "$n-colgado"
  pulsa $ESPERAR; hasta "$n: Esperar lo saca" avisos 0; es "$n: y no cierra nada" "$(vivo $A) $(vivo $B)" "vivo vivo"
  kill -CONT $A; sleep .6; kill -STOP $A; cerrar "Uno$x"; hasta "$n: pedido otra vez, avisa otra vez" avisos 1; sleep .8; foto "$n-otra"
  pulsa $FORZAR; hasta "$n: Forzar cierra ese y ningún otro" hay "Dos$x"; es "$n: el otro sigue" "$(vivo $B)" vivo
  kill $B; hasta "$n: limpio" hay ""
done
# Sin esperar el aviso, desde el panel de la ventana: antes en X11 solo se le pedía que se cierre.
terco Tres x11; A=$P; terco Cuatro x11; B=$P; kill -STOP $A
pulsa $(icono 1 1 2 0) 26 der; sleep .8; foto panel; pulsa 370 214; sleep 1.6; foto panel-sigue; pulsa 370 214
hasta "X11 desde el panel: forzado" hay "Cuatro"; es "X11 desde el panel: el otro sigue" "$(vivo $B)" vivo
kill $B; hasta "X11 desde el panel: limpio" hay ""
# Una que no acepta el pedido de cerrarse: se cierra igual, y como ya no está no hay que decir que no se pudo.
abre vieja Vieja; es "X11 vieja: abierta" "$(hay)" Vieja; python3 -c "import os,socket,sys
s=socket.socket(socket.AF_UNIX); s.connect(os.environ['XDG_RUNTIME_DIR']+'/horyzon-'+os.environ['WAYLAND_DISPLAY']+'.sock'); s.sendall(b'{\"hace\":\"forzar\",\"id\":%d}\n' % int(sys.argv[1]))" "$(id Vieja)"
hasta "X11 vieja: forzada" hay ""; reloj 1.5; foto vieja; es "X11 vieja: terminó y sin ningún aviso" "$(vivo $P) $(avisos)" "cerrado 0"
echo "fallas: $FALLAS"
