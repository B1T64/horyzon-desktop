# SPDX-License-Identifier: GPL-3.0-only
# Para armar servicios de mentira en el bus privado de la prueba: cada Cosa es un objeto con sus datos y lo que sabe hacer.
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
V = GLib.Variant
bus = Gio.bus_get_sync(Gio.BusType.SESSION)


class Cosa:
    # datos: {nombre: Variant}. hace: {método: (entrada, salida, función)}, con una letra por dato, o una lista si son compuestos.
    def __init__(self, ruta, interfaz, datos={}, hace={}, alPedir=None):
        self.ruta, self.interfaz, self.datos, self.hace, self.alPedir = ruta, interfaz, dict(datos), hace, alPedir
        arg = lambda ts, d: "".join(f"<arg type='{t}' direction='{d}'/>" for t in ts)
        xml = f"<node><interface name='{interfaz}'>" + "".join(f"<property name='{k}' type='{v.get_type_string()}' access='readwrite'/>" for k, v in self.datos.items()) \
            + "".join(f"<method name='{m}'>{arg(e, 'in')}{arg(s, 'out')}</method>" for m, (e, s, _) in hace.items()) + "</interface></node>"
        self.id = bus.register_object(ruta, Gio.DBusNodeInfo.new_for_xml(xml).interfaces[0], self._llamar, lambda c, q, r, i, p: self.datos[p], self._escribir)

    def _llamar(self, c, q, r, i, m, p, inv):
        e, s, f = self.hace[m]
        try:
            v = f(*p.unpack())
        except GLib.Error as x:
            return inv.return_gerror(x)
        inv.return_value(V("(" + "".join(s) + ")", v) if s else None)

    def _escribir(self, c, q, r, i, p, v):  # alguien quiere cambiar un dato: se acepta, y alPedir decide qué más pasa
        self.cambiar(**{p: v.unpack()})
        if self.alPedir:
            self.alPedir(p, v.unpack())
        return True

    def cambiar(self, **k):
        nuevos = {n: V(self.datos[n].get_type_string(), v) for n, v in k.items()}
        self.datos.update(nuevos)
        bus.emit_signal(None, self.ruta, "org.freedesktop.DBus.Properties", "PropertiesChanged", V("(sa{sv}as)", (self.interfaz, nuevos, [])))

    def avisar(self, señal, tipo, *v):
        bus.emit_signal(None, self.ruta, self.interfaz, señal, V(tipo, v))

    def sacar(self):
        bus.unregister_object(self.id)


def decir(*t):
    print(*t, flush=True)


def luego(ms, f, *a):
    GLib.timeout_add(ms, lambda: (f(*a), False)[1])


def andar(nombre):
    Gio.bus_own_name_on_connection(bus, nombre, 0, None, None)
    GLib.MainLoop().run()
