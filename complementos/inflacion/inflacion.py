#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# La inflación de los últimos doce meses, una barra por mes. El número es el último.
import json
from math import prod

from complemento import correr, muestra


def numero(n):
    return f"{n:.1f}%".replace(".", ",")


def dato(_, texto):
    meses = [m["valor"] for m in json.loads(texto)[-12:]]
    techo = max(meses)
    anual = (prod(1 + m / 100 for m in meses) - 1) * 100
    return muestra(texto=numero(meses[-1]), ayuda=f"último mes {numero(meses[-1])}, en doce meses {numero(anual)}", forma="barras", valores=[m / techo * 100 for m in meses])


correr(dato)
