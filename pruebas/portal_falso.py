# SPDX-License-Identifier: GPL-3.0-only
# Un portal de prueba: le pasa los pedidos de abrir o guardar al Archivos de verdad, igual que en una sesión normal.
import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib
DBusGMainLoop(set_as_default=True); bus = dbus.SessionBus(); R = 'org.freedesktop.portal.Request'; F = 'org.freedesktop.portal.FileChooser'
class Pedido(dbus.service.Object):
    @dbus.service.signal(R, signature='ua{sv}')
    def Response(self, codigo, datos): pass
class Portal(dbus.service.Object):
    def abrir(self, cual, quien, padre, titulo, op):
        ruta = '/org/freedesktop/portal/desktop/request/%s/%s' % (quien[1:].replace('.', '_'), op['handle_token'])
        r = Pedido(bus, ruta); fin = lambda c=2, d=None: r.Response(c, dbus.Dictionary(d or {}, signature='sv'))
        a = dbus.Interface(bus.get_object('org.gnome.Nautilus', '/org/freedesktop/portal/desktop'), 'org.freedesktop.impl.portal.FileChooser')
        getattr(a, cual)(ruta, '', padre, titulo, dbus.Dictionary({'modal': True}, signature='sv'), reply_handler=fin, error_handler=lambda e: (print(e, flush=True), fin()), timeout=60)
        return dbus.ObjectPath(ruta)
    @dbus.service.method(F, in_signature='ssa{sv}', out_signature='o', sender_keyword='q')
    def SaveFile(self, padre, titulo, op, q=None): return self.abrir('SaveFile', q, padre, titulo, op)
    @dbus.service.method(F, in_signature='ssa{sv}', out_signature='o', sender_keyword='q')
    def OpenFile(self, padre, titulo, op, q=None): return self.abrir('OpenFile', q, padre, titulo, op)
    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature='ss', out_signature='v')
    def Get(self, i, n): return dbus.UInt32(4)
    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature='s', out_signature='a{sv}')
    def GetAll(self, i): return {'version': dbus.UInt32(4)}
n = dbus.service.BusName('org.freedesktop.portal.Desktop', bus); Portal(bus, '/org/freedesktop/portal/desktop'); GLib.MainLoop().run()
