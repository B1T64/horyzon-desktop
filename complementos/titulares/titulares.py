#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Lo último de Global Voices, periodistas de todo el mundo, en castellano. Su licencia (CC BY) deja mostrarlo.
import html
import json
import re

from complemento import corto, muestra, recorrer

ICONO = "text-x-generic-symbolic"
LARGO = 36


def leer(_, texto):
    return [html.unescape(re.sub(r"<[^>]+>", "", n["title"]["rendered"])).strip() for n in json.loads(texto)]


def ver(titular):
    return muestra(ICONO, corto(titular, LARGO), ayuda=f"{corto(titular, 160)}. Global Voices")


recorrer(leer, ver, muestra(ICONO, "—", "tenue", "sin datos todavía"))
