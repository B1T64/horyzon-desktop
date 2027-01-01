#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un programa de mentira con ícono en la bandeja: bandeja_falsa.py NOMBRE ICONO [solomenu]. Dice por la salida cada clic que le llega.
import os
import sys
from bus_falso import V, Cosa, GLib, Gio, andar, bus, decir
nombre, icono, *mas = sys.argv[1:]
SNI = "org.kde.StatusNotifierItem"
opciones = {1: "Abrir", 2: "Silenciar", 3: "Salir"}


def parte(i):
    return (i, {"label": V("s", opciones[i]), "enabled": V("b", True), "visible": V("b", True)}, [])


def dibujo(de, hondo, que):
    return (1, (0, {"children-display": V("s", "submenu")}, [V("(ia{sv}av)", parte(i)) for i in opciones]) if de == 0 else parte(de))


def evento(i, que, dato, cuando):
    if que == "clicked":
        decir(nombre, "menú:", opciones[i])


Cosa("/Menu", "com.canonical.dbusmenu", {"Version": V("u", 3), "TextDirection": V("s", "ltr"), "Status": V("s", "normal"), "IconThemePath": V("as", [])},
     {"GetLayout": (["i", "i", "as"], ["u", "(ia{sv}av)"], dibujo), "GetGroupProperties": (["ai", "as"], ["a(ia{sv})"], lambda ids, q: ([parte(i)[:2] for i in ids if i in opciones],)),
      "AboutToShow": ("i", "b", lambda i: (False,)), "Event": ("isvu", "", evento)})
clic = lambda cual: (("ii", "", lambda x, y: decir(nombre, cual)))
Cosa("/StatusNotifierItem", SNI, {"Category": V("s", "ApplicationStatus"), "Id": V("s", nombre), "Title": V("s", nombre), "Status": V("s", "Active"), "IconName": V("s", icono), "Menu": V("o", "/Menu"), "ItemIsMenu": V("b", bool(mas))},
     {"Activate": clic("clic"), "SecondaryActivate": clic("clic del medio"), "ContextMenu": clic("menú propio")})
yo = f"{SNI}-{os.getpid()}-1"
Gio.bus_watch_name_on_connection(bus, "org.kde.StatusNotifierWatcher", 0, lambda *a: bus.call("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher", "RegisterStatusNotifierItem",
                                                                                          V("(s)", (yo,)), None, 0, -1, None, None), None)
andar(yo)
