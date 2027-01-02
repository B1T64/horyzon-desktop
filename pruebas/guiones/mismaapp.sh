# SPDX-License-Identifier: GPL-3.0-only
# Alt y la tecla de arriba de Tab, en los tres teclados: pasa entre las ventanas del mismo programa y saltea las demás.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .5; ventana una A; sleep .4; ventana otra X; sleep .4; ventana una B; espero "tres ventanas" "*B:1\** | 1 *"
for k in grave bar masculine; do
  wtype -s 80 -M alt -P Alt_L -s 120 -k $k -s 250 -m alt -p Alt_L -s 80; sleep .3; espero "$k: a la otra del mismo programa" "A:1\* *"
  wtype -s 80 -M alt -P Alt_L -s 120 -M shift -k $k -m shift -s 250 -m alt -p Alt_L -s 80; sleep .3; espero "$k con Mayús: vuelve" "*B:1\** | 1 *"
done
echo "fallas: $FALLAS"
