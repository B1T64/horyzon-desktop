# SPDX-License-Identifier: GPL-3.0-only
# En una pantalla de 800 de ancho (o un televisor agrandado al doble) los paneles anchos y el cartel de la edición entran enteros.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { if [[ $2 == $3 ]]; then echo "bien  $1"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
# De qué a qué columna cambió la foto $2 contra la $1, entre las filas $3 y $4.
cambio() { python3 -c "
from PIL import Image, ImageChops
a,b=(Image.open('$T/'+n+'.png').convert('L') for n in ('$1','$2')); d=ImageChops.difference(a,b).point(lambda v: 255*(v>12)).crop((0,$3,a.width,$4)).getbbox() or (0,0,a.width,0); print('entra' if d[0]>2 and d[2]<a.width-2 else 'de %d a %d'%(d[0],d[2]))"; }
swaymsg output HEADLESS-1 resolution 800x600 > /dev/null; sleep 1.5; mover 5 1000; sleep .5; foto nada
for p in atajos ajustes avisos buscador; do horyzon mostrar $p; sleep 1.2; foto $p; horyzon mostrar nada; sleep .6; es "$p" "$(cambio nada $p 80 500)" entra; done
horyzon mostrar editar; sleep 1.5; foto editar; es "el cartel de editar" "$(cambio nada editar 496 520)" entra
echo "fallas: $FALLAS"
