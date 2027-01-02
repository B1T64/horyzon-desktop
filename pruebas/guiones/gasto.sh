# SPDX-License-Identifier: GPL-3.0-only
# antes: rm -f "$T/barra"; d=$(date +%s%N); (for i in $(seq 400); do niri msg layers 2>/dev/null | grep -q '"horyzon-barra"' && { echo "$((($(date +%s%N) - d) / 1000000))" > "$T/barra"; break; }; command sleep .03; done) &
# Cuánto gasta el escritorio quieto, con un panel abierto, con el catálogo y con cada pieza puesta. Los topes están en pruebas/gasto.py.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep 6 # que termine lo que se hace una sola vez al entrar
python3 pruebas/gasto.py "$T" "$R/horyzon-$N.sock" "$QS" "$(motor)" "$NI" "WAYLAND_DISPLAY=$H .trabajo/obra/simulador mouse 391 291; WAYLAND_DISPLAY=$H .trabajo/obra/simulador mouse 400 300 der" "$(cat "$T/barra" 2>/dev/null)"
