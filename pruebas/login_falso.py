#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# logind de mentira en el bus privado de la prueba: presta el freno de suspender y, con SIGUSR1, avisa que la PC se duerme. No duerme nada.
import gi, os, select, signal, sys, time
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
XML = """<node><interface name="org.freedesktop.login1.Manager">
<method name="Inhibit"><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="h" direction="out"/></method>
<signal name="PrepareForSleep"><arg type="b"/></signal></interface></node>"""
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
marca, frenos = sys.argv[1], []
di = lambda t: print(t, flush=True)
def llamar(con, quien, ruta, iface, met, par, inv):
    leer, escribir = os.pipe()
    frenos.append(leer)
    di("freno: " + " ".join(par.unpack()[i] for i in (0, 1, 3)))
    inv.return_value_with_unix_fd_list(GLib.Variant("(h)", (0,)), Gio.UnixFDList.new_from_array([escribir]))
def dormir():
    antes = time.monotonic()
    bus.emit_signal(None, "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "PrepareForSleep", GLib.Variant("(b)", (True,)))
    def mirar():
        # El freno está suelto cuando nadie tiene la otra punta abierta.
        sueltos = all(select.select([f], [], [], 0)[0] for f in frenos)
        if sueltos or time.monotonic() - antes > 5:
            di(f"se duerme {'sin que nadie la frene' if not frenos else 'al soltarse el freno' if sueltos else 'porque pasaron 5 s'}, pantalla {'bloqueada' if os.path.exists(marca) else 'ABIERTA'}")
            return False
        return True
    GLib.timeout_add(20, mirar)
    return True
bus.register_object("/org/freedesktop/login1", Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], llamar, None, None)
Gio.bus_own_name_on_connection(bus, "org.freedesktop.login1", 0, None, None)
GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, dormir)
GLib.MainLoop().run()
