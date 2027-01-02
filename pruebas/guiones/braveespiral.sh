# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Un Brave de verdad en la espiral: chiquito, de cerca, los clics caen donde se ve, se arrastra por la barra y se agranda del borde.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
lugar() { python3 -c "
import json,subprocess as s
for w in sorted(json.loads(s.check_output(['niri','msg','-j','windows'])),key=lambda w:w['title']):
    l=w['layout']; q=l['tile_pos_in_workspace_view']
    if not w['is_floating']: print(('Z' if 'rave' in (w['app_id'] or '') else w['title'])+(':%d,%d'%tuple(q) if q else ':afuera')+' %dx%d'%tuple(l['tile_size']),end=' | ')"; }
estan() { local d; for i in $(seq 40); do d="$(lugar)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
S() { WAYLAND_DISPLAY=$H simulador "$@"; }
rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"
cat > "$T/hoja.html" <<'H'
<!doctype html><meta charset=utf-8><title>hoja</title><body style="margin:0;background:#fffbe8;font:16px sans-serif"><p style="margin:12px">Este texto se tiene que poder leer de cerca: 0123456789 ñandú.</p>
<div id=m style="position:absolute;width:10px;height:10px;background:red;display:none"></div><script>onmousedown=e=>{m.style.cssText+=`;display:block;left:${e.clientX-5}px;top:${e.clientY-5}px`}</script>
H
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$')
horyzon acomodar espiral; sleep .3; for v in A B C D; do ventana $v $v; sleep .5; done
DISPLAY=$D setsid $BRAVE --ozone-platform=x11 --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --disable-gpu --password-store=basic --proxy-server=127.0.0.1:9 "file://$T/hoja.html" > "$T/brave.log" 2>&1 &
for i in $(seq 60); do lugar | grep -q 'Z:' && break; sleep .25; done; sleep 2; foto 1-chico; lugar; echo
c=$(lugar | grep -oE 'Z:[^|]+' | tr 'x:,' '   ' | awk '{print int($2+$4/2), int($3+$5*.6)}'); set -- $c; echo "        medio de Brave: $1 $2"
S mouse $(($1-9)) $(($2-9)); S mouse $1 $2 med 2; sleep 1.2; foto 2-cerca
S mouse 950 690; S mouse 960 700 izq; sleep .4; foto 3-clic
python3 - "$T/3-clic.png" <<'P' || FALLAS=$((FALLAS+1))
import sys
from PIL import Image
i=Image.open(sys.argv[1]).convert('RGB'); p=[(x,y) for x in range(700,1220,2) for y in range(440,960,2) if (c:=i.getpixel((x,y)))[0]>200 and c[1]<60 and c[2]<60]
x,y=(sum(v)/len(p) for v in zip(*p)) if p else (0,0); b=abs(x-960)<12 and abs(y-700)<12; print(('bien ' if b else 'MAL  '),'el clic cae donde apunta, de cerca: %d,%d (esperaba 960,700)'%(x,y)); sys.exit(not b)
P
S mouse 950 690; S mouse 960 700 med 2; sleep .8; estan "y vuelve" "A:12,58 942x1010 | B:966,58 942x499 | C:966,569 465x499 | D:1443,569 465x244 | Z:1443,82* 465x24* | "
# De la barra de Brave, arriba de todo, a la mitad de abajo de A: se queda con esa mitad.
lleva 1640 832 200 800; sleep 1; foto 4-arrastrada; estan "arrastrarla la pone donde se suelta" "A:12,58 942x499 | *Z:12,569 942x499 | "
# Windows y clic derecho, arrastrando: agranda.
wtype -s 60 -M logo -P Super_L -s 1600 -m logo -p Super_L & w=$!; sleep .4; lleva 800 800 950 800 der; wait $w; sleep .6; foto 5-borde
estan "con Windows y clic derecho se agranda" "A:12,58 10*x499 | B:11*x499 | C:11* | D:* | Z:12,569 10*x499 | "
echo "fallas: $FALLAS"; pkill -f -- "--user-data-dir=$T/perfil"; sleep .6
