# SPDX-License-Identifier: GPL-3.0-only
# antes: . pruebas/sonido.sh
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
. pruebas/encerrado.sh || exit 1
tipo=wayland; . pruebas/congelar.sh
