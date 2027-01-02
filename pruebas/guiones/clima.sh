. pruebas/encerrado.sh || exit 1
horyzon mostrar ajustes; sleep 1; mover 900 700; simulador rueda 40; sleep .8; foto 0-abajo
clic 1180 940; sleep .3; wtype "Londres"; wtype -k Return; sleep 3; simulador rueda 40; sleep .5; foto 1-ciudades
# Sin internet no hay ciudades para elegir: se dice, y no cuenta como falla.
clic 720 806; sleep 1; if tr -d ' \n' < "$T/config/horyzon/ajustes.json" | grep -q '"clima":{[^}]*"nombre":"Londres"'; then echo "bien  la ciudad elegida queda guardada"; elif curl -sf -m 8 -o /dev/null "https://geocoding-api.open-meteo.com/v1/search?name=Londres"; then echo "MAL   la ciudad elegida no quedó guardada"; else echo "sin internet: la ciudad no se probó"; fi
wtype -k Escape; sleep .3; horyzon mostrar ajustes; sleep .5; wtype -k Escape
