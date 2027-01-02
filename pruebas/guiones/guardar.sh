# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Guardar y traer: el escritorio oculto solo existe mientras hay algo guardado, y nunca queda en el medio.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .6; ventana brave-browser A; sleep .4; ventana org.gnome.Nautilus B; sleep .5; espero "empieza sin escritorio oculto" "A:1 B:1\* | 1 | de 2, vista false"
super -k g; espero "Súper+G guarda" "A:1\* B:g | 1 | de 3, vista false"; sleep .3; foto 0-guardada
super -k g; espero "Súper+G la trae acomodada" "A:1 B:1\* | 1 | de 2, vista false"
horyzon minimizar; espero "minimizar" "A:1\* B:g | 1 | de 3, vista false"; mover 960 1079; sleep .8; foto 1-dock
super -k 2; espero "Súper+2 se saltea el oculto" "A:1 B:g | 3 | de 3*"
ventana code C; sleep .8; espero "una nueva queda antes del oculto" "A:1 B:g C:2\* | 2 | de 4*"
rueda_fuera() { sosten 700; mover 960 540; simulador rueda "$1"; sleep .8; }
rueda_fuera 1; espero "Súper+rueda abajo se lo saltea" "*C:2 | 4 *"; rueda_fuera -1; espero "y arriba también" "*C:2\* | 2 *"
super -M shift -k 3 -m shift; espero "llevar una ventana abajo no la esconde" "A:1 B:g C:2\* | 2 *"
super -k 1; espero "Súper+1" "A:1\* *| 1 *"; mover 960 1079; sleep .7; foto 1-dock
pulsa 728 1035; espero "clic en el dock la trae de vuelta" "A:1 B:1\* C:2 | 1 *"; horyzon minimizar; sleep .5; mover 960 500; sleep .5
horyzon minimizar; espero "guardar dos" "A:g B:g C:* | * false"; sleep .3; super; sleep .8; foto 2-vista
wtype -k Escape; sleep .6; niri msg action open-overview; sleep .7; niri msg action focus-workspace cajon; sleep .5; niri msg action close-overview
espero "elegirlo en la vista lo vuelve normal" "A:2* B:2* C:1 | 2 *"; echo "fallas: $FALLAS"
