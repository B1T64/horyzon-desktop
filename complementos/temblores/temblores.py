#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Los temblores del último día en Argentina y Chile, del más nuevo al más viejo. Para otro lugar: cambiá el recuadro.
import json
import re
from datetime import datetime, timedelta, timezone

from complemento import muestra, recorrer

ICONO = "mark-location-symbolic"
HORA = timezone(timedelta(hours=-3))  # encerrada no ve la zona horaria de la PC
OESTE, ESTE, SUR, NORTE = -76, -53, -56, -17
FUERTE = 6
RUMBOS = {"N": "norte", "S": "sur", "E": "este", "W": "oeste", "NE": "noreste", "NW": "noroeste", "SE": "sudeste", "SW": "sudoeste"}


def leer(_, texto):
    todos = json.loads(texto)["features"]
    cerca = [t["properties"] for t in todos if OESTE <= t["geometry"]["coordinates"][0] <= ESTE and SUR <= t["geometry"]["coordinates"][1] <= NORTE]
    return sorted((t for t in cerca if t["mag"] is not None), key=lambda t: -t["time"])


def lugar(t):  # "9 km NNW of Coihueco, Chile" -> "a 9 km al noroeste de Coihueco, Chile"
    m = re.match(r"(\d+) km ([NSEW]+) of (.+)", t)
    if not m:
        return t
    return f"a {m[1]} km al {RUMBOS[m[2][-2:]]} de {m[3]}"  # de NNW alcanza con NW


def ver(t):
    cuando = datetime.fromtimestamp(t["time"] / 1000, HORA)
    fuerza = f"{t['mag']:.1f}".replace(".", ",")
    return muestra(ICONO, fuerza, "alerta" if t["mag"] >= FUERTE else "texto", f"{fuerza} {lugar(t['place'])}, el {cuando.day}/{cuando.month} a las {cuando:%H:%M}. Según USGS")


recorrer(leer, ver, muestra(ICONO, "", "tenue", "ninguno fuerte en el último día en Argentina y Chile. Según USGS"))
