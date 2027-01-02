#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto quema el sol a esta hora, en la escala de la Organización Mundial de la Salud. Para otra ciudad: la latitud y la
# longitud en pieza.json, y el nombre acá.
import json
from datetime import datetime, timedelta, timezone

from complemento import correr, muestra

LUGAR = "Buenos Aires"
ESCALA = ((11, "extremo", "alerta"), (8, "muy alto", "alerta"), (6, "alto", "acento"), (3, "moderado", "texto"), (0, "bajo", "tenue"))
DESDE = 3  # a partir de acá conviene cuidarse
horas = {}
zona = timezone.utc


def mostrar():
    ahora = datetime.now(zona)
    uv = horas.get(f"{ahora:%Y-%m-%dT%H:00}")
    if uv is None:
        return muestra("weather-clear-symbolic", "—", "tenue", "sin datos todavía")
    indice = round(uv)
    nivel, color = next((n, c) for desde, n, c in ESCALA if indice >= desde)
    cuidado = [int(h[11:13]) for h, v in horas.items() if h.startswith(f"{ahora:%Y-%m-%d}") and round(v) >= DESDE]
    consejo = f"Hoy conviene cuidarse de {cuidado[0]} a {cuidado[-1] + 1}" if cuidado else "Hoy no hace falta cuidarse"
    return muestra("weather-clear-symbolic", f"UV {indice}", color, f"{nivel}, en {LUGAR}. {consejo}. Según Open-Meteo")


def dato(_, texto):
    global zona, horas
    j = json.loads(texto)
    zona = timezone(timedelta(seconds=j["utc_offset_seconds"]))
    horas = {h: v for h, v in zip(j["hourly"]["time"], j["hourly"]["uv_index"]) if v is not None}
    return mostrar()


correr(dato, rato=mostrar)
