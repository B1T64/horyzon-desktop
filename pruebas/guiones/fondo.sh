# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Clic derecho en el fondo y el reloj, también con la vista abierta.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
capas() { niri msg layers | grep -c "$1"; }
hay() { if [ $(capas "$2") = $3 ]; then echo "bien  $1"; else echo "MAL   $1: $(capas "$2")"; FALLAS=$((FALLAS+1)); fi; }
sleep 1; hay "reloj puesto" horyzon-suelta 1; foto 0; pulsa 700 400 der; sleep .4; hay "clic derecho abre el menú" horyzon-menu 1; foto 1-menu
wtype -k Escape; sleep .3; hay "Escape lo cierra" horyzon-menu 0
pulsa 1700 900 der; sleep .4; hay "también encima del reloj" horyzon-menu 1; pulsa 300 300; sleep .3; hay "clic afuera lo cierra" horyzon-menu 0
pulsa 700 400 der; sleep .4; pulsa 780 660; sleep .6; hay "Ajustes desde el menú" horyzon-ajustes 1; foto 2-ajustes; wtype -k Escape; sleep .3
super; sleep .8; foto 3-vista; super; sleep .4; pulsa 700 400 der; sleep .4; pulsa 780 524; sleep 2; foto 4-otro-fondo
python3 -c "import json,sys; f=json.load(open('$T/config/horyzon/ajustes.json')).get('fondo',''); print('bien ' if f and 'Big_Dipper' not in f else 'MAL  ','otro fondo:',f)"
echo "fallas: $FALLAS"
