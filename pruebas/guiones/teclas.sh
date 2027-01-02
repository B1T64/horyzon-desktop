# SPDX-License-Identifier: GPL-3.0-only
# Las teclas que le llegan a un programa aunque esté atrás las presta niri, y solo al portal: es el que le pregunta a la persona.
# El niri de las pruebas arranca sin esos servicios, así que va otro adentro, con la misma configuración.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
{ cat "$T/niri.kdl"; printf 'debug {\n dbus-interfaces-in-non-session-instances\n}\n'; } > "$T/servicios.kdl"
"$(readlink /proc/$NI/exe)" -c "$T/servicios.kdl" > "$T/servicios.log" 2>&1 & OTRO=$!
pide() { python3 - "$@" <<'P'
import sys, gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
def llamar(n, o, i, m, v): return bus.call_sync(n, o, i, m, v, None, 0, 5000, None).unpack()
if len(sys.argv) > 1: llamar("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "RequestName", GLib.Variant("(su)", (sys.argv[1], 0)))
try: print("prestada" if llamar("org.gnome.Shell", "/org/gnome/Shell", "org.gnome.Shell", "GrabAccelerators", GLib.Variant("(a(suu))", ([("<ctrl>F8", 1, 128)],)))[0][0] else "inválida")
except GLib.Error as e: print("no" if "AccessDenied" in e.message else e.message)
P
}
# Los protocolos que niri le ofrece a un programa: get_registry y sync, y se leen los nombres hasta que contesta.
ofrecidos() { python3 - <<'P'
import os, socket, struct
s = socket.socket(socket.AF_UNIX); s.connect(os.environ["XDG_RUNTIME_DIR"] + "/" + os.environ["WAYLAND_DISPLAY"])
s.sendall(struct.pack("=III", 1, 12 << 16 | 1, 2) + struct.pack("=III", 1, 12 << 16, 3)); d = b""
while True:
    while len(d) < 8 or len(d) < struct.unpack_from("=I", d, 4)[0] >> 16: d += s.recv(65536)
    quien, t = struct.unpack_from("=II", d)
    if quien == 3: break
    if quien == 2: print(d[16:16 + struct.unpack_from("=I", d, 12)[0] - 1].decode())
    d = d[t >> 16:]
P
}
debe() { if [ "$2" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
for i in $(seq 40); do gdbus introspect --session --dest org.gnome.Shell --object-path /org/gnome/Shell 2>/dev/null | grep -q GrabAccelerators && break; sleep .15; done
debe "un programa cualquiera no puede" "$(pide)" no
debe "el portal sí" "$(pide org.freedesktop.impl.portal.desktop.gnome)" prestada
debe "y cuando el portal se fue, tampoco" "$(pide)" no
debe "otro con un nombre parecido, no" "$(pide org.freedesktop.impl.portal.desktop.gnome.otro)" no
ofrece=$(ofrecidos); debe "el protocolo sin ventana que pregunte no se ofrece" "$(grep -c xx_hotkey <<< "$ofrece")" 0
debe "y se pudo mirar qué se ofrece" "$(grep -c '^wl_compositor$' <<< "$ofrece")" 1
kill $OTRO; echo "fallas: $FALLAS"
