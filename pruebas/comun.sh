# Para los guiones que tocan ventanas y espacios. Mouse y teclado entran por afuera de niri, como los de verdad.
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
FALLAS=0
abierta() { niri msg -j overview-state | grep -oE 'true|false'; }
# Cada ventana con su espacio: "A:1* B:2f" (* con el foco, f flotando, g guardada). Al final, el espacio donde estás.
donde() { python3 -c "
import json,subprocess as s
j=lambda k: json.loads(s.check_output(['niri','msg','-j',k]))
e={w['id']:w for w in j('workspaces')}
print(' '.join(w['title']+':'+('g' if e[w['workspace_id']]['name'] else str(e[w['workspace_id']]['idx']))+('*' if w['is_focused'] else '')+('f' if w['is_floating'] else '') for w in sorted(j('windows'),key=lambda w:w['title']) if w['workspace_id']), '|', next(w['idx'] for w in e.values() if w['is_focused']), '| de', len(e))"; }
espero() { local d; for i in 1 2 3 4 5 6 7 8; do d="$(donde), vista $(abierta)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d  (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
super() { wtype -s 60 -M logo -P Super_L -s 60 "$@" -s 60 -p Super_L -m logo -s 60; }
sosten() { wtype -s 60 -M logo -P Super_L -s "$1" -p Super_L -m logo & sleep .4; }
# El primer movimiento de un mouse recién conectado se pierde: por eso va uno antes.
pulsa() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); WAYLAND_DISPLAY=$H simulador mouse "$1" "$2" "${3:-izq}"; }
lleva() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); sleep .1; WAYLAND_DISPLAY=$H simulador arrastrar "$@"; }
rueda() { mover 960 540; simulador rueda "$1"; }
# Cada ventana con su columna, fila, ancho y si se ve entera: "A:1.1/942 B:2.1/942x" (x: quedó afuera).
planta() { python3 -c "
import json,subprocess as s
for w in sorted(json.loads(s.check_output(['niri','msg','-j','windows'])),key=lambda w:w['title']):
    l=w['layout']; p=l['pos_in_scrolling_layout']; q=l['tile_pos_in_workspace_view']
    print(w['title']+':'+('%d.%d'%tuple(p) if p else 'f')+'/'+str(l['window_size'][0])+('' if q else 'x'),end=' ')"; }
quedo() { local d; for i in 1 2 3 4 5 6 7 8 9 10; do d="$(planta)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
# Dónde está cada cosa en la barra: el ícono número $2 del grupo $1, con las cantidades de ventanas de cada grupo atrás.
icono() { python3 -c "
import sys; g,i,*n=map(int,sys.argv[1:]); x=57
for k in n[:g-1]: x+=(24*k+8 if k else 12)+6
print(x+6+24*(i-1)+10)" "$@"; }
boton() { local b=$1; shift; python3 -c "
import sys; b,*n=map(int,sys.argv[1:]); x=57
for k in n: x+=(24*k+8 if k else 12)+6
print(x+15+31*(b-1))" "$b" "$@"; }
