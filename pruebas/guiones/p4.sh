. pruebas/encerrado.sh || exit 1
for v in 1 2 3; do for x in 690 750 810 870 930 990 1050 1110 1170 1220; do mover $x 1035; done; done
for x in 1508 1547 1585; do clic $x 26; sleep .25; clic $x 26; done; sleep .5
for v in 1 2 3 4; do clic 1842 26; sleep .2; clic 960 26; sleep .2; clic 34 26; sleep .3; clic 34 26; done; wtype -k Escape
for v in $(seq 8); do avisar X dialog-information "Aviso $v" "texto $v"; done; sleep .5; clic 1700 90; sleep .3; clic 700 1079 med; sleep 1
foto z-final; echo "ventanas: $(niri msg windows | grep -c Title)"
