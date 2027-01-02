# SPDX-License-Identifier: GPL-3.0-only
# La captura: estirar de las puntas, mover el recuadro, y que salga exactamente lo que se marcó. Ventana, texto y color.
# La carpeta de imágenes sale de la configuración de la persona, como en una PC de verdad.
# antes: unset HORYZON_IMAGENES; echo "XDG_PICTURES_DIR=\"$T/imagenes\"" > "$XDG_CONFIG_HOME/user-dirs.dirs"
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
mira() { python3 - "$T" "$@" <<'P'
import glob,os,sys
from PIL import Image, ImageChops
t,que,x,y,w,h=sys.argv[1],sys.argv[2],*map(int,sys.argv[3:7])
fs=sorted(glob.glob(t+'/imagenes/*.png'),key=os.path.getmtime)
if not fs: print('MAL  ',que+': no se guardó nada'); sys.exit(1)
a=Image.open(fs[-1]).convert('RGB'); b=Image.open(t+'/0-antes.png').convert('RGB').crop((x,y,x+w,y+h))
if a.size!=(w,h): print('MAL  ',que+': mide',a.size,'y no',(w,h)); sys.exit(1)
d=ImageChops.difference(a,b); m=max(e[1] for e in d.getextrema())
print('bien ' if m<=6 else 'MAL  ',que+':',a.size,'diferencia máxima',m); sys.exit(m>6)
P
[ $? = 0 ] || FALLAS=$((FALLAS+1)); }
# Con el mouse de adentro: el de afuera aprieta unos puntos antes y acá se mide de a uno.
estira() { mover "$1" "$2"; sleep .1; simulador arrastrar "$@"; }
printf '\033[?25l\n\n   HOLA HORYZON 2026\n' > "$T/hola.txt"
foot -a a -T A --font=monospace:size=30 sh -c "cat '$T/hola.txt'; sleep 60" & sleep 1.2; mover 100 1060; sleep .4; foto 0-antes
horyzon captura; sleep .9; foto 1-abierta
estira 480 270 300 200; estira 1440 540 1500 540; estira 800 500 850 480; sleep .2; foto 2-movido
wtype -k Right; wtype -M shift -k Down -m shift; sleep .1; wtype -k Return; sleep .8; mira "recuadro estirado, movido y con flechas" 351 180 1200 611
foto 3-aviso
horyzon captura; sleep .8; foto 4-recuerda; estira 100 100 340 260; sleep .1; clic 960 986; sleep .7; mira "uno nuevo, con el botón redondo" 100 100 240 160
horyzon captura; sleep .7; clic 790 986; sleep 1; foto 5-ventanas; clic 960 400; sleep .2; clic 960 986; sleep 1.2; ls "$T/imagenes" | wc -l
horyzon captura color; sleep 1; mover 700 27; sleep .2; mover 705 27; sleep .3; foto 6-color; clic 705 27; sleep .4
C=$(simulador pegar); python3 -c "
from PIL import Image
a=Image.open('$T/0-antes.png').convert('RGB').getpixel((705,27)); c='$C'.strip(); b=[int(c[i:i+2],16) for i in (1,3,5)]
ok=max(abs(x-y) for x,y in zip(a,b))<=6; print('bien ' if ok else 'MAL  ','color copiado',c,'era',a); raise SystemExit(not ok)" || FALLAS=$((FALLAS+1))
horyzon captura texto; sleep .8; foto 7-texto; estira 20 60 900 260; sleep 3; T1=$(simulador pegar); [[ $T1 == *"HOLA HORYZON 2026"* ]] && echo "bien  texto leído: $T1" || { echo "MAL   texto: $T1"; FALLAS=$((FALLAS+1)); }
horyzon captura video; sleep .8; foto 8-video; wtype -k Escape; sleep .3; foto 9-nada
echo "fallas: $FALLAS"
