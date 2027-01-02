# SPDX-License-Identifier: GPL-3.0-only
# niri: pruebas/monitores/lanzar
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; export HORYZON_EXTENSION=3200x1080; python3 -I pruebas/login_falso.py "$R/horyzon-bloqueado-$N" > "$T/login.log" 2>&1 & LO=$!; sleep .5
# La pantalla bloqueada, al enchufar y sacar monitores, dormir sin ninguno y cerrarse la interfaz: no se ve nada de atrás y siempre hay dónde poner la contraseña.
. pruebas/encerrado.sh || exit 1
. pruebas/monitores/comun.sh
# Magenta puro: solo lo tiene la ventana. Cuántos puntos se ven de ese color en cada monitor.
cuenta() { python3 -I -c "
import sys
for f in sys.argv[1:] or [0]:
    d=open(f,'rb').read(); b=d.split(b'\\n',3)[3] if d else b''
    print(sum(r>200 and g<60 and a>200 for r,g,a in zip(b[::21],b[1::21],b[2::21])) if d else '-', end=' ')" "$@"; }
ve() { local o; for o in 1 2; do timeout 4 grim -o headless-$o -t ppm - 2> /dev/null | cuenta; done; }
marcada() { [ -e "$R/horyzon-bloqueado-$N" ] && echo si || echo no; }
secreta() { foot -o colors.background=ff00ff -o colors-dark.background=ff00ff -T secreta$1 sh -c 'while read -r l; do echo "$l" >> '$T'/tecleado; done' > /dev/null 2>&1 & command sleep .9; }
paso() { local v; v=$(ve); foto "$1" headless-1 2> /dev/null; si "$1 ($v)" "$(marcada) $(tr -d '0 -' <<< "$v")" "si "; }
abre() { wtype -s 200 "${1:-prueba}" -k Return; command sleep 1.4; }
niri msg action focus-monitor headless-1; secreta 1; niri msg action focus-monitor headless-2; secreta 2; command sleep .6; v=$(ve); si "control: suelta, se ve en los dos ($v)" "$v" "[1-9]* [1-9]*"
horyzon mostrar bloqueo; command sleep 1.6; paso a-bloqueada
G=; for i in $(seq 12); do timeout 3 grim -o headless-1 -t ppm - > $T/r$i.ppm 2>/dev/null & G="$G $!"; [ $i = 3 ] && orden sacar 2; command sleep .05; done; wait $G; command sleep 1; paso b-sacado-el-2
orden poner 2 1920x1280; for i in $(seq 14); do timeout 3 grim -o headless-2 -t ppm $T/p$i.ppm 2>/dev/null; command sleep .03; done; command sleep .8; paso c-puesto-el-2
orden sacar 1; command sleep 1; paso d-sacado-el-1
orden poner 1 1280x1024; command sleep 1.2; paso e-otro-tamano
orden sacar 1; orden sacar 2; command sleep 2; orden poner 1 1920x1080; command sleep 1.6; paso f-sin-ninguno-y-vuelve
wtype -s 200 mala -k Return; command sleep 1.4; paso g-con-una-mala
orden sacar 1; command sleep .5; kill -9 $(interfaz); command sleep .3; orden poner 1 1920x1080; command sleep 4; paso h-sin-pantallas-y-sin-interfaz
orden poner 2 1920x1280; command sleep 1; for i in 1 2 3 4 5 6; do orden sacar 2; command sleep .07; orden poner 2 1920x1280; command sleep .07; done; command sleep 1.2; paso i-falso-contacto
orden sacar 1; orden sacar 2; command sleep .5; abre; orden poner 1 1920x1080; orden poner 2 1920x1280; command sleep 1; echo "      a ciegas, sin monitores: $(marcada)"
[ "$(marcada)" = no ] || abre; si "con la buena se abre" "$(marcada)" no
orden sacar 1; orden sacar 2; kill -USR1 $LO; command sleep 2; si "al dormirse sin monitores" "$(grep '^se duerme' "$T/login.log" | tail -1)" "se duerme al soltarse el freno*" # lo suelta cuando el motor de ventanas confirmó; la marca se escribe aparte y puede llegar después
orden poner 1 1920x1080; for i in 1 2 3 4 5 6; do timeout 3 grim -o headless-1 -t ppm $T/d$i.ppm; command sleep .05; done; command sleep 5; paso j-despierta
q=$(readlink -f /proc/$(interfaz)/exe); LD_LIBRARY_PATH=$PWD/.trabajo/quickshell/usr/lib/x86_64-linux-gnu "$q" kill --pid $(interfaz) > /dev/null; command sleep 5; paso k-se-cerro-la-interfaz
abre; si "y se puede entrar" "$(marcada)" no
si "lo tecleado bloqueada no llegó a la ventana" "$(cat $T/tecleado 2>/dev/null)" ""
si "en ninguna foto de los cambios" "$(cuenta $T/[rpd]*.ppm | tr -d "0 -")" ""
rm -f $T/*.ppm; kill $LO; echo "fallas: $FALLAS"
