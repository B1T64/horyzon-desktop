# SPDX-License-Identifier: GPL-3.0-only
# antes: printf '[Desktop Entry]\nType=Application\nName=Quetzal\nIcon=calculator\nExec=foot -a quetzal -T N sleep 90\n' > "$T/datos/applications/quetzal.desktop"
# Lo que se encuentra con el mouse sin saber un atajo: fijar un programa cerrado desde el buscador.
. pruebas/comun.sh
capa() { niri msg -j layers | grep -c "\"horyzon-$1\""; }
hasta() { local d; for i in $(seq 30); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
# El renglón número $3 (desde 0) de un menú abierto en $1,$2.
renglon() { pulsa $(($1+80)) $(($2+6+34*$3+17)); }
fijado() { python3 -c "import json; print('quetzal' in (json.load(open('$T/config/horyzon/ajustes.json')).get('fijadas') or []))" 2>/dev/null || echo False; }
buscado() { horyzon mostrar buscador quetzal; sleep .9; pulsa 800 315 der; sleep .6; }

buscado; foto 1-cerrado; hasta "clic derecho en un programa cerrado no lo abre" a_la_vista 0; hasta "sale el menú" "capa menu" 1
renglon 800 315 1; hasta "se fija en el dock" fijado True; sleep .5; foto 2-fijado
buscado; renglon 800 315 1; hasta "y se quita" fijado False
buscado; renglon 800 315 0; hasta "Abrir lo abre" a_la_vista 1
echo "fallas: $FALLAS"
