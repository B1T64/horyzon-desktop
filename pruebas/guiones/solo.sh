# antes: export HORYZON_PACIENCIA=$((2 * ${HORYZON_LENTO:-1}))
# SPDX-License-Identifier: GPL-3.0-only
# Tres caídas seguidas dejan lo básico, y al rato vuelve todo sin que nadie toque nada.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/volver.sh
for v in 1 2 3; do Q=$(interfaz); kill -9 "$Q"; hasta "caída $v" 60 nueva volvió; done
hasta "lo básico" 50 capas "barra *dock*fondo"; Q=$(interfaz)
hasta "vuelve solo" 300 nueva volvió; hasta "con todo" 50 capas "*suelta*"
echo "fallas: $FALLAS"
