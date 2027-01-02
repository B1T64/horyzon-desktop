# SPDX-License-Identifier: GPL-3.0-only
# a mano: necesita los grupos que le da pruebas/juegomemoria.sh
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Igual que juegocierra, con la memoria de Brave en el disco, como el 1-1-2027. Se corre con pruebas/juegomemoria.sh, que le da sus grupos:
#   nada: sin tocar la memoria · disco: la de Brave va al disco con el juego puesto · apretado: además no puede volver a crecer · aviso: se le avisa que falta memoria, y va al disco · todo: también la de niri, el traductor y la interfaz
. pruebas/encerrado.sh || exit 1
[ -n "$GRUPO" ] || { echo "se saltea: se corre con pruebas/juegomemoria.sh"; return; }
. pruebas/comun.sh
vivo() { python3 pruebas/quieta.py "$T/$2.png" "$1" "${@:3}" || FALLAS=$((FALLAS+1)); }
al() { for p in "${@:2}"; do echo $p > "$GRUPO/$1/cgroup.procs"; done; }
al_disco() { echo "2G swappiness=max" > "$GRUPO/$1/memory.reclaim" 2>/dev/null || echo 2G > "$GRUPO/$1/memory.reclaim"; } 2>/dev/null # da error al quedarse sin qué sacar
# Como ese día: una que no acepta achicarse (Modrinth), otra agrandada, Brave agrandado y el juego encima.
printf 'import QtQuick\nimport Quickshell\nFloatingWindow { title: "M"; color: "#c06030"; minimumSize: Qt.size(1100, 700) }\n' > "$T/minima.qml"
env "$(tr '\0' '\n' < /proc/$QS/environ | grep '^LD_LIBRARY_PATH=' || echo A=)" "$(readlink /proc/$QS/exe)" -p "$T/minima.qml" > "$T/minima.log" 2>&1 & sleep 1
ventana C C; sleep .8
# TAPADO=18: los segundos que pasa escondido antes de cerrar el juego (ese día fueron 18). VECES=6.
# PESO=200: una página con esos megas propios, que los recorre cada vez que le cambian el tamaño, como las pesadas.
pagina="data:text/html,<body style=background:rgb(32,192,160)><script>const a=new Uint32Array(${PESO:-0}*262144);for(let i=0;i<a.length;i++)a[i]=Math.random()*4e9;onresize=()=>{for(let i=0;i<a.length;i+=1024)a[i]++}</script>"
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$'); rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"
rm -f "$T/ordenes"; mkfifo "$T/ordenes"
DISPLAY=$D setsid bash -c 'echo $$ > "$GRUPO/brave/cgroup.procs"; exec "$@"' - python3 pruebas/brave_ordenes.py "$T/ordenes" $BRAVE --ozone-platform=x11 --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --password-store=basic --mute-audio --proxy-server=127.0.0.1:9 "$pagina" > "$T/brave.log" 2>&1 &
for i in $(seq 60); do niri msg windows | grep -qi brave && break; sleep .25; done; sleep 2
al x11 $(pgrep -x "Xwayland|xwayland-satel.*") # recién ahora: arranca cuando Brave lo pide
B=$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if 'rave' in w['app_id']))")
vivo "con otras dos" 0
de() { niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['title']=='$1'))"; }
agrandar() { niri msg action focus-window --id $1; sleep .2; [ "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['layout']['window_size'][0] for w in json.load(sys.stdin) if w['id']==$1))")" = 1920 ] || niri msg action maximize-window-to-edges --id $1; sleep .3; }
cerrar() { # con qué nombre
  python3 pruebas/juegomemoria.py "$GRUPO" "$MODO, vez $1" "$T/$1-despues.png" kill $J && return; FALLAS=$((FALLAS+1))
  # ¿Lento o perdido? El 1-1-2027 volvió justo al abrirse una pestaña.
  DISPLAY=$D $BRAVE --user-data-dir="$T/perfil" "$pagina" > /dev/null 2>&1; vivo "      y al abrir una pestaña" "$1-pestana"
}
for n in $(seq ${VECES:-6}); do
  agrandar $(de C); agrandar $B
  foot -a org.vinegarhq.Sober -T J sleep 90 >/dev/null 2>&1 & J=$!; sleep .8; niri msg action fullscreen-window --id $(de J); niri msg action focus-window --id $(de J); sleep 1
  [ $MODO = aviso ] && { echo critical > "$T/ordenes"; sleep .5; al_disco brave; }
  case $MODO in disco|apretado) al_disco brave;; todo) al_disco brave; al_disco x11; al_disco resto;; esac
  [ $MODO = apretado ] && echo 120M > "$GRUPO/brave/memory.high"
  sleep ${TAPADO:-.6}; cerrar $n; echo max > "$GRUPO/brave/memory.high"
done
echo "fallas: $FALLAS"; pkill -f -- "--user-data-dir=$T/perfil"; sleep .5
