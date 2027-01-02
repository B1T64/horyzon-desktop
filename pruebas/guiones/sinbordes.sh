# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Un grupo sin bordes: se prende y se apaga sin perder nada, la vista se mueve y se aleja con el mouse, y arrastrar nunca acerca ni aleja.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
shopt -s extglob
# La cámara y dónde está cada ventana en el plano, preguntado directo: el "niri msg" instalado puede no saber de planos.
cat > "$T/plano.py" <<'P'
import json, os, socket, sys
def pedir(q):
    s = socket.socket(socket.AF_UNIX); s.connect(os.environ['NIRI_SOCKET']); s.sendall(json.dumps(q).encode() + b'\n')
    return next(iter(json.loads(s.makefile().readline())['Ok'].values()))
e = next(w for w in pedir('Workspaces') if w['is_focused']); c = e.get('canvas')
def lugar(w):
    p = w['layout'].get('pos_in_canvas'); return 'fuera' if p is None else '%d,%d' % (round(p[0]), round(p[1]))
vs = sorted((w for w in pedir('Windows') if w['workspace_id'] == e['id']), key=lambda w: w['title'])
q = sys.argv[1]
if q == 'camara': print('no hay' if not c else '%d %d %.2f' % (round(c['x']), round(c['y']), c['zoom']))
elif q == 'grupo': print(e['id'])
elif q == 'lugares': print(' '.join(w['title'] + ':' + lugar(w) for w in vs))
else: print(next(lugar(w) for w in vs if w['title'] == q).replace(',', ' '))
P
plano() { python3 "$T/plano.py" "$1"; }
pedir() { python3 -c "import socket,sys; s=socket.socket(socket.AF_UNIX); s.connect('$R/horyzon-$N.sock'); s.sendall(sys.argv[1].encode()+b'\n')" "$1"; sleep .8; }
debe() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
S() { WAYLAND_DISPLAY=$H simulador "$@"; }
con_ctrl_super() { wtype -s 60 -M ctrl -P Control_L -M logo -P Super_L -s $(($1 + 400)) -m logo -p Super_L -m ctrl -p Control_L & local w=$!; sleep .5 ${HORYZON_LENTO:+.5}; shift; "$@"; wait $w; }
con_super() { wtype -s 60 -M logo -P Super_L -s $(($1 + 400)) -m logo -p Super_L & local w=$!; sleep .5 ${HORYZON_LENTO:+.5}; shift; "$@"; wait $w; }
sleep .5
for v in A B C; do ventana ${v,} $v; sleep .5; done; quedo "tres, como siempre" "A:1.1/942 B:2.1/942 C:2.2/942 "
debe "de fábrica no hay plano" "$(plano camara)" "no hay"; foto 1-antes
pedir '{"hace":"acomodar","dato":"sinbordes"}'; foto 2-prendido
debe "al prenderlo la vista queda donde estaba" "$(plano camara)" "0 0 1.00"; antes=$(plano lugares); echo "      $antes"
debe "y las tres pasan al plano" "$antes" "A:*,* B:*,* C:*,*"; [[ $antes == *fuera* ]] && debe "ninguna afuera" "$antes" "sin fuera"
# Mover una ventana, y mover la vista.
read -r bx by < <(plano B); con_super 1100 S arrastrar 1400 300 1000 500; sleep .5; read -r cx cy < <(plano B)
debe "tecla Windows y arrastrar mueve la ventana lo mismo que el mouse" "$((cx-bx)) $((cy-by))" "-400 200"; debe "sin mover la vista" "$(plano camara)" "0 0 1.00"
l=$(plano lugares); con_ctrl_super 1100 S arrastrar 1500 800 900 600; sleep .5
debe "con Ctrl, arrastrar mueve la vista y no acerca ni aleja" "$(plano camara)" "600 200 1.00"; debe "las ventanas no cambian de lugar en el plano" "$(plano lugares)" "$l"; foto 3-vista
# Alejarse y volver.
S mouse 960 540; con_ctrl_super 700 S rueda 4; sleep .6; read -r _ _ z < <(plano camara); debe "Ctrl, tecla Windows y rueda aleja" "$z" "0.[1-9]*"; foto 4-lejos
con_ctrl_super 900 S rueda -12; sleep .6; debe "y para el otro lado vuelve al tamaño real, no más" "$(plano camara)" "* 1.00"
con_ctrl_super 700 S rueda 4; sleep .6
pedir "{\"hace\":\"isla\",\"que\":\"todo\",\"id\":$(plano grupo)}"; foto 5-todo; read -r x y z < <(plano camara); echo "      ver todo: $x $y $z"
niri msg action screenshot-window --path "$T/lejos.png" --id "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['title']=='B'))")"; sleep 1
debe "la captura de una ventana sale a tamaño real" "$(python3 -c "from PIL import Image; print(*Image.open('$T/lejos.png').size)")" "942 *"
# De lejos se agarran sin tecla. Dónde está A en la pantalla sale de la cuenta.
read -r ax ay < <(plano A); read -r px py < <(python3 -c "print(round(($ax-$x)*$z+60), round(($ay-$y)*$z+60))")
S arrastrar $px $py $((px+100)) $((py+40)); sleep .5; read -r dx dy < <(plano A)
debe "de lejos, arrastrar una ventana la mueve más en el plano que en la pantalla" "$(python3 -c "print(abs(($dx-$ax)*$z-100)<3 and abs(($dy-$ay)*$z-40)<3)")" True
debe "y tampoco acerca" "$(plano camara)" "$x $y $z"
S mouse $((px+90)) $((py+40)); S mouse $((px+100)) $((py+40)) med 2; sleep 1; debe "doble clic de la rueda va a esa ventana, al tamaño real" "$(plano camara)" "* 1.00"; espero "y queda con el foco" "A:1\* *"; foto 6-ir
# Pantalla completa y volver: cada una a su lugar.
l=$(plano lugares); niri msg action fullscreen-window; sleep .8; debe "a pantalla completa sale del plano" "$(plano A)" fuera; foto 7-completa
niri msg action fullscreen-window; sleep .8; debe "y vuelve a su lugar" "$(plano lugares)" "$l"
# Una isla.
pedir "{\"hace\":\"isla\",\"que\":\"todo\",\"id\":$(plano grupo)}"; pedir "{\"hace\":\"isla\",\"que\":\"nueva\",\"id\":$(plano grupo)}"; foto 8-isla
corridas() { python3 - "$1" "$2" <<'P'
import sys
a,b=(dict((w.split(':')[0],tuple(map(int,w.split(':')[1].split(',')))) for w in x.split()) for x in sys.argv[1:])
d={(b[k][0]-a[k][0],b[k][1]-a[k][1]) for k in a}; x=[max(abs(p[i]-q[i]) for p in d for q in d) for i in (0,1)]
print('juntas' if max(x)<=1 else 'separadas', *next(iter(d)))
P
}
# El nombre está arriba a la izquierda de la isla, apoyado en sus ventanas.
read -r x y z < <(plano camara); l=$(plano lugares); read -r nx ny < <(python3 -c "
v=[tuple(map(int,w.split(':')[1].split(','))) for w in '$l'.split()]; print(round((min(p[0] for p in v)-$x)*$z+15), round((min(p[1] for p in v)-$y)*$z-15))")
S mouse $nx $ny; sleep .5; S arrastrar $nx $ny $((nx+300)) $((ny+60)); sleep 1; m=$(plano lugares); r=$(corridas "$l" "$m")
debe "arrastrar el nombre de la isla lleva todas juntas" "$r" "juntas 3?? *"; debe "sin mover la vista" "$(plano camara)" "$x $y $z"; foto 8-llevada
S arrastrar $((nx+300)) $((ny+60)) $nx $ny; sleep 1; debe "y de vuelta" "$(corridas "$l" "$(plano lugares)")" "juntas @(0|1|-1) @(0|1|-1)"
ventana d D; sleep .8; debe "una ventana nueva aparece en el plano" "$(plano D)" "* *"; foto 9-nueva
# Doble clic de la rueda en lo vacío: todo, y otra vez, de vuelta. Arriba de todo, a la izquierda de la isla, no hay ventanas.
S mouse 960 540; con_ctrl_super 1100 S arrastrar 300 300 900 700; sleep .5; v=$(plano camara); S mouse 90 90; S mouse 100 100 med 2; sleep 1; w=$(plano camara); S mouse 90 90; S mouse 100 100 med 2; sleep 1
debe "doble clic de la rueda en lo vacío muestra todo" "$([ "$w" != "$v" ] && echo cambia)" cambia; debe "y otro vuelve" "$(plano camara)" "$v"
# Con el teclado: ver todo, elegir con las flechas e ir.
S mouse 960 540; con_ctrl_super 1100 S arrastrar 1500 800 700 400; sleep .5; super -k Home; sleep 1; read -r _ _ z < <(plano camara); debe "tecla Windows e Inicio muestra todo" "$z" "0.*"
super -k Left; sleep .5; super -M shift -k a -m shift; sleep 1; debe "tecla Windows, Mayús y A va a la elegida" "$(plano camara)" "* 1.00"; foto 10-teclado
# El video flotante y lo que baja del cajón no son del plano: se quedan en la pantalla.
ventana v "Picture-in-Picture"; sleep 1.2; en() { python3 - "$1" <<'P'
import json,os,socket,sys
s=socket.socket(socket.AF_UNIX); s.connect(os.environ['NIRI_SOCKET']); s.sendall(b'"Windows"\n')
print(next(w['layout']['tile_pos_in_workspace_view'] for w in json.loads(s.makefile().readline())['Ok']['Windows'] if w['title'].startswith(sys.argv[1])))
P
}
p=$(en Pic); debe "el video queda fijo en la pantalla" "$p" "\[*"; con_ctrl_super 1100 S arrastrar 500 300 900 600; sleep .5; debe "aunque se mueva la vista" "$(en Pic)" "${p/[/\\[}"; foto 11-video
horyzon cajon terminal; sleep 2; foto 12-cajon; horyzon cajon terminal; sleep 1
super; sleep 1; foto 13-general; super; sleep .8
# Y apagarlo.
pedir '{"hace":"acomodar","dato":"grilla"}'; sleep .5; debe "al apagarlo no queda plano" "$(plano camara)" "no hay"; foto 14-apagado
debe "y las cuatro vuelven a los cuadros" "$(planta)" "A:?.?/942 B:?.?/942 C:?.?/942 D:?.?/942 *"
