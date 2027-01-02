# antes: export HORYZON_PACIENCIA=$((3 * ${HORYZON_LENTO:-1}))
# SPDX-License-Identifier: GPL-3.0-only
# Que se deje afuera solo lo que falla, y que alguien note si se congela todo junto.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/volver.sh
ventana a A; espero "una ventana" "A:1\* | 1 *"
anotado() { cat "$R/horyzon-panel-$N" 2>/dev/null; }
for v in 1 2; do
  horyzon mostrar notas; hasta "abre notas" 40 capas "*notas*"; hasta "quedó anotado cuál es" 5 anotado notas
  Q=$(interfaz); kill -SEGV "$Q"; hasta "se cae con notas abierta, vez $v" 60 nueva volvió; hasta "y vuelve entera" 50 capas "*suelta*"; sleep 1
done
horyzon mostrar notas; sleep 1.2; foto cerrado; [[ $(capas) == *notas* ]] && { echo "MAL   notas abrió igual"; FALLAS=$((FALLAS+1)); } || echo "bien  notas queda cerrada"
horyzon mostrar control; hasta "los demás paneles abren" 30 capas "*control*"; horyzon mostrar nada
Q=$(interfaz); kill -STOP "$(mot)" "$Q"; hasta "se congelan los dos a la vez" 160 nueva volvió; hasta "y vuelve todo" 50 capas "barra *dock*fondo*suelta*"
horyzon mostrar control; hasta "con los paneles andando" 40 capas "*control*"; horyzon mostrar nada
espero "la ventana ni se enteró" "A:1\* | 1 *"
echo "fallas: $FALLAS"
