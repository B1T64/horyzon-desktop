# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Alt+Tab se queda en este escritorio, y Windows+Tab va y vuelve.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
alttab() { wtype -s 80 -M alt -P Alt_L -s 80 $(for i in $(seq "$1"); do echo "-k Tab -s 250"; done) -m alt -p Alt_L -s 80; }
ventana a A; sleep .5; ventana b B; sleep .5; niri msg action focus-workspace 2; sleep .3; ventana c C; sleep .5; ventana d D; sleep 1
espero "dos en cada escritorio" "A:1 B:1 C:2 D:2\* | 2 *"
alttab 1; espero "Alt+Tab va a la otra de acá" "A:1 B:1 C:2\* D:2 | 2 *"; sleep .8
alttab 2; espero "dos veces: da la vuelta sin irse a otro escritorio" "A:1 B:1 C:2\* D:2 | 2 *"; sleep .8
wtype -s 80 -M alt -P Alt_L -s 80 -k Tab -s 400 -m alt -p Alt_L & sleep .45; foto 1-cambiador; wait $!; sleep .5
super -k Tab; espero "Súper+Tab vuelve al anterior" "* | 1 *"; sleep .3
super -k Tab; espero "y otra vez al de antes" "* | 2 *"
echo "fallas: $FALLAS"
