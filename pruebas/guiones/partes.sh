# antes: export HORYZON_INTERFAZ=$T/rota/interfaz; rm -rf "$T/rota"; mkdir -p "$T/rota"; cp -r interfaz "$T/rota/"; for d in fondo datos bin; do ln -sfn "$PWD/$d" "$T/rota/$d"; done; for f in paneles/Notas pantalla/Dock seguridad/Bloqueo piezas/barra/BarraHora; do sed -i '0,/^import QtQuick/s//import QtQuick\nimport NoExiste/' "$T/rota/interfaz/$f.qml"; done
# SPDX-License-Identifier: GPL-3.0-only
# Un panel, el dock, el bloqueo y una pieza de la barra que no abren: el resto tiene que andar igual.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
capas() { niri msg -j layers | python3 -c "import json,sys; print(' '.join(sorted({c['namespace'].removeprefix('horyzon-') for c in json.load(sys.stdin)})))"; }
ve() { local d; for i in $(seq 40); do d=$(capas); [[ $d == $2 ]] && break; sleep .1; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
ve "sin dock ni notas" "*barra*fondo*"; sleep .5; foto avisos
horyzon mostrar control; ve "los otros paneles abren" "*control*"; horyzon mostrar control
horyzon mostrar bloqueo; sleep 1; [ -e "$R/horyzon-bloqueado-$N" ] && { echo "MAL   dice que bloqueó y no hay bloqueo"; FALLAS=$((FALLAS+1)); } || echo "bien  sin pantalla de bloqueo, no finge que bloqueó"; foto bloqueo
echo "fallas: $FALLAS"
