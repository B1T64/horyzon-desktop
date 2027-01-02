# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# La vista de escritorios y las ventanas, con el mouse y el teclado, como se usan.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .6; ventana brave-browser A; sleep .4; ventana org.gnome.Nautilus B; sleep .4; espero "dos ventanas" "A:1 B:1\* | 1 | de 2, vista false"
super; espero "Súper abre la vista" "*vista true"; sleep .7; foto 0-vista
pulsa 700 540; espero "clic en una ventana" "A:1\* B:1 | 1 *false"
super; sleep .8; rueda -1; sleep .4; espero "rueda arriba en el primero: no hay nada raro arriba" "A:1 B:1 | 1 *true"
rueda 1; espero "rueda abajo" "*| 2 *true"; rueda -1; espero "rueda arriba" "*| 1 *true"; sleep .5
lleva 1200 540 960 950; espero "arrastrar una ventana al de abajo" "A:1 B:2 | 1 | de 3, vista true"; sleep .4; foto 1-llevada
pulsa 700 900; espero "clic en el de abajo" "A:1 B:2\* | 2 *false"
super; sleep .8; lleva 700 540 1100 130; espero "arrastrar al de arriba" "A:1 B:1 | * true"; sleep .4; wtype -k Escape; espero "Escape cierra" "*vista false"
super -k 2; espero "Súper+2" "*| 2 *"; super -k 1; espero "Súper+1" "*| 1 *"
super -M shift -k 2 -m shift; espero "Súper+Mayús+2 lleva la ventana" "*| 2 *"
pulsa 34 26; espero "el botón de la barra" "*vista true"; sleep .7; pulsa 34 26; espero "otra vez lo cierra" "*vista false"
pulsa 40 26; [ $(abierta) = true ] && { sleep .6; pulsa 40 26; }; echo "fallas: $FALLAS"
