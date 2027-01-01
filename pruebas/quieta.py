# SPDX-License-Identifier: GPL-3.0-only
# Mira que la ventana de Brave muestre su página quieta (toda de un color) y no haya quedado vacía o a medio dibujar.
import io, json, subprocess, sys, time
from PIL import Image
COLOR = (32, 192, 160)
def ventana():
    w = next(w for w in json.loads(subprocess.check_output(['niri', 'msg', '-j', 'windows'])) if 'rave' in w['app_id'])
    return w['layout']['tile_pos_in_workspace_view'], w['layout']['window_size']
t0 = time.time(); ok = None
while ok is None and time.time() - t0 < 3:
    im = Image.open(io.BytesIO(subprocess.run(['grim', '-t', 'ppm', '-'], capture_output=True).stdout)).convert('RGB'); p, (w, h) = ventana()
    if p is None: time.sleep(.05); continue
    # Hasta 60 puntos antes del borde: ahí está la barra lateral de Brave.
    puntos = [im.getpixel((min(1919, max(0, int(p[0] + 20 + (w - 90) * a / 8))), min(1079, int(p[1] + h * b)))) for a in range(9) for b in (.5, .7, .9)]
    if all(max(abs(c - d) for c, d in zip(q, COLOR)) < 12 for q in puntos): ok = time.time() - t0
mal = ok is None or ok > 1.5
if mal or len(sys.argv) > 3: im.save(sys.argv[1])
print(('MAL   ' if mal else 'bien  ') + sys.argv[2] + (f': {ok:.2f} s' if ok else ': quedó sin dibujar') + f'  ({w}x{h})')
sys.exit(mal)
