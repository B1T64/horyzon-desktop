# SPDX-License-Identifier: GPL-3.0-only
# El fondo propio: se elige en Ajustes, sigue al sol y no molesta al abrir.
. pruebas/comun.sh
sleep .5; foto 1-antes; horyzon mostrar ajustes; sleep 1.5; mover 960 224; for i in 1 2 3 4; do simulador rueda -10; done; sleep .6; foto 2-lista
clic 700 224; sleep 1.5; wtype -k Escape; sleep .4; foto 3-puesto
python3 - "$T" <<'P' || FALLAS=$((FALLAS+1))
import glob, json, os, sys
from PIL import Image
t = sys.argv[1]; f = json.load(open(t + '/config/horyzon/ajustes.json')).get('fondo')
ver = lambda n: Image.open(f'{t}/{n}.png').convert('RGB').crop((100, 100, 1000, 900)).resize((9, 8))
# El de la pantalla tiene que ser uno de los seis.
lejos = lambda a, b: sum(abs(x - y) for x, y in zip(a.tobytes(), b.tobytes())) / 216
d = {os.path.basename(x)[:-4]: lejos(ver('3-puesto'), Image.open(x).convert('RGB').resize((1920, 1080)).crop((100, 100, 1000, 900)).resize((9, 8))) for x in glob.glob('fondo/*.jpg')}
cual = min(d, key=d.get); bien = f == 'horizonte' and d[cual] < 4
print('bien ' if bien else 'MAL  ', 'fondo que sigue la hora:', f, cual, round(d[cual], 1)); sys.exit(not bien)
P
echo "fallas: $FALLAS"
