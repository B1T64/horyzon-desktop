# SPDX-License-Identifier: GPL-3.0-only
# Un Brave de verdad en otro escritorio deja de dibujarse, pero sigue sonando. Lo usan los guiones congelar*, con tipo=x11 o wayland.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$')
titulo() { niri msg -j windows | python3 -c "import json,sys,re; print(next((m[0] for w in json.load(sys.stdin) if (m:=re.match(r'\d+ \d+ \d+',w['title'] or ''))),'0 0 0'))"; }
gasto() { for p in $(pgrep -f -- "--user-data-dir=$T/perfil"); do awk '{print $14+$15}' /proc/$p/stat 2>/dev/null; done | paste -sd+ | bc; }
medir() { local a=($(titulo)) x=$(gasto); sleep 4; local b=($(titulo)) y=$(gasto); DIB=$(((b[0]-a[0])/4)); REL=$(((b[1]-a[1])/4)); SON=$((b[2]-a[2])); CPU=$(((y-x)/4)); echo "        $1: $DIB dibujos por segundo, $REL pasos de reloj por segundo, sonido $((SON*100/40))%, procesador $CPU% de un núcleo"; }
rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"; niri msg action focus-workspace 1; sleep .3
DISPLAY=$D setsid $BRAVE --ozone-platform=$tipo --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --disable-gpu --password-store=basic --proxy-server=127.0.0.1:9 --autoplay-policy=no-user-gesture-required "file://$PWD/pruebas/congelar.html" > "$T/brave.log" 2>&1 &
for i in $(seq 60); do [ "$(titulo)" != "0 0 0" ] && break; sleep .25; done; sleep 2
medir "$tipo a la vista"; V=$DIB; S1=$SON; niri msg action focus-workspace 2; sleep 4; medir "$tipo en otro escritorio"; E=$DIB; S2=$SON
[ $V -gt 10 ] && [ $E -le 2 ] && echo "bien  $tipo: escondida deja de dibujar" || { echo "MAL   $tipo: dibuja $V a la vista y $E escondida"; FALLAS=$((FALLAS+1)); }
[ $S2 -ge 32 ] && echo "bien  $tipo: y sigue sonando" || { echo "MAL   $tipo: el sonido avanzó $S2 de 40 (a la vista $S1)"; FALLAS=$((FALLAS+1)); }
niri msg action focus-workspace 1; sleep 1; medir "$tipo al volver"; [ $DIB -gt 10 ] && echo "bien  $tipo: al volver sigue sola" || { echo "MAL   $tipo: al volver dibuja $DIB"; FALLAS=$((FALLAS+1)); }
pkill -f -- "--user-data-dir=$T/perfil"; sleep .8
echo "fallas: $FALLAS"
