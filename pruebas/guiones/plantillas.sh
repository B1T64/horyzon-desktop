# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# El panel de acomodar: anchos, plantillas para todo el grupo y pestañas, con clics.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
sleep .6; ventana org.gnome.Nautilus A; sleep .4; ventana code B; sleep .4; ventana brave-browser C; sleep .4; ventana steam D; sleep 1
abrir() { pulsa $(($(boton 3 4 0)+40)) 26; sleep .45; }
abrir; pulsa 77 147; quedo "un tercio" "*D:2.2/6[24]? "
abrir; pulsa 271 147; quedo "dos tercios" "*D:2.2/126? "
abrir; pulsa 368 147; quedo "entera" "*D:*/19?? "
abrir; pulsa 145 448; quedo "cuadros" "A:1.1/942 B:1.2/942 C:2.1/942 D:2.2/942 "; sleep .5; foto 1-cuadros; espero "sigue en la misma" "*D:1\* *"
abrir; pulsa 223 448; quedo "una grande: la que estabas usando" "A:2.1/75* B:2.2/75* C:2.3/75* D:1.1/11* "; sleep .5; foto 2-grande
abrir; pulsa 67 448; quedo "al lado" "A:2.1/465 B:3.1/465 C:4.1/465 D:1.1/465 "; sleep .5; foto 3-lado
abrir; pulsa 300 448; quedo "pestañas" "A:1.2/189* B:1.3/189* C:1.4/189* D:1.1/189* "; sleep .5; foto 4-pestanas
abrir; pulsa 145 448; quedo "de pestañas a cuadros" "A:1.2/942 B:2.1/942 C:2.2/942 D:1.1/942 "; sleep .5; foto 5-cuadros
super o; quedo "Súper+O" "A:1.2/942 B:2.1/942 C:2.2/942 D:1.1/942 "
abrir; pulsa 63 214; quedo "que flote" "*D:f/*"; sleep .3; abrir; pulsa 63 214; quedo "que no flote" "*D:?.?/*"
abrir; pulsa 257 214; quedo "pantalla completa" "*D:*/1920 "; super -M shift -k f -m shift; sleep .5
abrir; pulsa 107 289; espero "a un grupo nuevo" "A:1* B:1* C:1* D:2 | 1 *"
echo "fallas: $FALLAS"
