# Para los guiones que tocan ventanas y espacios. Mouse y teclado entran por afuera de niri, como los de verdad.
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Suelto, sin probar.sh, mandaría teclas y clics a la sesión de verdad: el 2 de enero de 2027 pasó. Acá no sigue.
[ "$(cat /proc/1/comm)" = bwrap ] || { echo "ERROR: esto se corre con pruebas/probar.sh. Suelto tocaría la sesión de verdad: no sigo"; exit 1; }
FALLAS=0
abierta() { niri msg -j overview-state | grep -oE 'true|false'; }
# Cada ventana con su espacio: "A:1* B:2f" (* con el foco, f flotando, g guardada). Al final, el espacio donde estás.
donde() { python3 -c "
import json,subprocess as s
j=lambda k: json.loads(s.check_output(['niri','msg','-j',k]))
e={w['id']:w for w in j('workspaces')}
print(' '.join(w['title']+':'+('g' if e[w['workspace_id']]['name'] else str(e[w['workspace_id']]['idx']))+('*' if w['is_focused'] else '')+('f' if w['is_floating'] else '') for w in sorted(j('windows'),key=lambda w:w['title']) if w['workspace_id']), '|', next(w['idx'] for w in e.values() if w['is_focused']), '| de', len(e))"; }
espero() { local d; for i in $(seq 40); do d="$(donde), vista $(abierta)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d  (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
super() { wtype -s 60 -M logo -P Super_L -s 60 "$@" -s 60 -p Super_L -m logo -s 60; }
sosten() { wtype -s 60 -M logo -P Super_L -s "$1" -p Super_L -m logo & sleep .4; }
# El primer movimiento de un mouse recién conectado se pierde: por eso va uno antes.
pulsa() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); WAYLAND_DISPLAY=$H simulador mouse "$1" "$2" "${3:-izq}"; }
lleva() { WAYLAND_DISPLAY=$H simulador mouse $(($1-9)) $(($2-9)); sleep .1; WAYLAND_DISPLAY=$H simulador arrastrar "$@"; }
rueda() { mover 960 540; simulador rueda "$1"; }
# Cada ventana con su columna, fila, ancho y si se ve entera: "A:1.1/942 B:2.1/942x" (x: quedó afuera). La columna y la fila
# son las que se ven: los cuadros de niri son una sola columna de las suyas.
planta() { python3 -c "
import json,subprocess as s
vs=sorted(json.loads(s.check_output(['niri','msg','-j','windows'])),key=lambda w:w['title'])
def lugar(w):
    l=w['layout']; p,q=l['pos_in_scrolling_layout'],l['tile_pos_in_workspace_view']
    de=[v['layout'] for v in vs if v['workspace_id']==w['workspace_id'] and v['layout']['pos_in_scrolling_layout']]
    if not p or not all(o['tile_pos_in_workspace_view'] for o in de): return p
    x=lambda o: round(o['tile_pos_in_workspace_view'][0]); y=lambda o: (round(o['tile_pos_in_workspace_view'][1]),o['pos_in_scrolling_layout'])
    return [len({x(o) for o in de if x(o)<=x(l)}),sum(x(o)==x(l) and y(o)<=y(l) for o in de)]
for w in vs:
    l=w['layout']; p=lugar(w)
    print(w['title']+':'+('%d.%d'%tuple(p) if p else 'f')+'/'+str(l['window_size'][0])+('' if l['tile_pos_in_workspace_view'] else 'x'),end=' ')"; }
quedo() { local d; for i in $(seq 40); do d="$(planta)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
# Dónde está cada cosa en la barra: el ícono número $2 del grupo $1, con las cantidades de ventanas de cada grupo atrás.
icono() { python3 -c "
import sys; g,i,*n=map(int,sys.argv[1:]); x=57
for k in n[:g-1]: x+=(24*k+8 if k else 12)+6
print(x+6+24*(i-1)+10)" "$@"; }
boton() { local b=$1; shift; python3 -c "
import sys; b,*n=map(int,sys.argv[1:]); x=57
for k in n: x+=(24*k+8 if k else 12)+6
print(x+15+31*(b-1))" "$b" "$@"; }
