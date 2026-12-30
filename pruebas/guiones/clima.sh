tero mostrar ajustes; sleep 1; clic 1180 836; sleep .3; wtype "Londres"; wtype -k Return; sleep 3; foto 1-ciudades; clic 760 880; sleep 3; foto 2-elegida; wtype -k Escape; sleep .3
clic 960 26; sleep .8; foto 3-clima; clic 1330 345; sleep .3; echo "clima: $(grep -c lat $T/config/tero/ajustes.json)"
