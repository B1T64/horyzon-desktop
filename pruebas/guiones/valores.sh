# SPDX-License-Identifier: GPL-3.0-only
# Ajustes escritos a mano con valores que no van: nada se queja, y la pieza del escritorio sigue entera y adentro de la pantalla.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/volver.sh
P=$XDG_CONFIG_HOME/horyzon/ajustes.json
es() { if [[ $2 == $3 ]]; then echo "bien  $1"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
quejas() { sed 's/\x1b\[[0-9;]*m//g' "$T/interfaz.log" | tail -n +$((L+1)) | grep -E 'TypeError|ReferenceError|RangeError|Cannot assign|Unable to assign|Binding loop|cerró' | cut -c1-160 | sort -u | head -3 | tr '\n' '~'; }
# El reloj grande, en píxeles: se mira en la foto, contra otra sin piezas.
reloj() { python3 -c "
from PIL import Image, ImageChops
a,b=(Image.open('$T/'+n+'.png').convert('L') for n in ('sin','con')); d=ImageChops.difference(a,b).point(lambda v: 255*(v>90)).crop((0,60,a.width,a.height)).getbbox(); print('entero' if d and 150<d[2]-d[0]<900 and d[0]>2 and d[2]<a.width-2 and d[3]<a.height-60 else d)"; }
# Con los ajustes $2 desde que arranca el motor.
al() { L=$(wc -l < "$T/interfaz.log"); python3 -c "
import json,sys; a=json.load(open('$T/ajustes.json')); a.update(json.loads(sys.argv[1])); json.dump(a,open('$P','w'))" "$2"; M=$(mot); kill -9 "$M"; hasta "$1: arranca" 60 nuevo volvió; sleep 1.2; L=$((L+1)); es "$1: sin quejas" "$(quejas | sed 's/[^~]*el motor se cerró[^~]*~//')" ""; }
al "sin piezas" '{"sueltas":[]}'; foto sin
for s in '{"id":"relojgrande"}' '{"id":"relojgrande","x":"a","y":null,"escala":"b"}' '{"id":"relojgrande","x":50,"y":-50,"escala":1000}'; do
  al "$s" "{\"sueltas\":[$s]}"; for i in $(seq 12); do foto con; [ "$(reloj)" = entero ] && break; sleep .5; done; es "$s: se ve entero" "$(reloj)" entero; done
for v in '"texto"' '[7]' '{"a":1}'; do al "todo en $v" "$(python3 -c "
import json,sys; a=json.load(open('$T/ajustes.json')); print(json.dumps({k:json.loads(sys.argv[1]) for k in [*a,'fondoCada','sueltas','barra','fijadas','tema','noche','clima','cajon','juegos','dockIcono','bloquearMinutos']}))" "$v")"; done
echo "fallas: $FALLAS"
