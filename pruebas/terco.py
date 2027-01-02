#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un programa que al cerrarlo pregunta si guardar y se queda abierto. Anota cada pregunta. terco.py TÍTULO [x11]
import os
import sys
os.environ.update(GDK_BACKEND="x11" if "x11" in sys.argv else "wayland", GSK_RENDERER="cairo", GTK_A11Y="none")
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import GLib, Gtk
GLib.set_prgname("terco")
Gtk.init()
v = Gtk.Window(title=sys.argv[1])
v.set_child(Gtk.Label(label=sys.argv[1]))


def preguntar(_):
    print("pregunta", flush=True)
    v.set_child(Gtk.Label(label="¿Guardar los cambios?"))
    return True


v.connect("close-request", preguntar)
v.present()
GLib.MainLoop().run()
