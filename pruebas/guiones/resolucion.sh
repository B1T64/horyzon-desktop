# SPDX-License-Identifier: GPL-3.0-only
# Al cambiar la resolución (o enchufar otro monitor) el dock y el reloj del escritorio quedan como si se hubiera prendido así.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/volver.sh
# Lo que ocupan los íconos del dock y el reloj: se comparan dos fotos con unos píxeles de margen.
igual() { python3 -c "
from PIL import Image
def cajas(n):
    a=Image.open('$T/'+n+'.png').convert('L'); w,h=a.size
    return [a.crop(c).point(lambda v: 255*(v>t)).getbbox() for c,t in (((0,h-66,w,h-16),130),((w*58//100,h*62//100,w,h-90),225))]
a,b=cajas('$1'),cajas('$2'); print('si' if all(x and y and max(abs(i-j) for i,j in zip(x,y))<14 for x,y in zip(a,b)) else f'{a} y debería {b}')"; }
for m in 800x600 2560x1440; do # con una tercera caída seguida entra en modo básico
  swaymsg output HEADLESS-1 resolution $m > /dev/null; sleep 2; foto $m; Q=$(interfaz); kill -9 "$Q"; hasta "$m: la interfaz de nuevo" 60 nueva volvió; sleep 3; foto $m-nueva
  d=$(igual $m $m-nueva); if [ "$d" = si ]; then echo "bien  $m: dock y reloj en su lugar"; else echo "MAL   $m: $d"; FALLAS=$((FALLAS+1)); fi
done
echo "fallas: $FALLAS"
