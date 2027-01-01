#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un juego de mentira: pantalla completa, dibuja sin parar y anota cada tecla y si pierde el teclado. juego_falso.py APP_ID [x11]
import os
import sys
os.environ.update(GDK_BACKEND="x11" if "x11" in sys.argv else "wayland", GSK_RENDERER="cairo", GTK_A11Y="none")
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import GLib, Gtk, Gdk
GLib.set_prgname(sys.argv[1])
Gtk.init()
decir = lambda *t: print(*t, flush=True)
cuadros = antes = 0
v = Gtk.Window(title="Juego")
d = Gtk.Fixed()
raya = Gtk.Box()
raya.set_size_request(40, 100)
raya.add_css_class("raya")
d.put(raya, 0, 490)
estilo = Gtk.CssProvider()
estilo.load_from_string("window { background: #00ff00; } .raya { background: black; }")
Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), estilo, 800)


def vuelta(*_):  # todo verde, con una raya que camina por el medio
    global cuadros
    cuadros += 1
    d.move(raya, cuadros * 7 % max(1, v.get_width() - 60), 490)
    return True


def tecla(_, letra, codigo, estado):  # el código y no la letra: a los programas X11 el teclado de mentira les llega con otras letras
    decir("tecla", codigo)
    return True


def segundo():
    global antes
    decir("cuadros", cuadros - antes, f"{v.get_width()}x{v.get_height()}")
    antes = cuadros
    return True


def insistir():
    m = Gdk.Display.get_default().get_monitors()[0].get_geometry()
    if v.get_width() < m.width:
        decir("pide la pantalla completa otra vez")
        v.unfullscreen()
        v.fullscreen()


d.add_tick_callback(vuelta)
t = Gtk.EventControllerKey()
t.connect("key-pressed", tecla)
v.add_controller(t)
v.connect("notify::is-active", lambda *_: decir("teclado", "si" if v.is_active() else "NO"))
v.set_child(d)
v.fullscreen()
v.present()
GLib.timeout_add(1000, segundo)
GLib.timeout_add(1500, insistir)
GLib.MainLoop().run()
