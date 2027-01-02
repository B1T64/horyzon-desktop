# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Llevar ventanas de un grupo a otro arrastrando íconos en la barra, ordenar por tipo, deshacer, y volver a abrir lo cerrado.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .6; ventana brave-browser N; sleep .4; ventana steam J; sleep .4; ventana com.anthropic.Claude P; sleep .4; ventana org.gnome.Ptyxis T; sleep 1
lleva $(icono 1 2 4 0) 26 $(($(icono 1 4 4 0)+30)) 26; espero "arrastrar un ícono al vacío: grupo nuevo" "J:2 N:1 P:1 T:1\* | 1 *"; sleep .5; foto 1-dos
lleva $(icono 1 1 3 1 0) 26 $(icono 2 1 3 1 0) 26; espero "y a otro grupo" "J:2 N:2 P:1 T:1\* | 1 *"
sleep .4; pulsa $(icono 2 1 2 2 0) 26; espero "clic en un ícono de otro grupo" "*| 2 *"
mover $(icono 2 1 2 2 0) 26; simulador rueda -1; espero "rueda sobre los grupos" "*| 1 *"
super -M shift -k o -m shift; espero "ordenar por tipo" "J:3 N:2 P:1 T:1* | 1 *"; sleep .5; foto 2-ordenado
pulsa 1610 134; espero "dejar como estaba" "J:2 N:2 P:1 T:1* | 1 *"; sleep .4; foto 3-deshecho
super -M shift -k o -m shift; espero "ordenar otra vez" "J:3 N:2 P:1 T:1* | 1 *"
super -k 3; sleep .4; super -k q; espero "cerrar" "N:2 P:1 T:1 | *"
sleep .4; super -k 3; sleep .3; pulsa 960 500 der; sleep .4; foto 4-menu; pulsa 1040 521; for i in $(seq 12); do niri msg windows | grep -q '"steam"' && break; sleep .15; done; niri msg windows | grep -q '"steam"' && echo "bien  volver a abrir" || { echo "MAL   volver a abrir"; FALLAS=$((FALLAS+1)); }
sleep .5; foto 5-reabierta; echo "fallas: $FALLAS"
