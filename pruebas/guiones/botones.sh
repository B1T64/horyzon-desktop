# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Botones de la ventana en la barra, y el panel de acomodar.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .6; ventana org.gnome.Nautilus A; sleep .5; ventana code B; sleep .5; ventana brave-browser C; sleep .5; ventana steam D; sleep 1
B1="$(boton 1 4 0) 26" B2="$(boton 2 4 0) 26" B3="$(boton 3 4 0) 26"
espero "cuatro ventanas" "A:1 B:1 C:1 D:1\* | 1 *"
pulsa $(icono 1 2 4 0) 26; espero "clic en el ícono de B" "A:1 B:1\* C:1 D:1 | 1 *"
pulsa $B2; quedo "agrandar" "*B:2.1/19*"; sleep .5; pulsa $B2; quedo "achicar" "*B:1.2/942*"
pulsa $B1; espero "minimizar" "A:1\* B:g C:1 *"; sleep .5; foto 1-minimizada
abrir() { pulsa $(($(boton 3 "$@")+40)) 26; sleep .5; }
abrir 3 0; foto 3-panel; wtype -k Escape; sleep .3; espero "Escape cierra el panel" "A:1\* *"
echo "fallas: $FALLAS"
