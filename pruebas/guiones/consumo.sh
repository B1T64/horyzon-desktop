# SPDX-License-Identifier: GPL-3.0-only
# a mano: mide, no dice si está bien
# Milisegundos de procesador en 10 s quieto, con el panel abierto y con un juego a pantalla completa; y memoria propia (Pss).
. pruebas/encerrado.sh || exit 1
gasto() { M=$(pgrep -P $QS -x horyzon); for p in $M $QS $NI; do a=$(awk '{print $14+$15}' /proc/$p/stat); eval "a$p=$a"; done; sleep 10
  echo "$1: $(for p in $M $QS $NI; do eval "a=\$a$p"; echo -n "$(cat /proc/$p/comm) $(( ($(awk '{print $14+$15}' /proc/$p/stat) - a) * 10 )) ms  "; done)"; }
sleep 6; gasto quieto
horyzon mostrar control; sleep 2; gasto "panel abierto"; wtype -k Escape
foot -F -a steam_app_1 -T Juego sleep 60 >/dev/null 2>&1 & sleep 3; gasto "con juego"
for p in $M $QS $NI; do echo "$(cat /proc/$p/comm): $(awk '/^Pss:/{print int($2/1024)}' /proc/$p/smaps_rollup) MB"; done
