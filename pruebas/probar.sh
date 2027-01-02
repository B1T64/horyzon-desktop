#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Prueba el escritorio dentro de un sway invisible. No usa la pantalla, el sonido, el mouse ni el teclado de nadie.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1; T=$PWD/.trabajo/prueba/$(basename "$1" .sh); mkdir -p "$T"; rm -f "$T"/*.png "$T"/san.*
# Bus propio y vacío: no arranca servicios ni toca los de la sesión real.
if [ -z "$HORYZON_BUS" ]; then
  R=$(mktemp -d "/run/user/$(id -u)/tXXXX") || exit 1; export R HORYZON_BUS=1
  printf '<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd"><busconfig><type>session</type><listen>unix:dir=%s</listen><policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>' "$R" > "$T/bus.conf"
  # Siempre con procesos aparte: ningún guion ve los programas de verdad, así que no los puede cerrar ni frenar por error.
  J=(bwrap --dev-bind / / --perms 1777 --tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --unshare-pid --die-with-parent --proc /proc --)
  # "# encerrado": toca cualquier cosa al azar. Ve todo en solo lectura y no llega a los programas, la red ni los servicios de verdad.
  C=$(readlink -f .trabajo/prueba)
  grep -q '^# encerrado' "$1" && J=(bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --dev-bind-try /sys/kernel/security /sys/kernel/security --tmpfs "/run/user/$(id -u)" --bind "$R" "$R" --tmpfs /tmp
    $(for d in /run/dbus /run/systemd "$HOME/.cache"; do [ -d "$d" ] && echo --tmpfs "$d"; done) --bind "$C" "$C" $(for d in $(sed -n "s/^# disco chico: //p" "$1"); do echo --size 2000000 --tmpfs "$C/$(basename "$1" .sh)/$d"; done) --unshare-pid --unshare-net --unshare-ipc --die-with-parent --new-session --)
  # "# zona propia": $T/zona tapa la hora local del sistema, solo para la prueba. Cambiarla a mitad es como adelantar el reloj.
  Z=$(readlink -f /etc/localtime); grep -q '^# zona propia' "$1" && [ -f "$Z" ] && { z="$C/$(basename "$1" .sh).zona"; cp "$Z" "$z"; J=("${J[@]:0:${#J[@]}-1}" --bind "$z" "$Z" --); }
  # Encerrada, la carpeta de la sesión es un montaje y no se puede borrar desde adentro.
  grep -q '^# encerrado' "$1" && { XDG_RUNTIME_DIR=$R "${J[@]}" dbus-run-session --config-file="$T/bus.conf" bash "$0" "$@"; c=$?; rm -rf "$R"; exit $c; }
  XDG_RUNTIME_DIR=$R exec "${J[@]}" dbus-run-session --config-file="$T/bus.conf" bash "$0" "$@"
fi
# Si por lo que sea no quedó aislado, no se prueba nada: el 1 de enero de 2027 una prueba sin aislar cerró programas reales.
[ "$(cat /proc/1/comm)" = bwrap ] || { echo "MAL   la prueba ve los procesos de verdad: no sigo"; exit 1; }
# Sin un idioma con acentos, como en la CI, wtype no puede escribir una "í"; y con coma decimal, sleep no entiende las esperas.
[ "$(locale charmap)" = UTF-8 ] || export LC_ALL=C.UTF-8; export LC_NUMERIC=C
# HORYZON_LENTO=2 duplica todas las esperas, para máquinas lentas (la CI). Sin la variable no cambia nada.
[ -n "$HORYZON_LENTO" ] && sleep() { command sleep "$(awk "BEGIN{print $1*$HORYZON_LENTO}")"; }
# Sin placa de video, sway dibuja con el procesador.
P=${PLACA:-/dev/dri/renderD129}
# Hyprland adentro de otro no consigue memoria de video con NVIDIA y sin placa no arranca: usa otra, y si no hay se saltea (77).
# HORYZON_VKMS=1, solo en la CI: Hyprland maneja una pantalla virtual (vkms) él mismo, sin sway ni placa. La busca acá y exige el contenedor, así nunca
# puede tomar la pantalla de alguien. Si falta es un error y no un salteo: si no, dejaría de probarse sin que nadie se entere.
DIRECTO=
if grep -q '^# motor: hyprland' "$1" && [ -n "$HORYZON_VKMS" ]; then
  for d in /sys/class/drm/card*; do [ "$(basename "$(readlink -f "$d/device")")" = vkms ] && DIRECTO=/dev/dri/${d##*/}; done
  [ -e /.dockerenv ] && [ -c "$DIRECTO" ] || { rm -rf "${R:?}"; echo "ERROR: HORYZON_VKMS es para el contenedor de la CI, con una pantalla de vkms"; exit 1; }
elif grep -q '^# motor: hyprland' "$1" && [ -z "$PLACA" ]; then
  P=; for d in /dev/dri/renderD*; do [ -e "$d" ] && [ "$(basename "$(readlink -f "/sys/class/drm/${d##*/}/device/driver")")" != nvidia ] && P=$d && break; done
  [ -n "$P" ] || { rm -rf "${R:?}"; echo "SALTEADO: Hyprland necesita una placa de video que no sea NVIDIA"; exit 77; }
fi
[ -e "$P" ] && [ -z "$DIRECTO" ] && export WLR_RENDER_DRM_DEVICE=$P
export XDG_RUNTIME_DIR=$R WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 XDG_CURRENT_DESKTOP=niri GSETTINGS_BACKEND=memory DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS XDG_CONFIG_HOME=$T/config HORYZON_VIDEOS=$T/videos HORYZON_IMAGENES=$T/imagenes HORYZON_PAM=$T/pam XDG_STATE_HOME=$T/estado XDG_CACHE_HOME=$T/cache PULSE_SERVER=none
unset WAYLAND_DISPLAY DISPLAY WAYLAND_SOCKET NIRI_SOCKET HYPRLAND_INSTANCE_SIGNATURE
rm -rf "$T/config" "$T/datos/horyzon" "$T/videos" "$T/imagenes" 2>/dev/null; mkdir -p "$T/config/horyzon" "$T/pam" "$T/videos" "$T/imagenes"
# Contraseña de mentira: "prueba". Nunca se toca la cuenta real.
printf '#!/bin/sh\nread -r c || [ -n "$c" ]; [ "$c" = prueba ]\n' > "$T/pam/ver.sh"; chmod +x "$T/pam/ver.sh"
# pam_exec dice "error del sistema" cuando no coincide; con pam_deny contesta "contraseña mala", como las reglas de verdad.
printf 'auth [success=1 default=ignore] pam_exec.so quiet expose_authtok %s/ver.sh\nauth requisite pam_deny.so\nauth required pam_permit.so\n' "$T/pam" > "$T/pam/horyzon"
SAT=$(sed -n 's/^# satelite: //p' "$1"); export XWLS_MINIMIZE_COMMAND="$PWD/.trabajo/${OBRA:-obra}/horyzon minimizar" XWLS_CLOSE_COMMAND="$PWD/.trabajo/${OBRA:-obra}/horyzon cierreX11 \"\$@\""
sed -e '/spawn-at-startup/d' -e "s|~/.local/bin/horyzon-x11|${SAT:-$PWD/parches/satelite}|" -e "s|~/.config/horyzon|$T/config/horyzon|; s|~/.local/bin/horyzon|$PWD/.trabajo/${OBRA:-obra}/horyzon|" "${KDL:-niri/horyzon.kdl}" > "$T/niri.kdl"
python3 - "$T" <<'P'
import json,sys
import os
# Lo propio de quien prueba, si lo tiene; si no, lo de prueba que va en el repo.
propio='.trabajo/ajustes-usuario.json'
a=json.load(open('datos/ajustes.json')); a.update(json.load(open(propio if os.path.exists(propio) else 'pruebas/datos/ajustes-prueba.json')))
for g in a['cajon']:
    g['comando']=['foot','-a',g['apps'][0],'-T',g['titulo'],'sleep','90']
f='/usr/share/backgrounds/mizuno-as-Big_Dipper.jpg'
if os.path.exists(f): a['fondo']=f
a['bienvenida']=False # sin ajustes propios saldría en todas las pruebas
json.dump(a,open(sys.argv[1]+'/ajustes.json','w'))
P
# Programas de mentira: tapan a los reales con el mismo nombre e ícono, pero abren una terminal vacía.
export XDG_DATA_HOME=$T/datos; mkdir -p "$T/datos/applications"; ln -sfn ~/.local/share/icons "$T/datos/icons"
for d in /usr/share/applications ~/.local/share/applications /var/lib/flatpak/exports/share/applications /var/lib/snapd/desktop/applications; do for f in "$d"/*.desktop; do n=$(basename "$f" .desktop)
  [ -e "$f" ] && sed -E "/^(TryExec|DBusActivatable)=/d; s|^Exec=.*|Exec=foot -a $n -T $n sleep 90|" "$f" > "$T/datos/applications/$n.desktop"; done; done
export HORYZON_AJUSTES=$T/ajustes.json
printf 'output HEADLESS-1 resolution 1920x1080\ndefault_border none\nseat seat0 hide_cursor 0\n' > "$T/sway.conf"
SW=
if [ -z "$DIRECTO" ]; then
sway --unsupported-gpu -c "$T/sway.conf" > "$T/sway.log" 2>&1 & SW=$!
for i in $(seq 40); do H=$(ls "$R" | grep -m1 -E '^wayland-[0-9]+$'); [ -n "$H" ] && break; sleep .1; done
export SWAYSOCK=$(ls "$R"/sway-ipc*.sock | head -1)
# Un mouse queda siempre conectado: si no, cada vez que se va uno niri suelta las teclas apretadas.
WAYLAND_DISPLAY=$H .trabajo/obra/simulador quieto > /dev/null 2>&1 &
fi
# En máquinas lentas, además, el teclado espera un poco antes de la primera tecla.
if [ -n "$HORYZON_LENTO" ]; then wtype() { local x p= a=(); for x; do [ "$p" = -s ] && x=$((x * HORYZON_LENTO)); a+=("$x"); p=$x; done; command wtype -s 400 "${a[@]}"; }; fi
if grep -q '^# motor: hyprland' "$1"; then
  sed -e '/^source\|^exec-once/d' -e "s|~/.local/bin/horyzon|$PWD/.trabajo/${OBRA:-obra}/horyzon|" hyprland/horyzon.conf > "$T/hypr.conf"; printf 'monitor = ,1920x1080,0x0,1\nanimations {\n enabled = false\n}\ninput {\n resolve_binds_by_sym = true\n}\n' >> "$T/hypr.conf"
  # Lo que le falta para correr adentro de sway está en nucleo/pruebas/hyprland_en_sway.cpp.
  if [ -n "$DIRECTO" ]; then donde=(LIBSEAT_BACKEND=seatd AQ_DRM_DEVICES="$DIRECTO"); else donde=(LD_PRELOAD="$PWD/.trabajo/obra/hyprland_en_sway.so" WAYLAND_DISPLAY="$H"); fi
  env "${donde[@]}" Hyprland -c "$T/hypr.conf" > "$T/niri.log" 2>&1 & NI=$!; HY=1
elif grep -q '^# instalado' "$1"; then
  # Tal cual quedó instalado: la configuración y los enlaces de verdad, sin nada de la prueba.
  INST=1; env -u HORYZON_AJUSTES -u HORYZON_PAM -u XDG_DATA_HOME -u HORYZON_BUS XDG_CONFIG_HOME="$HOME/.config" XDG_STATE_HOME=$T/estado WAYLAND_DISPLAY=$H parches/niri-horyzon > "$T/interfaz.log" 2>&1 & NI=$!; INST=1
else
  NIRI=${NIRI:-$(sed -n 's/^# niri: //p' "$1")} # un guion puede pedir otro
  WAYLAND_DISPLAY=$H "${NIRI:-$([ -x bin/niri ] && echo bin/niri || echo niri)}" -c "$T/niri.kdl" > "$T/niri.log" 2>&1 & NI=$!
fi
for i in $(seq 60); do N=$(ls "$R" | grep -E '^wayland-[0-9]+$' | grep -vx "${H:-nada}" | head -1); [ -n "$N" ] && break; sleep .1; done
export WAYLAND_DISPLAY=$N HYPRLAND_INSTANCE_SIGNATURE=$(ls "$R/hypr" 2>/dev/null | head -1); [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ] && export NIRI_SOCKET=$(ls "$R"/niri.*.sock | head -1)
if [ -n "$DIRECTO" ]; then
  H=$N; .trabajo/obra/simulador quieto > /dev/null 2>&1 &
  # Adentro de sway arranca en el escritorio 2 y los guiones cuentan con eso; acá, en el 1.
  for i in $(seq 40); do hyprctl -q dispatch workspace 2 2>/dev/null; hyprctl activeworkspace 2>/dev/null | grep -q 'ID 2 ' && break; sleep .1; done
fi
export PATH=$PWD/.trabajo/${OBRA:-obra}:$PWD/.trabajo/obra:$PATH HORYZON_MOTOR=$PWD/.trabajo/${OBRA:-obra}/horyzon ASAN_OPTIONS=detect_leaks=1:log_path=$T/san TSAN_OPTIONS=log_path=$T/san UBSAN_OPTIONS=print_stacktrace=1:log_path=$T/san
# El Brave de las pruebas es uno vacío, sin red. Su propia caja de seguridad no se puede armar adentro de la nuestra; --test-type saca el cartel que lo avisa.
BRAVE="/opt/brave.com/brave/brave --no-sandbox --test-type"
simulador() { .trabajo/obra/simulador "$@"; }  # siempre el mismo, aunque se pruebe otra versión del motor
foto() { WAYLAND_DISPLAY=$([ -n "$HY" ] && echo "$N" || echo "$H") timeout 3 grim "$T/$1.png"; }
clic() { simulador mouse $1 $2 ${3:-izq}; }
mover() { simulador mouse $1 $2; }
avisar() { gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify "$1" 0 "$2" "$3" "$4" "${5:-[]}" '{}' 6000 >/dev/null; }
a_la_vista() { niri msg -j windows | python3 -c "import json,sys,subprocess as s; g=[w['id'] for w in json.loads(s.check_output(['niri','msg','-j','workspaces'])) if w['name']]; print(sum(w['workspace_id'] not in g for w in json.load(sys.stdin)))"; }
ventana() { foot -a "$1" -T "$2" sleep 90 >/dev/null 2>&1 & }
motor() { for p in $(pgrep -f "^[^ ]*horyzon motor "); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && echo $p; done; }
eval "$(sed -n 's/^# antes: //p' "$1")"
[ -z "$INST" ] && { ./iniciar > "$T/interfaz.log" 2>&1 & INI=$!; }
for i in $(seq 60); do [ -S "$R/horyzon-$N.sock" ] && break; sleep .1; done; sleep 1.5; interfaz() { pgrep -P $INI -x quickshell; }; QS=$(interfaz)
. "$1"
echo "== vivos: motor de ventanas $(kill -0 $NI 2>/dev/null && echo si || echo NO), interfaz $({ [ -n "$INST" ] && [ -S "$R/horyzon-$N.sock" ] || kill -0 $(interfaz) 2>/dev/null; } && echo si || echo NO)"
[ -n "$INI" ] && kill $INI 2>/dev/null; sleep .3; kill $NI 2>/dev/null; sleep .4; [ -n "$HY" ] && pkill -9 -f "Hyprland -c $T/hypr.conf"; [ -n "$SW" ] && kill $SW 2>/dev/null; sleep .3; kill $(jobs -p) 2>/dev/null
for i in $(seq 25); do [ -z "$(motor)" ] && break; sleep .1; done; [ -z "$(motor)" ] || echo "MAL   el motor no terminó"
[ -e "$R/horyzon-$N.sock" ] || [ -e "$R/horyzon-copias-$N" ] && echo "MAL   el motor dejó cosas sin borrar"
# Solo los errores: LeakSanitizer también avisa que no puede usar ptrace, pero busca igual.
for f in "$T"/san.*; do grep -qE 'ERROR: |WARNING: Thread|runtime error' "$f" 2>/dev/null && { echo "MAL   sanitizer: $(grep -m1 -E 'ERROR: |WARNING: Thread|runtime error' "$f")"; head -40 "$f"; }; done
echo "== avisos de la interfaz"; grep -vE 'INFO|DEBUG' "$T/interfaz.log" | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-230 | sort | uniq -c | sort -rn | head -25
grep -q '^# encerrado' "$1" || rm -rf "$R" # encerrada la borra quien la encerró
