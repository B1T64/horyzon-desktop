# SPDX-License-Identifier: GPL-3.0-only
# niri: pruebas/monitores/lanzar
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; export HORYZON_EXTENSION=3200x1080
# Dos monitores de mentira, de distinto tamaño y escala: cada uno con lo suyo, llevar ventanas de uno a otro, y desenchufar y volver a enchufar.
. pruebas/encerrado.sh || exit 1
. pruebas/monitores/comun.sh
hasta "barra en los dos" "capa horyzon-barra" "1 2"; si "dock en los dos" "$(capa horyzon-dock)" "1 2"; si "fondo en los dos" "$(capa horyzon-fondo)" "1 2"
niri msg action focus-monitor headless-1; for v in A B C D; do ventana p$v $v; sleep .25; done; hasta "cuatro ventanas en el primero, enteras y sin pisarse" reparto "1:ABCD 2:"
niri msg action focus-monitor headless-2; for v in E F G; do ventana p$v $v; sleep .25; done; hasta "tres en el segundo, igual" reparto "1:ABCD 2:EFG"; sleep .4; foto 1-cuadros
sosten 2200; lleva 1400 800 2200 400; hasta "llevar una al segundo con el mouse" reparto "1:ABC 2:DEFG"; wait $!; sleep .4; foto 2-llevada
sosten 2200; lleva 2200 200 500 800; hasta "llevar una al primero" reparto "1:???? 2:???"; wait $!; sleep .4; foto 3-traida; antes=$(reparto)
orden sacar 2; hasta "al desenchufar el segundo, la barra queda en uno" "capa horyzon-barra" 1; si "no se cerró ninguna ventana" "$(niri msg -j windows | grep -o '"title"' | wc -l)" 7; hasta "las del primero siguen como estaban" reparto "${antes% *}"; foto 4-sacado
orden poner 2 1920x1280; hasta "al enchufarlo, vuelve la barra" "capa horyzon-barra" "1 2"; hasta "el dock" "capa horyzon-dock" "1 2"; hasta "y las ventanas a su monitor" reparto "$antes"; sleep .6; foto 5-vuelto
echo "fallas: $FALLAS"
