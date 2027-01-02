# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# La espiral, para quien la elige: cada ventana nueva se queda con la mitad de otra, hasta que no se lee; doble clic de la rueda acerca y se lee.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
# Dónde se ve cada una: "A:12,64 942x942".
lugares() { python3 -c "
import json,subprocess as s
for w in sorted(json.loads(s.check_output(['niri','msg','-j','windows'])),key=lambda w:w['title']):
    l=w['layout']; q=l['tile_pos_in_workspace_view']
    if not w['is_floating'] and len(w['title'])==1: print(w['title']+(':%d,%d'%tuple(q) if q else ':afuera')+' %dx%d'%tuple(l['tile_size']),end=' | ')"; }
estan() { local d; for i in $(seq 40); do d="$(lugares)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
debe() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
S() { WAYLAND_DISPLAY=$H simulador "$@"; }
# Una terminal con texto que anota los clics que le llegan: botón;columna;fila (M apretar, m soltar).
letras() { foot -a "$1" -T "$1" -o colors.background="$2" sh -c 'printf "\033[?1000h\033[?1006h\033[1m'"$1"'\033[0m\n"; seq -s " " 1 400; stty raw -echo; exec cat >> "'"$T/clics-$1"'"' >/dev/null 2>&1 & }
clics() { sleep .5; tr -d '\033[<' < "$T/clics-$1" | tr Mm 'Mm'; : > "$T/clics-$1"; }
parecidas() { python3 - "$T/$1.png" "$T/$2.png" <<'P'
import sys
from PIL import Image, ImageChops
a,b=(Image.open(x).convert('RGB').crop((0,60,1920,1000)) for x in sys.argv[1:]); h=ImageChops.difference(a,b).convert('L').histogram(); print('igual' if sum(h[24:])<a.width*a.height*.01 else 'distinta')
P
}
sleep .5; horyzon acomodar espiral; sleep .3
letras A 301818; estan "una sola: todo" "A:12,* 1896x* | "; W=$(lugares)
letras B 183018; estan "dos: la mitad" "A:12,* 942x* | B:966,* 942x* | "
letras C 181830; estan "la tercera parte a la segunda" "A:12,* 942x* | B:966,* 942x* | C:966,* 942x* | "
letras D 303018; estan "la cuarta, a la tercera" "*| C:966,* 465x* | D:1443,* 465x* | "; sleep .5; foto 1-cuatro
letras E 301830; sleep .4; letras F 183030; sleep .4; letras G 303030; sleep .4; letras H 104020; sleep 1.2; foto 2-ocho; lugares; echo
espero "el foco está en la última" "*H:1\* | 1 *"
for v in A B C D E F G H; do : > "$T/clics-$v"; done
# Del medio (.5) a la derecha (.9) van 1,8 veces las columnas.
proporcion() { python3 -c "
import sys,re; a,b=(int(re.match(r'0;(\d+)',x)[1]) for x in sys.argv[1:]); print('si' if abs(b/a-1.8)<.06 else 'no',a,b)" "$@"; }
# Un clic común cae en la letra que se ve ahí, aunque esté dibujada chica.
centro() { python3 -c "
import json,subprocess as s,sys
w=next(w for w in json.loads(s.check_output(['niri','msg','-j','windows'])) if w['title']==sys.argv[1]); l=w['layout']; (x,y),(a,b)=l['tile_pos_in_workspace_view'],l['tile_size']; print(round(x+a*float(sys.argv[2])),round(y+b*float(sys.argv[3])))" "$@"; }
pulsa $(centro G .5 .5); m=$(clics G); pulsa $(centro G .9 .5); n=$(clics G); echo "        medio $m, derecha $n"
debe "el clic cae donde se ve" "$(proporcion "$m" "$n")" "si *"
# Un clic de rueda le llega a la ventana; dos, no: acercan.
pulsa $(centro G .5 .5) med; debe "un clic de rueda le llega" "$(clics G)" "1;*M*1;*m"; foto 3-uno; debe "sin acercar" "$(parecidas 2-ocho 3-uno)" igual
dos() { S mouse $(($1-9)) $(($2-9)); S mouse $1 $2 med 2; }
dos $(centro G .5 .5); sleep .8; foto 4-cerca; debe "dos acercan" "$(parecidas 3-uno 4-cerca)" distinta; debe "sin que le lleguen" "$(clics G)" ""
espero "y queda en uso" "*G:1\* *| 1 *"
S mouse 950 530; S mouse 960 540 izq; m=$(clics G); S mouse 1344 540 izq; n=$(clics G); debe "y de cerca también" "$(proporcion "$m" "$n")" "si *"
super -k Left; sleep .8; foto 5-vecina; debe "con las flechas, a la de al lado" "$(parecidas 4-cerca 5-vecina)" distinta
horyzon acercar; sleep .8; foto 6-lejos; debe "el atajo aleja" "$(lugares | grep -c 'A:12')" 1
niri msg action focus-workspace 1; horyzon acercar; sleep .8; foto 7-atajo; horyzon acercar; sleep .6
# Cerrar devuelve el lugar; pantalla completa y volver, al mismo lugar.
antes=$(lugares); super -M shift -k f -m shift; sleep .8; foto 8-completa; super -M shift -k f -m shift; estan "de pantalla completa vuelve a su lugar" "$antes"
super -k f; sleep .7; foto 9-agrandada; super -k f; estan "y de agrandada" "$antes"
for v in H G F E D; do niri msg action close-window --id "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['title']=='$v'))")"; sleep .25; done
estan "al cerrar, las otras crecen" "A:12,* 942x* | B:966,* 942x* | C:966,* 942x* | "
super -M shift -k Left -m shift; sleep .4; lugares; echo
horyzon acomodar lado; estan "se puede elegir otra forma" "*62?x*62?x*62?x*"
horyzon acomodar espiral; estan "y volver a la espiral" "*942x*942x*942x*"
super -M shift -k 2 -m shift; estan "llevar una a otro escritorio deja al resto" "*942x*942x*"; sleep .5; niri msg action focus-workspace 1; sleep .5; foto 10-fin; donde
# Dos que quedaron afuera de la espiral: cuando se abre otra, entran todas, y el foco es de la nueva.
niri msg action focus-workspace 3; sleep .3; horyzon acomodar espiral; sleep .3; niri msg action set-default-column-display normal; letras X 301818; sleep .8; letras Y 183018; sleep .8
niri msg action set-default-column-display dwindle; letras Z 181830; for i in $(seq 30); do l=$(lugares); [[ $l == *X:*942x*Y:*942x499*Z:*942x499* ]] && break; sleep .15; done
debe "las que estaban sueltas entran" "$(lugares | grep -oE '[XYZ]:[^|]+' | tr '\n' ' ')" "X:12,58 942x1010 *942x499 *942x499 *"; espero "con el foco en la nueva" "*Z:3\* | 3 *"
echo "fallas: $FALLAS"
