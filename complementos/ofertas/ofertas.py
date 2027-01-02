#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Juegos de Steam con buena crítica que hoy están rebajados, del más rebajado al menos.
import json

from complemento import corto, muestra, recorrer

ICONO = "starred-symbolic"


def leer(_, texto):
    return sorted(json.loads(texto), key=lambda j: -float(j["savings"]))


def ver(j):
    baja = f"{float(j['savings']):.0f}% menos"
    precio = f"US${j['salePrice']}".replace(".", ",")
    return muestra(ICONO, f"{corto(j['title'])} {precio}", ayuda=f"{j['title']}, {baja}, crítica {j['metacriticScore']} de 100. Precio de Estados Unidos, según CheapShark")


recorrer(leer, ver, muestra(ICONO, "—", "tenue", "hoy no hay"))
