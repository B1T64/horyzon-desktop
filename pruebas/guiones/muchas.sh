# SPDX-License-Identifier: GPL-3.0-only
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['fijadas']=[]; json.dump(a,open(f,'w'))"
# Treinta ventanas del mismo programa, en pantalla grande y chica: el menú y las vistas del dock entran enteros y se pueden usar.
# Sin nada fijado, el dock tiene un solo ícono y está justo al medio.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
abiertas() { niri msg -j windows | grep -o '"app_id":"muchas"' | wc -l; }
# El mouse de las pruebas mide siempre en 1920x1080, sea como sea la pantalla.
pantalla() { ANCHO=$1 ALTO=$2; swaymsg output HEADLESS-1 resolution "$1x$2" > /dev/null; sleep 1.5; }
en() { echo $(($1*1920/ANCHO)) $(($2*1080/ALTO)); }
dock() { mover $(en $((ANCHO/2)) $((ALTO-1))); sleep .7; mover $(en $((ANCHO/2)) $((ALTO-36))); } # está escondido: lo llama el borde
# De qué a qué columna apareció algo, encima del dock y debajo de la barra: se comparan dos fotos.
tapo() { python3 -c "
from PIL import Image, ImageChops
a,b=(Image.open('$T/'+n+'.png').convert('RGB') for n in ('$1','$2')); d=ImageChops.difference(a,b).convert('L').point(lambda v: 255*(v>24)).crop((0,60,a.width,a.height-90)).getbbox() or (0,)*4; print(d[0],d[2],d[3]-d[1])"; }
ICONO=$(python3 -c "import json; print(json.load(open('$T/ajustes.json')).get('dockIcono',48))")
for i in $(seq 30); do ventana muchas "Ventana $i"; done; sleep 2; es "abrieron todas" "$(abiertas)" 30
for m in "1920 1080" "1024 600"; do
  pantalla $m; lejos="$(en 20 $((ALTO/2)))"; mover $lejos; sleep 1; foto $ANCHO-0
  dock; sleep 1.5; foto $ANCHO-vistas; read -r a c h <<< "$(tapo $ANCHO-0 $ANCHO-vistas)"; es "$ANCHO: las vistas entran a lo ancho" "$([ $a -ge 4 ] && [ $c -le $((ANCHO-4)) ] && [ $((c-a)) -gt 250 ] && echo si || echo "de $a a $c")" si
  pulsa $(en $((ANCHO/2)) $((ALTO-36))) der; sleep 1; foto $ANCHO-menu; read -r a c h <<< "$(tapo $ANCHO-0 $ANCHO-menu)"; es "$ANCHO: el menú usa el alto que hay" "$([ $h -gt $((ALTO*6/10)) ] && echo si || echo "$h de $ALTO")" si; mover $lejos; sleep 1.5
done
# El renglón de abajo es "Forzar cierre" y el de arriba de ese, "Cerrar todas": apoyados a la altura del dock.
dock; sleep .3; pulsa $(en $((ANCHO/2)) $((ALTO-36))) der; sleep .8; pulsa $(en $((ANCHO/2)) $((ALTO-ICONO-42-6-32-16))); sleep 3; foto cerradas; es "con la pantalla chica, Cerrar todas se puede tocar" "$(abiertas)" 0
# Ahora muchos programas distintos: el dock entero entra en la pantalla.
foto vacio; mover $(en 20 $((ALTO/2))); for i in $(seq 24); do ventana "programa$i" "Programa $i"; done; sleep 3; mover $(en 20 $((ALTO/2))); sleep 1; foto sindock; dock; sleep 1.5; foto programas
es "con 24 programas, el dock entra entero" "$(python3 -c "
from PIL import Image, ImageChops
a,b=(Image.open('$T/'+n+'.png').convert('L') for n in ('sindock','programas')); d=ImageChops.difference(a,b).point(lambda v: 255*(v>24)).crop((0,a.height-60,a.width,a.height-6)).getbbox() or (0,)*4; print('si' if d[0]>=4 and d[2]<=a.width-4 and d[2]-d[0]>600 else 'de %d a %d'%(d[0],d[2]))")" si
echo "fallas: $FALLAS"
