# SPDX-License-Identifier: GPL-3.0-only
# antes: export HORYZON_FONDO_CADA=7000
# El fondo propio: se elige en Ajustes, lo dibuja la placa, y si no hay queda la foto de esa hora. Tocarlo de nuevo da otro lugar.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
hechas() { ls "$XDG_RUNTIME_DIR/horyzon-fondo" 2>/dev/null | grep 'jpg$'; }
elegir() { horyzon mostrar ajustes; sleep 1.5; mover 960 224; for i in 1 2 3 4; do simulador rueda -10; done; sleep .6; foto $1; clic 700 224; }
# Con placa espera la imagen; sin placa, la interfaz sigue igual.
placa=no; HORYZON_DIBUJO=$PWD/fondo/dibujo .trabajo/obra/horyzon-fondo "$T/puesta.ppm" ancho=64 alto=36 muestras=1 >/dev/null 2>&1 && placa=si
esperar() { [ $placa = no ] && { sleep 2; return; }; for i in $(seq 60); do h=$(hechas); [ "$(echo "$h" | grep -c .)" = 1 ] && [ "$h" != "$1" ] && break; sleep .5; done; sleep 1.2; }
reserva=$XDG_CACHE_HOME/horyzon/fondos; rm -rf "$reserva"; sleep .5; foto 1-antes; elegir 2-lista; esperar; primera=$(hechas); wtype -k Escape; sleep .5; foto 3-puesto; cp "$XDG_RUNTIME_DIR/horyzon-fondo/$primera" "$T/puesta.jpg" 2>/dev/null
elegir 4-ajustes; esperar "$primera"; segunda=$(hechas); wtype -k Escape; sleep .5; foto 5-otro
# Reiniciar solo la barra no cambia el lugar.
kill $(interfaz); sleep 4; tercera=$(hechas); foto 6-reiniciada
if [ $placa = no ] || { [ -n "$primera" ] && [ "${primera%-*}" != "${segunda%-*}" ] && [ "$segunda" = "$tercera" ]; }; then echo "bien  placa: $placa; un lugar, otro al pedirlo, y el mismo al reiniciar la barra: $primera $segunda $tercera"
else echo "MAL   imágenes: $primera / $segunda / $tercera"; FALLAS=$((FALLAS+1)); fi
# Pasadas las tres horas, otro lugar.
if [ $placa = si ]; then
  kill $(interfaz); mv "$XDG_RUNTIME_DIR/horyzon-fondo/$tercera" "$XDG_RUNTIME_DIR/horyzon-fondo/${tercera%-*}-$(($(date +%s) - 10900)).jpg"; vieja=$(hechas); sleep 3; esperar "$vieja"; cuarta=$(hechas)
  if [ -n "$cuarta" ] && [ "${cuarta%-*}" != "${tercera%-*}" ]; then echo "bien  a las tres horas, otro lugar: $cuarta"; else echo "MAL   a las tres horas sigue $cuarta"; FALLAS=$((FALLAS+1)); fi
fi
# Al entrar no se dibuja nada: se pone el que ya estaba hecho para este momento del día, y después se repone.
if [ $placa = si ]; then
  kill $(interfaz); for i in $(seq 100); do pgrep -f -- "-fondo $reserva" >/dev/null || break; sleep .1; done # si quedó uno a medio dibujar, que termine: si no, aparece de más
  rm -rf "$XDG_RUNTIME_DIR/horyzon-fondo"; mkdir -p "$reserva"; find "$reserva" -type f -delete
  for m in dia tarde puesta arrebol crepusculo noche; do cp "$T/puesta.jpg" "$reserva/$m-7-1700000000.jpg"; done
  while [ -z "$(interfaz)" ]; do command sleep .02; done; t=$(date +%s%N)
  # Cuenta hasta que se ve en la pantalla, no hasta que está el archivo.
  rm -f "$T"/v*.ppm; for i in $(seq 40); do grim -s .1 -t ppm "$T/v$i.ppm"; echo "$i $((($(date +%s%N) - t) / 1000000))"; done > "$T/tiempos"; foto 7-al-entrar
  ms=$(python3 - "$T" <<'P'
import sys
from PIL import Image, ImageChops, ImageStat
t = sys.argv[1]; trozo = lambda i: i.convert('RGB').resize((192, 108)).crop((20, 20, 170, 90)); r = trozo(Image.open(t + '/puesta.jpg'))
print(next((ms for i, ms in map(str.split, open(t + '/tiempos')) if sum(ImageStat.Stat(ImageChops.difference(trozo(Image.open(f'{t}/v{i}.ppm')), r)).mean) / 3 < 5), 9999))
P
  ); quedan=$(ls "$reserva" | wc -l)
  if [ $ms -lt $((2000 * ${HORYZON_LENTO:-1})) ] && [ $quedan = 5 ]; then echo "bien  al entrar ya estaba hecho: se ve a los $ms ms"; else echo "MAL   al entrar tardó $ms ms y quedan $quedan"; FALLAS=$((FALLAS+1)); fi
  for i in $(seq 50); do [ "$(ls "$reserva" | grep -c 'jpg$')" = 6 ] && break; sleep 1; done
  if [ "$(ls "$reserva" | grep -vc -- '-7-1700000000')" = 1 ]; then echo "bien  y se repuso: $(ls "$reserva" | grep -v -- '-7-1700000000')"; else echo "MAL   no se repuso: $(ls "$reserva" | tr '\n' ' ')"; FALLAS=$((FALLAS+1)); fi
fi
python3 - "$T" $placa <<'P' || FALLAS=$((FALLAS+1))
import glob, json, os, sys
from PIL import Image
t, placa = sys.argv[1:]; f = json.load(open(t + '/config/horyzon/ajustes.json')).get('fondo')
trozo = lambda i: i.convert('RGB').resize((1920, 1080)).crop((100, 100, 1000, 900)).resize((9, 8))
lejos = lambda a, b: sum(abs(x - y) for x, y in zip(a.tobytes(), b.tobytes())) / 216
# Lo que se ve tiene que ser lo dibujado; sin placa, una de las seis fotos.
d = {os.path.basename(x): lejos(trozo(Image.open(t + '/3-puesto.png')), trozo(Image.open(x))) for x in ([t + '/puesta.jpg'] if placa == 'si' else glob.glob('fondo/*.jpg'))}
cual = min(d, key=d.get); bien = f == 'horizonte' and d[cual] < 4
print('bien ' if bien else 'MAL  ', 'el fondo en pantalla es', cual, round(d[cual], 1)); sys.exit(not bien)
P
echo "fallas: $FALLAS"
