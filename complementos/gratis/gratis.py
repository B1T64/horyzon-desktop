#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Qué juegos de PC regalan hoy en Epic y Steam, del más caro al más barato.
import json
import re
from datetime import date

from complemento import corto, muestra, recorrer

ICONO = "applications-games-symbolic"


def precio(j):
    return float(re.sub(r"[^\d.]", "", j["worth"]) or 0)  # "N/A" es que no se sabe


def leer(_, texto):
    return sorted((j for j in json.loads(texto) if "PC" in j["platforms"].split(", ")), key=precio, reverse=True)


def ver(j):
    nombre = re.sub(r"(\s*\([^()]*\))?\s*Giveaway$", "", j["title"])
    donde = next((d for d in j["platforms"].split(", ") if d not in ("PC", "DRM-Free")), "PC")
    ayuda = f"{nombre}, en {donde}"
    if hasta := re.match(r"(\d+)-(\d+)-(\d+)", j["end_date"]):
        fin = date(*map(int, hasta.groups()))
        ayuda += f" hasta el {fin.day}/{fin.month}"
    if precio(j):
        ayuda += f". Sale {j['worth']}"
    return muestra(ICONO, corto(nombre), ayuda=f"{ayuda}. Según GamerPower")


recorrer(leer, ver, muestra(ICONO, "—", "tenue", "hoy no regalan ninguno"))
