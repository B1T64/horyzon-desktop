# SPDX-License-Identifier: GPL-3.0-only
# Cuánto tarda en verse entera la página quieta de Brave después de cerrar el juego, y quién esperó al disco mientras tanto.
#   juegomemoria.py <grupo> <nombre> <foto.png> <orden que cierra el juego...>
import io, json, subprocess, sys, time
from PIL import Image
COLOR = (32, 192, 160)
grupo, nombre, foto = sys.argv[1:4]
def espera(g):  # milésimas que algo del grupo estuvo parado por la memoria o el disco, y páginas que hubo que traer
    ms = []
    for que in ('memory', 'io'):
        with open(f'{grupo}/{g}/{que}.pressure') as a: ms.append(int(a.readline().split('total=')[1]) // 1000)
    with open(f'{grupo}/{g}/memory.stat') as a: return max(ms), next(int(l.split()[1]) for l in a if l.startswith('pgmajfault '))
def megas(g, que):
    with open(f'{grupo}/{g}/memory.{que}') as a: return int(a.read()) >> 20
def entera():
    global im
    im = Image.open(io.BytesIO(subprocess.run(['grim', '-t', 'ppm', '-'], capture_output=True).stdout)).convert('RGB')
    w = next(w for w in json.loads(subprocess.check_output(['niri', 'msg', '-j', 'windows'])) if 'rave' in w['app_id'])['layout']
    p, (a, h) = w['tile_pos_in_workspace_view'], w['window_size']
    return p and a < 1900 and all(max(abs(c - d) for c, d in zip(im.getpixel((min(1919, max(0, int(p[0] + 20 + (a - 90) * i / 8))), min(1079, int(p[1] + h * j)))), COLOR)) < 12 for i in range(9) for j in (.5, .7, .9))
grupos = ('brave', 'x11', 'resto'); afuera = 'en el disco y en memoria (MB): ' + ', '.join(f"{g} {megas(g, 'swap.current')}/{megas(g, 'current')}" for g in grupos)
antes = {g: espera(g) for g in grupos}; t0 = time.time(); subprocess.Popen(sys.argv[4:]); ok = None
while ok is None and time.time() - t0 < 10:
    if entera(): ok = time.time() - t0
quien = ', '.join(f'{g} {b[0] - a[0]} ms y {b[1] - a[1]} páginas' for g in grupos for a, b in [(antes[g], espera(g))])
if ok is None or ok > 1.5: im.save(foto)
print(('MAL   ' if ok is None else 'lento ' if ok > 1.5 else 'bien  ') + nombre + (f': {ok:.2f} s' if ok else ': no se dibujó en 10 s') + f' | {afuera} | esperaron: {quien}', flush=True)
sys.exit(ok is None)
