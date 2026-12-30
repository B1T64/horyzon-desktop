#!/usr/bin/env bash
# Prueba el escritorio dentro de un sway invisible. No usa la pantalla, el sonido, el mouse ni el teclado de nadie.
cd /home/b1t64/Claude/tero; T=$PWD/.trabajo/prueba/$(basename "$1" .sh); mkdir -p "$T"; rm -f "$T"/*.png
# Bus propio y vacío: no arranca servicios ni toca los de la sesión real.
if [ -z "$TERO_BUS" ]; then
  export R=/run/user/1000/pr-t$$ TERO_BUS=1; mkdir -m700 "$R" || exit 1
  printf '<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd"><busconfig><type>session</type><listen>unix:dir=%s</listen><policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>' "$R" > "$T/bus.conf"
  XDG_RUNTIME_DIR=$R exec dbus-run-session --config-file="$T/bus.conf" bash "$0" "$@"
fi
export XDG_RUNTIME_DIR=$R WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 XDG_CURRENT_DESKTOP=niri GSETTINGS_BACKEND=memory XDG_STATE_HOME=$T/estado XDG_CACHE_HOME=$T/cache PULSE_SERVER=none
unset WAYLAND_DISPLAY DISPLAY WAYLAND_SOCKET NIRI_SOCKET
sed -e '/spawn-at-startup.*iniciar/d' niri/tero.kdl > "$T/niri.kdl"
python3 - "$T" <<'P'
import json,sys
a=json.load(open('datos/ajustes.json'))
for g in a['cajon']:
    g['comando']=['foot','-a',g['apps'][0],'-T',g['titulo'],'sleep','90']
json.dump(a,open(sys.argv[1]+'/ajustes.json','w'))
P
# Programas de mentira: tapan a los reales con el mismo nombre e ícono, pero abren una terminal vacía.
export XDG_DATA_HOME=$T/datos; mkdir -p "$T/datos/applications"; ln -sfn ~/.local/share/icons "$T/datos/icons"
for d in /usr/share/applications ~/.local/share/applications /var/lib/flatpak/exports/share/applications /var/lib/snapd/desktop/applications; do for f in "$d"/*.desktop; do n=$(basename "$f" .desktop)
  [ -e "$f" ] && sed -E "/^(TryExec|DBusActivatable)=/d; s|^Exec=.*|Exec=foot -a $n -T $n sleep 90|" "$f" > "$T/datos/applications/$n.desktop"; done; done
export TERO_AJUSTES=$T/ajustes.json
printf 'output HEADLESS-1 resolution 1920x1080\ndefault_border none\nseat seat0 hide_cursor 0\n' > "$T/sway.conf"
sway --unsupported-gpu -c "$T/sway.conf" > "$T/sway.log" 2>&1 & SW=$!
for i in $(seq 40); do H=$(ls "$R" | grep -m1 -E '^wayland-[0-9]+$'); [ -n "$H" ] && break; sleep .1; done
export SWAYSOCK=$(ls "$R"/sway-ipc*.sock | head -1)
WAYLAND_DISPLAY=$H niri -c "$T/niri.kdl" > "$T/niri.log" 2>&1 & NI=$!
for i in $(seq 60); do N=$(ls "$R" | grep -E '^wayland-[0-9]+$' | grep -vx "$H" | head -1); [ -n "$N" ] && break; sleep .1; done
export NIRI_SOCKET=$(ls "$R"/niri.*.sock | head -1) WAYLAND_DISPLAY=$N
export PATH=$PWD/bin:$PWD/.trabajo/obra:$PATH TERO_MOTOR=$PWD/.trabajo/${OBRA:-obra}/tero ASAN_OPTIONS=detect_leaks=0
foto() { WAYLAND_DISPLAY=$H grim "$T/$1.png"; }
clic() { simulador mouse $1 $2 ${3:-izq}; }
mover() { simulador mouse $1 $2; }
avisar() { gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify "$1" 0 "$2" "$3" "$4" "${5:-[]}" '{}' 6000 >/dev/null; }
ventana() { foot -a "$1" -T "$2" sleep 90 >/dev/null 2>&1 & }
./iniciar > "$T/interfaz.log" 2>&1 & QS=$!
for i in $(seq 60); do [ -S "$R/tero-$N.sock" ] && break; sleep .1; done; sleep 1.5
. "$1"
echo "== vivos: niri $(kill -0 $NI 2>/dev/null && echo si || echo NO), interfaz $(kill -0 $QS 2>/dev/null && echo si || echo NO)"
kill $QS $NI 2>/dev/null; sleep .4; kill $SW 2>/dev/null; sleep .3; kill $(jobs -p) 2>/dev/null
echo "== avisos de la interfaz"; grep -vE 'INFO|DEBUG' "$T/interfaz.log" | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-230 | sort | uniq -c | sort -rn | head -25
rm -rf "$R"
