# SPDX-License-Identifier: GPL-3.0-only
# El fondo propio: se elige en Ajustes, lo dibuja la placa, y si no hay queda la foto de esa hora. Tocarlo de nuevo da otro lugar.
. pruebas/comun.sh
hechas() { ls "$XDG_RUNTIME_DIR/horyzon-fondo" 2>/dev/null | grep 'ppm$'; }
elegir() { horyzon mostrar ajustes; sleep 1.5; mover 960 224; for i in 1 2 3 4; do simulador rueda -10; done; sleep .6; foto $1; clic 700 224; }
# Con placa espera la imagen; sin placa, la interfaz sigue igual.
placa=no; HORYZON_DIBUJO=$PWD/fondo/dibujo .trabajo/obra/horyzon-fondo "$T/puesta.ppm" ancho=64 alto=36 muestras=1 >/dev/null 2>&1 && placa=si
esperar() { [ $placa = no ] && { sleep 2; return; }; for i in $(seq 60); do h=$(hechas); [ "$(echo "$h" | grep -c .)" = 1 ] && [ "$h" != "$1" ] && break; sleep .5; done; sleep 1.2; }
sleep .5; foto 1-antes; elegir 2-lista; esperar; primera=$(hechas); wtype -k Escape; sleep .5; foto 3-puesto; cp "$XDG_RUNTIME_DIR/horyzon-fondo/$primera" "$T/puesta.ppm" 2>/dev/null
elegir 4-ajustes; esperar "$primera"; segunda=$(hechas); wtype -k Escape; sleep .5; foto 5-otro
# Reiniciar solo la barra no cambia el lugar.
kill $(interfaz); sleep 4; tercera=$(hechas); foto 6-reiniciada
if [ $placa = no ] || { [ -n "$primera" ] && [ "${primera%-*}" != "${segunda%-*}" ] && [ "$segunda" = "$tercera" ]; }; then echo "bien  placa: $placa; un lugar, otro al pedirlo, y el mismo al reiniciar la barra: $primera $segunda $tercera"
else echo "MAL   imágenes: $primera / $segunda / $tercera"; FALLAS=$((FALLAS+1)); fi
# Pasadas las tres horas, otro lugar.
if [ $placa = si ]; then
  kill $(interfaz); mv "$XDG_RUNTIME_DIR/horyzon-fondo/$tercera" "$XDG_RUNTIME_DIR/horyzon-fondo/${tercera%-*}-$(($(date +%s) - 10900)).ppm"; vieja=$(hechas); sleep 3; esperar "$vieja"; cuarta=$(hechas)
  if [ -n "$cuarta" ] && [ "${cuarta%-*}" != "${tercera%-*}" ]; then echo "bien  a las tres horas, otro lugar: $cuarta"; else echo "MAL   a las tres horas sigue $cuarta"; FALLAS=$((FALLAS+1)); fi
fi
python3 - "$T" $placa <<'P' || FALLAS=$((FALLAS+1))
import glob, json, os, sys
from PIL import Image
t, placa = sys.argv[1:]; f = json.load(open(t + '/config/horyzon/ajustes.json')).get('fondo')
trozo = lambda i: i.convert('RGB').resize((1920, 1080)).crop((100, 100, 1000, 900)).resize((9, 8))
lejos = lambda a, b: sum(abs(x - y) for x, y in zip(a.tobytes(), b.tobytes())) / 216
# Lo que se ve tiene que ser lo dibujado; sin placa, una de las seis fotos.
d = {os.path.basename(x): lejos(trozo(Image.open(t + '/3-puesto.png')), trozo(Image.open(x))) for x in ([t + '/puesta.ppm'] if placa == 'si' else glob.glob('fondo/*.jpg'))}
cual = min(d, key=d.get); bien = f == 'horizonte' and d[cual] < 4
print('bien ' if bien else 'MAL  ', 'el fondo en pantalla es', cual, round(d[cual], 1)); sys.exit(not bien)
P
echo "fallas: $FALLAS"
