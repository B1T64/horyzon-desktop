# SPDX-License-Identifier: GPL-3.0-only
"""Para escribir una pieza de la barra en Python. Copiá este archivo al lado del tuyo. Lo que se dicen está en README.md."""
import json
import sys


def muestra(icono, texto, color="texto", ayuda=""):
    return {"mostrar": {"icono": icono, "texto": texto, "color": color, "ayuda": ayuda}}


def decir(que):
    print(json.dumps(que), flush=True)


def correr(dato=None, clic=None):
    """Atiende hasta que Horyzon la cierra; entre un pedido y otro duerme. dato(direccion, texto) y clic(cual) devuelven una muestra."""
    for renglon in sys.stdin:
        j = json.loads(renglon)
        if "hola" in j:
            decir({"hola": 1})
        elif "dato" in j and dato:
            decir(dato(j["direccion"], j["texto"]))
        elif "clic" in j and clic:
            decir(clic(j["clic"]))
        else:
            decir({"listo": True})
