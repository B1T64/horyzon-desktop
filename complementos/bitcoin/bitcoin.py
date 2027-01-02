#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# El precio del bitcoin en dólares y la línea de los últimos siete días.
import json

from complemento import correr, muestra

PUNTOS = 60  # lo más que acepta el dibujo


def dato(_, texto):
    precios = [p for _, p in json.loads(texto)["prices"]]
    linea = precios[:: -(-len(precios) // PUNTOS)]  # una hora de cada tres
    linea[-1] = precios[-1]
    piso, techo = min(linea), max(linea)
    cambio = f"{(precios[-1] / precios[0] - 1) * 100:+.1f}%".replace(".", ",")
    pesos = f"{precios[-1]:,.0f}".replace(",", ".")
    return muestra(
        texto=f"BTC {pesos}",
        ayuda=f"{pesos} dólares, {cambio} en una semana. Powered by CoinGecko",
        forma="linea",
        valores=[(p - piso) / ((techo - piso) or 1) * 100 for p in linea],
    )


correr(dato)
