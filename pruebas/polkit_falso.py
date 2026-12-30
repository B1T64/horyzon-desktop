#!/usr/bin/python3
# polkit de mentira en el bus privado de la prueba: acepta al agente y le pide una contraseña. No autentica a nadie.
import gi, sys, os
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
XML = """<node><interface name="org.freedesktop.PolicyKit1.Authority">
<method name="RegisterAuthenticationAgent"><arg type="(sa{sv})" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/></method>
<method name="RegisterAuthenticationAgentWithOptions"><arg type="(sa{sv})" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="a{sv}" direction="in"/></method>
<method name="UnregisterAuthenticationAgent"><arg type="(sa{sv})" direction="in"/><arg type="s" direction="in"/></method>
<property name="BackendName" type="s" access="read"/><property name="BackendVersion" type="s" access="read"/><property name="BackendFeatures" type="u" access="read"/>
<signal name="Changed"/></interface></node>"""
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
def listo(c, r):
    try: c.call_finish(r); print("polkit falso: el pedido terminó", flush=True)
    except GLib.Error as e: print("polkit falso: terminó con", e.message, flush=True)
def llamar(con, quien, ruta, iface, met, par, inv):
    inv.return_value(None)
    if met.startswith("Register"):
        print("polkit falso: se registró un agente", flush=True)
        def pedir():
            con.call(quien, par[2], "org.freedesktop.PolicyKit1.AuthenticationAgent", "BeginAuthentication",
                GLib.Variant("(sssa{ss}sa(sa{sv}))", ("org.ejemplo.instalar", "Hay que autenticarse para instalar un programa", "system-software-install", {}, "galleta-de-prueba", [("unix-user", {"uid": GLib.Variant("u", os.getuid())})])),
                None, 0, 120000, None, listo)
        GLib.timeout_add(int(sys.argv[1]) if len(sys.argv) > 1 else 3000, lambda: (pedir(), False)[1])
bus.register_object("/org/freedesktop/PolicyKit1/Authority", Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], llamar,
    lambda c, s, r, i, p: {"BackendName": GLib.Variant("s", "falso"), "BackendVersion": GLib.Variant("s", "1"), "BackendFeatures": GLib.Variant("u", 0)}[p], None)
Gio.bus_own_name_on_connection(bus, "org.freedesktop.PolicyKit1", 0, None, None)
GLib.MainLoop().run()
