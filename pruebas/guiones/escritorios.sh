# SPDX-License-Identifier: GPL-3.0-only
# antes: . pruebas/sonido.sh
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Alt+Tab se queda en este escritorio, Súper+Tab va y vuelve, y lo que no se ve deja de dibujarse pero sigue sonando.
. pruebas/comun.sh
alttab() { wtype -s 80 -M alt -P Alt_L -s 80 $(for i in $(seq "$1"); do echo "-k Tab -s 250"; done) -m alt -p Alt_L -s 80; }
ventana a A; sleep .5; ventana b B; sleep .5; niri msg action focus-workspace 2; sleep .3; ventana c C; sleep .5; ventana d D; sleep 1
espero "dos en cada escritorio" "A:1 B:1 C:2 D:2\* | 2 *"
alttab 1; espero "Alt+Tab va a la otra de acá" "A:1 B:1 C:2\* D:2 | 2 *"; sleep .8
alttab 2; espero "dos veces: da la vuelta sin irse a otro escritorio" "A:1 B:1 C:2\* D:2 | 2 *"; sleep .8
wtype -s 80 -M alt -P Alt_L -s 80 -k Tab -s 400 -m alt -p Alt_L & sleep .45; foto 1-cambiador; wait $!; sleep .5
super -k Tab; espero "Súper+Tab vuelve al anterior" "* | 1 *"; sleep .3
super -k Tab; espero "y otra vez al de antes" "* | 2 *"
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$')
titulo() { niri msg -j windows | python3 -c "import json,sys,re; print(next((m[0] for w in json.load(sys.stdin) if (m:=re.match(r'\d+ \d+ \d+',w['title'] or ''))),'0 0 0'))"; }
gasto() { for p in $(pgrep -f -- "--user-data-dir=$T/perfil"); do awk '{print $14+$15}' /proc/$p/stat 2>/dev/null; done | paste -sd+ | bc; }
medir() { local a=($(titulo)) x=$(gasto); sleep 4; local b=($(titulo)) y=$(gasto); DIB=$(((b[0]-a[0])/4)); REL=$(((b[1]-a[1])/4)); SON=$((b[2]-a[2])); CPU=$(((y-x)/4)); echo "        $1: $DIB dibujos por segundo, $REL pasos de reloj por segundo, sonido $((SON*100/40))%, procesador $CPU% de un núcleo"; }
for tipo in x11 wayland; do
  rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"; niri msg action focus-workspace 1; sleep .3
  DISPLAY=$D setsid /opt/brave.com/brave/brave --ozone-platform=$tipo --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --disable-gpu --password-store=basic --proxy-server=127.0.0.1:9 --autoplay-policy=no-user-gesture-required "file://$PWD/pruebas/congelar.html" > "$T/brave.log" 2>&1 &
  for i in $(seq 60); do [ "$(titulo)" != "0 0 0" ] && break; sleep .25; done; sleep 2
  medir "$tipo a la vista"; V=$DIB; S1=$SON; niri msg action focus-workspace 2; sleep 4; medir "$tipo en otro escritorio"; E=$DIB; S2=$SON
  [ $V -gt 10 ] && [ $E -le 2 ] && echo "bien  $tipo: escondida deja de dibujar" || { echo "MAL   $tipo: dibuja $V a la vista y $E escondida"; FALLAS=$((FALLAS+1)); }
  [ $S2 -ge 32 ] && echo "bien  $tipo: y sigue sonando" || { echo "MAL   $tipo: el sonido avanzó $S2 de 40 (a la vista $S1)"; FALLAS=$((FALLAS+1)); }
  niri msg action focus-workspace 1; sleep 1; medir "$tipo al volver"; [ $DIB -gt 10 ] && echo "bien  $tipo: al volver sigue sola" || { echo "MAL   $tipo: al volver dibuja $DIB"; FALLAS=$((FALLAS+1)); }
  pkill -f -- "--user-data-dir=$T/perfil"; sleep .8
done
echo "fallas: $FALLAS"
