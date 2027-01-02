# antes: export HORYZON_PACIENCIA=$((3 * ${HORYZON_LENTO:-1}))
# SPDX-License-Identifier: GPL-3.0-only
# Rompe cada parte a propósito: lo demás tiene que seguir, y la rota tiene que volver sola.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/volver.sh
ventana a A; espero "la primera" "A:1\* | 1 *"; ventana b B; espero "dos ventanas" "A:1 B:1\* | 1 | de 2, vista false"
M=$(mot); kill -SEGV "$M"; hasta "el motor se cae" 50 nuevo volvió
sleep 1; M=$(mot); kill -STOP "$M"; hasta "el motor se congela" 120 nuevo volvió
Q=$(interfaz); kill -9 "$Q"; hasta "la interfaz se cae" 40 nueva volvió
sleep 2; horyzon mostrar control; hasta "un panel abierto" 30 capas "*control*"
sleep 1; Q=$(interfaz); kill -STOP "$Q"; hasta "la interfaz se congela con un panel encima" 120 nueva volvió
hasta "vuelve sin el panel" 40 capas "barra borde dock fondo suelta"
for v in 1 2 3; do Q=$(interfaz); kill -9 "$Q"; hasta "caída seguida $v" 60 nueva volvió; done
hasta "a la tercera, lo básico" 50 capas "barra *dock*fondo*"; [[ $(capas) == *suelta* ]] && { echo "MAL   lo básico trajo las piezas sueltas"; FALLAS=$((FALLAS+1)); }
sleep 1; foto basico
avisos() { python3 -c "import json; print(sum('se cayó varias veces' in a['summary'] for a in json.load(open('$R/horyzon-avisos-$N'))))"; }
A=$(avisos); M=$(mot); kill -9 "$M"; hasta "el motor se cae en lo básico" 50 nuevo volvió; sleep 1; hasta "y no se avisa de nuevo lo de la barra" 10 avisos "$A"
for v in 4 5 6; do Q=$(interfaz); kill -9 "$Q"; hasta "caída seguida $v" 90 nueva volvió; done # antes, a la sexta se rendía
sleep 1; Q=$(interfaz); pulsa 1652 138; hasta "volver a la normal" 60 nueva volvió; hasta "con todo otra vez" 50 capas "*suelta*"
espero "las ventanas ni se enteraron" "A:1 B:1\* | 1 | de 2, vista false"
echo "fallas: $FALLAS"
