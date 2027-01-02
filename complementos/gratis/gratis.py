#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Qué juegos de PC regalan hoy en Epic y Steam, del más caro al más barato. Con un clic o la rueda pasa al que sigue.
import json
import re
from datetime import date

from complemento import correr, muestra

ICONO = "applications-games-symbolic"
LARGO = 24  # letras que entran en la barra sin molestar
juegos = []
cual = 0


def precio(j):
    return float(re.sub(r"[^\d.]", "", j["worth"]) or 0)  # "N/A" es que no se sabe


def nombre(j):
    return re.sub(r"(\s*\([^()]*\))?\s*Giveaway$", "", j["title"])


def mostrar():
    if not juegos:
        return muestra(ICONO, "—", "tenue", "hoy no regalan ninguno")
    j = juegos[cual]
    n = nombre(j)
    donde = next((d for d in j["platforms"].split(", ") if d not in ("PC", "DRM-Free")), "PC")
    hasta = re.match(r"(\d+)-(\d+)-(\d+)", j["end_date"])
    ayuda = f"{n}, en {donde}"
    if hasta:
        fin = date(*map(int, hasta.groups()))
        ayuda += f" hasta el {fin.day}/{fin.month}"
    if precio(j):
        ayuda += f". Sale {j['worth']}"
    return muestra(ICONO, n if len(n) <= LARGO else n[: LARGO - 1].rstrip() + "…", ayuda=f"{ayuda}. Es el {cual + 1} de {len(juegos)}, según GamerPower")


def dato(_, texto):
    global cual
    juegos[:] = sorted((j for j in json.loads(texto) if "PC" in j["platforms"].split(", ")), key=precio, reverse=True)
    cual = 0
    return mostrar()


def clic(boton):
    global cual
    cual = (cual + (-1 if boton == "arriba" else 1)) % max(len(juegos), 1)
    return mostrar()


correr(dato, clic)
