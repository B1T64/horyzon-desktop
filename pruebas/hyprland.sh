# SPDX-License-Identifier: GPL-3.0-only
# Para los guiones de Hyprland: lo mismo que comun.sh, preguntándole a hyprctl.
# Suelto, sin probar.sh, mandaría teclas y clics a la sesión de verdad: el 2 de enero de 2027 pasó. Acá no sigue.
[ "$(cat /proc/1/comm)" = bwrap ] || { echo "ERROR: esto se corre con pruebas/probar.sh. Suelto tocaría la sesión de verdad: no sigo"; exit 1; }
FALLAS=0
# Cada ventana con su espacio, tamaño y lugar: "A:2/936x493@15,61" (f flota, t en pestañas). Al final, el foco y el espacio donde estás.
donde() { python3 -c "
import json,subprocess as s
j=lambda k: json.loads(s.check_output(['hyprctl','-j',k]))
print(' '.join('%s:%s%s%s/%dx%d@%d,%d'%(w['title'],w['workspace']['name'],'f' if w['floating'] else '','t' if w['grouped'] else '',*w['size'],*w['at']) for w in sorted(j('clients'),key=lambda w:w['title'])),'|',j('activewindow').get('title','-'),'|',j('activeworkspace')['name'])"; }
quedo() { local d; for i in $(seq 30); do d="$(donde)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
igual() { if [[ $2 == $3 ]]; then echo "bien  $1: ${2//$'\n'/ / }"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
cual() { hyprctl clients -j | python3 -c "import json,sys;print(next(int(w['address'],16) for w in json.load(sys.stdin) if w['title']==sys.argv[1]))" "$1"; }
foco() { hyprctl -q dispatch focuswindow "title:^$1\$"; sleep .2; }
pide() { python3 -c "
import socket,sys,os
s=socket.socket(socket.AF_UNIX); s.connect(os.environ['XDG_RUNTIME_DIR']+'/horyzon-'+os.environ['WAYLAND_DISPLAY']+'.sock'); s.send((sys.argv[1]+'\n').encode())" "$1"; }
super() { wtype -s 60 -M logo -P Super_L -s 60 "$@" -s 60 -p Super_L -m logo -s 60; }
raton() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); WAYLAND_DISPLAY=$H simulador mouse "$@"; }
# Despacio, como una mano: agarra, para en el medio y suelta.
lleva() { raton $1 $2; hyprctl -q dispatch mouse 1movewindow; raton $((($1+$3)/2)) $((($2+$4)/2)); sleep .3; raton $3 $4; hyprctl -q dispatch mouse 0movewindow; }
