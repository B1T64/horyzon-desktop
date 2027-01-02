# SPDX-License-Identifier: GPL-3.0-only
# Archivos con signos en el nombre, como los que se bajan de internet: el fondo, la foto del escritorio, el ícono de un aviso y la captura se ven igual.
# antes: RARO='cosas #1 (50%) ¿qué? & co'; mkdir -p "$T/$RARO"; export RARO HORYZON_IMAGENES="$T/$RARO"; rm -f "$T/$RARO"/*.png
# antes: python3 -c "
# antes: import json,sys; from PIL import Image; d='$T/$RARO/'; f='$T/ajustes.json'; a=json.load(open(f))
# antes: for n,c,m in (('rojo #2 100%.png',(200,30,40),(1920,1080)),('verde?.png',(30,180,60),(400,400)),('celeste #3.png',(20,160,230),(96,96))): Image.new('RGB',m,c).save(d+n)
# antes: a.update(fondo=d+'rojo #2 100%.png',sueltas=[{'id':'foto','x':.1,'y':.2,'ruta':d+'verde?.png'}]); json.dump(a,open(f,'w'))"
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
# Cuántos puntos de ese color hay en la foto, en miles.
miles() { python3 -c "
import sys; from PIL import Image
c=tuple(map(int,sys.argv[2].split(','))); print(sum(n for n,x in Image.open('$T/'+sys.argv[1]+'.png').convert('RGB').getcolors(1<<24) if all(abs(i-j)<6 for i,j in zip(x,c)))//1000)" "$1" "$2"; }
mas() { if [ "${2:-0}" -ge "$3" ]; then echo "bien  $1"; else echo "MAL   $1: $2 mil puntos (esperaba $3 o más)"; FALLAS=$((FALLAS+1)); fi; }
sleep 1.5; foto 1-escritorio; mas "el fondo" "$(miles 1-escritorio 200,30,40)" 1000; mas "la foto del escritorio" "$(miles 1-escritorio 30,180,60)" 30
avisar Prueba "$T/$RARO/celeste #3.png" "Un aviso" "con ícono propio"; sleep 1; foto 2-aviso; mas "el ícono del aviso" "$(miles 2-aviso 20,160,230)" 1; wtype -k Escape
horyzon captura; sleep 1; wtype -k Return; sleep 1.2; foto 3-capturada; pulsa 1700 90; sleep 1.2; foto 4-dibujar; mas "la captura, para dibujar encima" "$(miles 4-dibujar 200,30,40)" 400
rm -f "${T:?}/${RARO:?}"/*.png # GitHub no acepta guardar archivos con esos signos
echo "fallas: $FALLAS"
