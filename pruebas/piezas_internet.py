# SPDX-License-Identifier: GPL-3.0-only
"""Cada pieza que baja algo, sola: entiende lo que le mandan, y con cualquier otra cosa sigue viva. piezas_internet.py <carpeta de web_piezas.py>"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlsplit

web = Path(sys.argv[1])
aca = Path(__file__).resolve().parent.parent / "complementos"
fallas = 0
# Lo que tiene que decir la barra, y después de la rueda.
ESPERA = {
    "feriado": ("5 días", "Carnaval", None),
    "gratis": ("Un juego con un nombre…", "en Steam hasta el 7/1", "Barato"),
    "bitcoin": (r"BTC 48\.282", "CoinGecko", None),
    "temblores": ("6,2", "a 31 km al sudeste de San Juan", "4,5"),
    "ofertas": (r"Mucha rebaja US\$1,99", "80% menos", r"Poca rebaja US\$8,99"),
    "precio": (r"Poca rebaja US\$8,99", r"antes US\$9,99", None),
    "cohetes": ("cohete en 5 h", "Falcon 9, Satélites.*sin confirmar", None),
    "uv": ("UV 9", "muy alto.*cuidarse de 0 a 24", None),
    "titulares": ("Un titular “largo” con letras incli…", "y mucho más. Global Voices", "Otro"),
    "plazofijo": ("24,25%", "Banco de Comercio,", "21%"),
    "solar": ("Kp 2", "se viene una tormenta. Ahora 2, y hasta 6", None),
}
ROTO = ("", "<html>", "null", "[]", "{}", "[{}]", "7", '"x"', '{"results":[{}]}', '{"features":[{}]}')


def ver(que, anda, dijo):
    global fallas
    fallas += not anda
    print("bien " if anda else "MAL  ", que, "" if anda else dijo)


for pieza, (texto, ayuda, otra) in ESPERA.items():
    carpeta = web.parent / "sueltas" / pieza
    shutil.copytree(aca / pieza, carpeta, dirs_exist_ok=True)
    shutil.copy(aca / "complemento.py", carpeta)
    lugar = web / urlsplit(json.loads((carpeta / "pieza.json").read_text())["internet"][0]).path[1:]
    datos = (lugar / "index.html" if lugar.is_dir() else lugar).read_text()
    pedidos = [{"hola": 1}, {"dato": "internet", "direccion": 0, "texto": datos}, {"clic": "abajo"}]
    pedidos += [{"dato": "internet", "direccion": 0, "texto": t} for t in ROTO] + [{"clic": "izquierdo"}, {"dato": "rato"}]
    r = subprocess.run([carpeta / f"{pieza}.py"], input="".join(json.dumps(p) + "\n" for p in pedidos), capture_output=True, text=True, timeout=20, check=False)
    dijo = [json.loads(x) for x in r.stdout.splitlines()]
    m = dijo[1].get("mostrar", {}) if len(dijo) > 1 else {}
    ver(f"{pieza} entiende", re.fullmatch(texto, m.get("texto", "")) and re.search(ayuda, m.get("ayuda", "")), [m, r.stderr[-300:]])
    if otra:
        ver(f"{pieza} pasa a lo que sigue", re.fullmatch(otra, dijo[2].get("mostrar", {}).get("texto", "")), dijo[2])
    ver(f"{pieza} sigue viva con cualquier cosa", len(dijo) == len(pedidos) and all("mostrar" in d or "listo" in d for d in dijo[1:]), [len(dijo), len(pedidos), r.stderr[-300:]])
sys.exit(fallas > 0)
