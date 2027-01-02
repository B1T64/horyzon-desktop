#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto sale un juego en Steam, y avisa con color si está rebajado. El número del juego está en su dirección de la
# tienda y va en pieza.json. Para seguir hasta cuatro, agregá direcciones.
import json

from complemento import corto, muestra, recorrer

ICONO = "applications-games-symbolic"
juegos = {}


def leer(direccion, texto):
    juegos[direccion] = json.loads(texto)[0]
    return [j for _, j in sorted(juegos.items())]


def dolares(t):
    return f"US${t}".replace(".", ",")


def ver(j):
    rebajado = j["isOnSale"] == "1"
    antes = f", antes {dolares(j['normalPrice'])}" if rebajado else ", sin rebaja"
    return muestra(ICONO, f"{corto(j['title'])} {dolares(j['salePrice'])}", "acento" if rebajado else "texto", f"{j['title']}{antes}. Precio de Estados Unidos, según CheapShark")


recorrer(leer, ver, muestra(ICONO, "—", "tenue", "sin datos todavía"))
