# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Brave de verdad CON placa de video: que no se congele, no quede negro y ponga los menús en su lugar, hagas lo que hagas con la ventana.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$'); rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"
DISPLAY=$D setsid $BRAVE --ozone-platform=${OZ:-x11} --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --password-store=basic --mute-audio --proxy-server=127.0.0.1:9 "file://$PWD/pruebas/cuadros.html" > "$T/brave.log" 2>&1 &
for i in $(seq 60); do niri msg windows | grep -qi brave && break; sleep .25; done; sleep 2
B=$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if 'rave' in w['app_id']))")
# Cuánto tarda en volver a moverse, y si algo quedó negro o viejo, mirando la ventana entera.
vivo() { python3 pruebas/vivo.py "$T/$2.png" "$1" "${@:3}" || FALLAS=$((FALLAS+1)); }
tam() { niri msg action set-window-width --id $B "$1"; }
vivo "recién abierto" 0
tam 33.333%; vivo "a un tercio" 1; tam 66.667%; vivo "a dos tercios" 2; tam 50%; vivo "a la mitad" 3
niri msg action maximize-window-to-edges --id $B; vivo "agrandada" 4; niri msg action maximize-window-to-edges --id $B; vivo "achicada" 5
niri msg action focus-workspace-down; sleep 4; niri msg action focus-workspace-up; vivo "volver de otro grupo" 6
niri msg action toggle-overview; sleep 1.5; niri msg action toggle-overview; vivo "salir de la vista" 7
horyzon minimizar; sleep 3; niri msg action focus-workspace 1; horyzon mostrar buscador; sleep .3; wtype -k Escape; horyzon guardar; sleep .2; niri msg action move-window-to-workspace --window-id $B 1; niri msg action focus-window --id $B; vivo "volver de minimizada" 8
# El clic en la página pide pantalla completa, como el botón de YouTube.
pulsa 500 700; vivo "pantalla completa" 9 1080; pulsa 500 700; vivo "salir de pantalla completa" 10 1010
for i in 1 2 3 4 5 6; do tam 40%; sleep .12; tam 60%; sleep .12; done; tam 50%; vivo "muchos cambios seguidos" 11
niri msg action toggle-window-floating --id $B; vivo "flotando" 12; niri msg action toggle-window-floating --id $B; vivo "acomodada" 13
echo "fallas: $FALLAS"; pkill -f -- "--user-data-dir=$T/perfil"; sleep .5
