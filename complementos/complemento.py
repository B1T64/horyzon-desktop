# SPDX-License-Identifier: GPL-3.0-only
"""Para escribir una pieza de la barra en Python. Copiá este archivo al lado del tuyo. Lo que se dicen está en README.md."""
import json
import sys
import traceback


def muestra(icono="", texto="", color="texto", ayuda="", forma=None, valores=()):
    """forma: barras, linea, medidor o espectro. valores: los números que dibuja, de 0 a 100."""
    m = {"icono": icono, "texto": texto, "color": color, "ayuda": ayuda}
    if forma:
        m["dibujo"] = {"forma": forma, "valores": list(valores)}
    return {"mostrar": m}


def decir(que):
    print(json.dumps(que, ensure_ascii=False).encode(errors="replace").decode(), flush=True)  # media letra suelta no es texto


def probar(hacer, *con):
    """Lo que llega de internet puede ser cualquier cosa: si no se entiende, queda lo que se veía."""
    try:
        return hacer(*con)
    except Exception:
        traceback.print_exc()
        return {"listo": True}


def correr(dato=None, clic=None, rato=None, sonido=None):
    """Atiende hasta que Horyzon la cierra; entre un pedido y otro duerme.

    Todas devuelven una muestra: dato(direccion, texto), clic(cual), rato() y sonido(bandas).
    """
    for renglon in sys.stdin:
        j = json.loads(renglon)
        if "hola" in j:
            decir({"hola": 1})
        elif j.get("dato") == "rato" and rato:
            decir(probar(rato))
        elif j.get("dato") == "sonido" and sonido:
            decir(probar(sonido, j["bandas"]))
        elif j.get("dato") == "internet" and dato:
            decir(probar(dato, j["direccion"], j["texto"]))
        elif "clic" in j and clic:
            decir(probar(clic, j["clic"]))
        else:
            decir({"listo": True})
