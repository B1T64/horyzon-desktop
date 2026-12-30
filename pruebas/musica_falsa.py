#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un reproductor de mentira en el bus de la prueba, y un servidor local que contesta monedas y letras inventadas.
import gi, http.server, json, sys, threading, time
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
class Red(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        r = ({"rates": {"USD": 1, "ARS": 1500, "EUR": .9}} if "/latest" in self.path else {"compra": 1580, "venta": 1600} if "/blue" in self.path else
             [{"duration": 200, "syncedLyrics": "\n".join(f"[00:{i:02d}.00] renglón número {i}" for i in range(0, 60, 2))}, {"duration": 90, "syncedLyrics": "[00:00.00] la otra versión"}])
        b = json.dumps(r).encode(); print("pidieron", self.path, flush=True)
        self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
threading.Thread(target=http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), Red).serve_forever, daemon=True).start()
V, t0 = GLib.Variant, time.time()
e = {"PlaybackStatus": V("s", "Playing"), "LoopStatus": V("s", "None"), "Shuffle": V("b", False), "Rate": V("d", 1.0), "Volume": V("d", 1.0),
     "Metadata": V("a{sv}", {"mpris:trackid": V("o", "/a/1"), "mpris:length": V("x", 200_000_000), "xesam:title": V("s", "Canción de prueba"), "xesam:artist": V("as", ["Los Inventados"]), "xesam:album": V("s", "Disco falso")}),
     **{"Can" + x: V("b", True) for x in ("GoNext", "GoPrevious", "Play", "Pause", "Seek", "Control")}, "MinimumRate": V("d", 1.0), "MaximumRate": V("d", 1.0)}
base = {"Identity": V("s", "Reproductor"), "DesktopEntry": V("s", "spotify_spotify"), "CanQuit": V("b", False), "CanRaise": V("b", False), "HasTrackList": V("b", False), "SupportedUriSchemes": V("as", []), "SupportedMimeTypes": V("as", [])}
P = lambda n, t, a="read": f'<property name="{n}" type="{t}" access="{a}"/>'
XML = "<node><interface name='org.mpris.MediaPlayer2'>" + "".join(P(k, v.get_type_string()) for k, v in base.items()) + "</interface><interface name='org.mpris.MediaPlayer2.Player'>" + "".join(f"<method name='{m}'/>" for m in ("Next", "Previous", "Pause", "PlayPause", "Stop", "Play")) + "<method name='Seek'><arg type='x' direction='in'/></method><method name='SetPosition'><arg type='o' direction='in'/><arg type='x' direction='in'/></method><signal name='Seeked'><arg type='x'/></signal>" + "".join(P(k, v.get_type_string(), "readwrite" if k in ("LoopStatus", "Shuffle", "Rate", "Volume") else "read") for k, v in e.items()) + P("Position", "x") + "</interface></node>"
def pos(): return int((time.time() - t0) * 1e6)
def llamar(c, q, r, i, m, p, inv): print("orden:", m, p.unpack(), flush=True); inv.return_value(None)
def leer(c, s, r, i, p): return V("x", pos()) if p == "Position" else {**base, **e}[p]
def escribir(c, s, r, i, p, v): e[p] = v; print("cambió", p, v.unpack(), flush=True); c.emit_signal(None, r, "org.freedesktop.DBus.Properties", "PropertiesChanged", V("(sa{sv}as)", (i, {p: v}, []))); return True
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
for i in Gio.DBusNodeInfo.new_for_xml(XML).interfaces: bus.register_object("/org/mpris/MediaPlayer2", i, llamar, leer, escribir)
Gio.bus_own_name_on_connection(bus, "org.mpris.MediaPlayer2.prueba", 0, None, None)
GLib.MainLoop().run()
