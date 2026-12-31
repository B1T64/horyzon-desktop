# SPDX-License-Identifier: GPL-3.0-only
# Busca la ventana de Brave y espera a que su página (pruebas/cuadros.html) la llene y se mueva. Sale con error si tarda más de 1,5 s.
import io, json, subprocess, sys, time
from PIL import Image
def lugar():
    w = next(w for w in json.loads(subprocess.check_output(['niri', 'msg', '-j', 'windows'])) if 'rave' in w['app_id'])
    p, t = w['layout']['tile_pos_in_workspace_view'], w['layout']['window_size']
    return (p, t)
def foto(): return Image.open(io.BytesIO(subprocess.run(['grim', '-t', 'ppm', '-'], capture_output=True).stdout)).convert('RGB')
def numero(im, x, y, w):
    n = 0
    for b in range(16):
        c = im.getpixel((min(1919, int(x + (b + .5) * w / 16)), y))
        if not (min(c) > 235 or max(c) < 20): return None
        n |= (c[0] > 127) << b
    return n
def leer():
    im = foto(); p, t = lugar()
    if p is None: return im, None
    x, y = (max(0, p[0]), max(0, p[1])) if t[1] < 1080 else (0, 0)
    ys = [int(y + t[1] * f) for f in (.35, .65, .95)]
    # La barra lateral de Brave le saca unos píxeles a la página: se prueba con y sin ella.
    for menos in (0, 24, 30, 34, 36, 40, 44, 48):
        r = [numero(im, x, min(1079, q), t[0] - menos) for q in ys]
        if None not in r and len(set(r)) == 1: return im, r[0]
    return im, None
t0 = time.time(); a = None; ok = None
while time.time() - t0 < 4:
    im, n = leer()
    if n is not None and a is not None and n > a: ok = time.time() - t0; break
    if n is not None: a = n
alto = lugar()[1][1]
im.save(sys.argv[1]); mal = ok is None or ok > 1.5 or (len(sys.argv) > 3 and alto != int(sys.argv[3]))
print(('MAL   ' if mal else 'bien  ') + sys.argv[2] + (f': {ok:.2f} s' if ok else ': no volvió a moverse bien') + f'  (alto {alto})')
sys.exit(mal)
