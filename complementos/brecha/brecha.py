#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto más caro está el dólar blue que el oficial. Usa dos direcciones, en el orden de pieza.json.
import json

from complemento import correr, muestra

venta = {}


def pesos(n):  # 1500 -> $1.500
    return f"${n:,.0f}".replace(",", ".")


def dato(direccion, texto):
    venta[direccion] = json.loads(texto)["venta"]
    if len(venta) < 2:
        return muestra("view-sort-descending-symbolic", "—", "tenue", "sin datos todavía")
    brecha = round((venta[0] / venta[1] - 1) * 100)
    return muestra("view-sort-descending-symbolic", f"{brecha}%", ayuda=f"blue {pesos(venta[0])}, oficial {pesos(venta[1])}")


correr(dato)
