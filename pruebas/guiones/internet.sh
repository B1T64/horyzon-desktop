# SPDX-License-Identifier: GPL-3.0-only
# antes: . pruebas/otras.sh; sin_encierro; python3 pruebas/web_piezas.py "$T/web"
# antes: python3 -m http.server 18767 --bind 127.0.0.1 -d "$T/web" > "$T/web.log" 2>&1 & export HORYZON_RED=http://127.0.0.1:18767
# antes: limpias; for p in feriado gratis bitcoin caidas temblores ofertas precio cohetes uv titulares plazofijo solar; do trae $p py; done
# antes: python3 -c "import json; f='$T/datos/horyzon/complementos/caidas/pieza.json'; j=json.load(open(f)); j['internet']=['https://prueba.invalid/Discord.json','https://prueba.invalid/GitHub.json']; json.dump(j,open(f,'w'))"
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['barra']={'borde':'arriba','lejos':8,'izquierda':[],'medio':['hora'],'derecha':[]}; json.dump(a,open(f,'w'))"
# Las piezas de ejemplo que bajan algo, con sitios de mentira: cada una sola, y después en la barra.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh; . pruebas/otras.sh
python3 pruebas/piezas_internet.py "$T/web" | sed 's/^/      /'; FALLAS=$((FALLAS+PIPESTATUS[0]))
pedidos() { grep -c "GET /$1" "$T/web.log"; }
for p in feriado gratis bitcoin caidas; do acepta $p; done
barra() { pide "{\"hace\":\"ajustar\",\"parche\":{\"barra\":{\"borde\":\"arriba\",\"lejos\":8,\"izquierda\":[$1],\"medio\":[\"hora\"],\"derecha\":[]}}}"; }
barra '"otro:feriado","otro:gratis","otro:bitcoin","otro:caidas"'
for p in feriado gratis bitcoin caidas; do hasta "corre $p" "corre $p" 1; done
hasta "bajó los feriados" "pedidos api/v3/NextPublicHolidays/AR" 1; hasta "los juegos" "pedidos 'api/filter?platform=epic-games-store.steam&type=game'" 1
hasta "el bitcoin" "pedidos api/v3/coins/bitcoin/market_chart" 1; hasta "y los dos estados" "pedidos '[DG].*json'" 2
mover 960 700; sleep 1.5; foto 1-barra; mover 60 27; sleep 1; foto 2-feriado; pulsa 60 27; sleep .6; foto 3-fecha
mover 960 700; sleep .5; barra '"otro:gratis"'; hasta "al sacarla se cierra" "corre feriado" 0; hasta "y la otra sigue" "corre gratis" 1
for p in temblores ofertas precio cohetes uv titulares plazofijo solar; do acepta $p; done
barra '"otro:temblores","otro:ofertas","otro:cohetes","otro:uv"'; for p in temblores ofertas cohetes uv; do hasta "corre $p" "corre $p" 1; done
mover 60 27; sleep 1.2; foto 4-segunda; mover 960 700
barra '"otro:titulares","otro:plazofijo","otro:solar","otro:precio"'; for p in titulares plazofijo solar precio; do hasta "corre $p" "corre $p" 1; done
mover 60 27; sleep 1.2; foto 5-tercera; mover 960 700
echo "fallas: $FALLAS"
