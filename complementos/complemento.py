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


def corto(texto, letras=24):
    """Para que un nombre largo no empuje a las demás piezas."""
    return texto if len(texto) <= letras else texto[: letras - 1].rstrip() + "…"


def recorrer(leer, ver, vacio):
    """Para mostrar una lista de a una cosa: un clic o la rueda pasa a la que sigue.

    leer(direccion, texto) da la lista, ver(cosa) una muestra, y vacio es la muestra de cuando no hay ninguna.
    """
    cosas, cual = [], 0

    def mostrar():
        if not cosas:
            return vacio
        m = ver(cosas[cual])
        if len(cosas) > 1:
            m["mostrar"]["ayuda"] += f" ({cual + 1} de {len(cosas)})"
        return m

    def dato(direccion, texto):
        nonlocal cosas, cual
        cosas, cual = leer(direccion, texto), 0
        return mostrar()

    def clic(boton):
        nonlocal cual
        cual = (cual + (-1 if boton == "arriba" else 1)) % max(len(cosas), 1)
        return mostrar()

    correr(dato, clic)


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
