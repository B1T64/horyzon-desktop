# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl";
# Brave pide un archivo: el cuadro (el de Archivos, de verdad) tiene que flotar en el medio y, al cerrarlo, Brave tiene que volver a responder.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
mkdir -p "$T/casa"; HOME=$T/casa GDK_BACKEND=wayland nautilus --gapplication-service > "$T/archivos.log" 2>&1 & AR=$!
python3 pruebas/portal_falso.py > "$T/portal.log" 2>&1 & PO=$!
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$'); rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"
DISPLAY=$D setsid $BRAVE --ozone-platform=x11 --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --password-store=basic --mute-audio --proxy-server=127.0.0.1:9 "file://$PWD/pruebas/cuadros.html" > "$T/brave.log" 2>&1 &
for i in $(seq 60); do niri msg windows | grep -qi brave && break; sleep .25; done; sleep 2; ventana otra N; sleep .8
# "B:c2 A:f*": clics que recibió Brave, y si el cuadro flota (f) en el medio (m) y tiene el foco (*).
hay() { niri msg -j windows | python3 -c "
import json,sys
for w in sorted(json.load(sys.stdin),key=lambda w:w['app_id']):
    l=w['layout']; p=l['tile_pos_in_workspace_view']; t=l['window_size']
    if 'rave' in w['app_id']: print('B:'+w['title'].split()[1]+('x%d'%t[1]),end=' ')
    if 'autilus' in w['app_id']: print('A:'+('f' if w['is_floating'] else 'suelta')+('m' if p and abs(p[0]+t[0]/2-960)<20 and p[1]>=46 and p[1]+t[1]<=1080 else '')+('*' if w['is_focused'] else ''),t,p,end=' ')"; }
es() { local d; for i in 1 2 3 4 5 6 7 8 9 10 11 12; do d=$(hay); [[ $d == $2 ]] && break; sleep .2; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
es "al empezar" 'B:c0x1010 '
pulsa 500 1020; es "el cuadro flota en el medio, encima de Brave" 'B:c1x1010 A:fm\**'; foto 1-cuadro
pulsa 200 700; es "tocar Brave te lleva al cuadro" 'B:c1x1010 A:fm\**'; foto 2-clic
numero() { niri msg -j windows | python3 -c "import json,sys; print(next((w['$2'] for w in json.load(sys.stdin) if '$1' in w['app_id']),0))"; }
juntos() { local i a b; for i in 1 2 3 4 5 6 7 8; do a=$(numero rave workspace_id); b=$(numero autilus workspace_id); [ "$a" = "$b" ] && break; sleep .15; done; if [ "$a" = "$b" ]; then echo "bien  $1"; else echo "MAL   $1: Brave en $a, cuadro en $b"; FALLAS=$((FALLAS+1)); fi; }
antes=$(numero rave workspace_id); niri msg action move-window-to-workspace --window-id $(numero rave id) --focus false 2; sleep .4; juntos "llevar Brave a otro grupo se lleva el cuadro"
[ "$antes" != "$(numero rave workspace_id)" ] || { echo "MAL   Brave no se movió"; FALLAS=$((FALLAS+1)); }
niri msg action focus-workspace 2; es "y ahí se puede usar" 'B:c1x1010 A:fm\**'; foto 4-otro-grupo
C=$(numero autilus id); pulsa 1416 246; sleep .6; [ "$(numero autilus id)" = 0 ] && echo "bien  la X del cuadro lo cierra" || { echo "MAL   la X del cuadro no lo cierra"; FALLAS=$((FALLAS+1)); niri msg action close-window --id $C; }
es "cerrado el cuadro" 'B:c1x1010 '; pulsa 200 700; es "Brave vuelve a responder" 'B:c2x1080 '
pulsa 500 1060; es "pedido en pantalla completa" 'B:c3x* A:fm\**'; sleep .7; foto 3-completa
echo "fallas: $FALLAS"; cat "$T/portal.log"; kill $PO $AR; pkill -f -- "--user-data-dir=$T/perfil"; sleep .3
