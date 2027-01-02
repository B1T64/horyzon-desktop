# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Con un video o juego a pantalla completa: la vista, los clics y los atajos tienen que andar igual.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .6; ventana org.gnome.Nautilus A; sleep .5; niri msg action focus-workspace-down; sleep .3; foot -F -a brave-browser -T V sleep 90 >/dev/null 2>&1 & sleep 2; espero "a pantalla completa en el 2" "A:1 V:2\* | 2 *false"; foto 0
super; espero "Súper abre la vista" "*| 2 *true"; sleep .7; foto 1-vista
pulsa 960 540; espero "clic en el video lo vuelve a abrir" "*V:2\* | 2 *false"
super; sleep .8; pulsa 700 100; espero "clic en el de arriba" "A:1\* V:2 | 1 *false"
super -k 2; espero "Súper+2" "*| 2 *false"; super; sleep .8; rueda -1; espero "rueda arriba" "*| 1 *true"; wtype -k Escape; espero "Escape cierra" "*| 1 *false"
super -k 2; sleep .5; super; sleep .8; wtype -k Escape; espero "Escape vuelve al video" "*V:2\* | 2 *false"
super; sleep .8; super; espero "Súper otra vez cierra" "*V:2\* | 2 *false"
super; sleep .8; lleva 960 540 960 100; sleep .5; espero "llevar el video arriba" "A:1 V:1* true"; wtype -k Escape; echo "fallas: $FALLAS"
