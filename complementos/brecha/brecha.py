#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto más caro está el dólar blue que el oficial. Usa dos direcciones, en el orden de pieza.json.
import json

from complemento import correr, muestra

venta = {}


def dato(direccion, texto):
    venta[direccion] = json.loads(texto)["venta"]
    if len(venta) < 2:
        return muestra("view-sort-descending-symbolic", "—", "tenue", "sin datos todavía")
    brecha = round((venta[0] / venta[1] - 1) * 100)
    return muestra("view-sort-descending-symbolic", f"{brecha}%", ayuda=f"blue ${venta[0]:.0f}, oficial ${venta[1]:.0f}")


correr(dato)
