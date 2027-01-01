#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un UPower de mentira: una notebook con batería. Por la entrada recibe "porcentaje estado enchufada segundos" y avisa el cambio.
# estado: 1 cargando, 2 usándose, 4 llena
import os, sys
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
V, D, U = GLib.Variant, "org.freedesktop.UPower.Device", "org.freedesktop.UPower"
CAMINO = "/org/freedesktop/UPower/devices/DisplayDevice"
def datos(p, estado, enchufada, s):
    return {U: {"OnBattery": V("b", not enchufada), "LidIsClosed": V("b", False), "LidIsPresent": V("b", True), "DaemonVersion": V("s", "1.90")},
            D: {"Type": V("u", 2), "PowerSupply": V("b", True), "IsPresent": V("b", True), "Percentage": V("d", p), "State": V("u", estado), "Energy": V("d", p / 2), "EnergyFull": V("d", 50.), "EnergyRate": V("d", 9.),
                "TimeToEmpty": V("x", s if estado == 2 else 0), "TimeToFull": V("x", s if estado == 1 else 0), "IconName": V("s", "battery-good-symbolic"), "NativePath": V("s", "BAT0"), "Model": V("s", "de prueba"), "Capacity": V("d", 90.)}}
e = datos(80, 2, False, 9000)
XML = "<node>" + "".join(f"<interface name='{i}'>" + "".join(f"<property name='{k}' type='{v.get_type_string()}' access='read'/>" for k, v in e[i].items())
    + ("<method name='EnumerateDevices'><arg type='ao' direction='out'/></method><method name='GetDisplayDevice'><arg type='o' direction='out'/></method>" if i == U else "") + "</interface>" for i in e) + "</node>"
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
def llamar(c, q, r, i, m, p, inv): inv.return_value(V("(ao)", ([],)) if m == "EnumerateDevices" else V("(o)", (CAMINO,)))
for i in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
    bus.register_object(CAMINO if i.name == D else "/org/freedesktop/UPower", i, llamar, lambda c, s, r, i, p: e[i][p], None)
def cambio(canal, _):
    p, estado, enchufada, s = map(int, os.read(canal, 99).split()); e.update(datos(p, estado, bool(enchufada), s))
    for i, r in ((D, CAMINO), (U, "/org/freedesktop/UPower")): bus.emit_signal(None, r, "org.freedesktop.DBus.Properties", "PropertiesChanged", V("(sa{sv}as)", (i, e[i], [])))
    return True
GLib.io_add_watch(os.open(sys.argv[1], os.O_RDWR), GLib.IO_IN, cambio)
Gio.bus_own_name_on_connection(bus, U, 0, None, None)
GLib.MainLoop().run()
