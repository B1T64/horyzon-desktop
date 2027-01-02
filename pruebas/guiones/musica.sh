# antes: PUERTO=$((18000+$$%2000)); export HORYZON_RED=http://127.0.0.1:$PUERTO; python3 pruebas/musica_falsa.py $PUERTO > "$T/musica.log" 2>&1 &
. pruebas/encerrado.sh || exit 1
sleep 1; clic 1370 26; sleep .8; foto 0-panel; echo "abrió con un clic: $(grep -c . "$T/musica.log")"
clic 1531 325; sleep 2.2; foto 1-letra
wtype -k Escape; horyzon mostrar buscador "100 usd a pesos"; sleep 1.2; foto 2-moneda; wtype -k Escape
horyzon mostrar buscador "30.000 pesos"; sleep .8; foto 3-pesos; wtype -k Escape
horyzon mostrar musica siguiente; horyzon mostrar musica pausa; sleep .4; cat "$T/musica.log"
