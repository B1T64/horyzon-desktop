. pruebas/encerrado.sh || exit 1
ventana brave-browser B; sleep 1; foto v0; mover 960 1079; sleep .7; mover 800 1072; sleep .15; mover 800 1040; sleep .7; foto v1
clic 700 1035 der; sleep .5; foto v2; clic 700 878; sleep .9; echo "ventanas de brave: $(niri msg windows | grep -c 'App ID.*brave')"
mover 960 500; sleep 1.2; foto v3
mover 960 1079; sleep .7; clic 700 1035 der; sleep .5; mover 900 500; sleep 1.3; foto v4
