# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Al cerrar un juego a pantalla completa, Brave, que estaba tapado y con una página quieta, se ve enseguida. El 1-1-2027 quedó vacío medio minuto; nunca se pudo repetir.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
vivo() { python3 pruebas/quieta.py "$T/$2.png" "$1" "${@:3}" || FALLAS=$((FALLAS+1)); }
# Como ese día: una que no acepta achicarse (Modrinth), otra agrandada, Brave agrandado y el juego encima.
printf 'import QtQuick\nimport Quickshell\nFloatingWindow { title: "M"; color: "#c06030"; minimumSize: Qt.size(1100, 700) }\n' > "$T/minima.qml"
env "$(tr '\0' '\n' < /proc/$QS/environ | grep '^LD_LIBRARY_PATH=' || echo A=)" "$(readlink /proc/$QS/exe)" -p "$T/minima.qml" > "$T/minima.log" 2>&1 & sleep 1
ventana C C; sleep .8
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$'); rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"
DISPLAY=$D setsid $BRAVE --ozone-platform=x11 --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --password-store=basic --mute-audio --proxy-server=127.0.0.1:9 "data:text/html,<body style=background:rgb(32,192,160)>" > "$T/brave.log" 2>&1 &
for i in $(seq 60); do niri msg windows | grep -qi brave && break; sleep .25; done; sleep 2
B=$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if 'rave' in w['app_id']))")
vivo "con otras dos" 0
de() { niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['title']=='$1'))"; }
agrandar() { niri msg action focus-window --id $1; sleep .2; [ "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['layout']['window_size'][0] for w in json.load(sys.stdin) if w['id']==$1))")" = 1920 ] || niri msg action maximize-window-to-edges --id $1; sleep .3; }
for n in 1 2 3 4; do
  agrandar $(de C); agrandar $B; 
  foot -a org.vinegarhq.Sober -T J sleep 90 >/dev/null 2>&1 & J=$!; sleep .8; niri msg action fullscreen-window --id $(de J); niri msg action focus-window --id $(de J); sleep 1.6
  kill $J; vivo "se cierra el juego, vez $n" "$n-despues"
done
echo "fallas: $FALLAS"; pkill -f -- "--user-data-dir=$T/perfil"; sleep .5
