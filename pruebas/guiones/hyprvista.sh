# motor: hyprland
# Lo que necesita que Hyprland dibuje: cómo se ven los paneles, copiar texto y color, el video que te sigue y el bloqueo.
. pruebas/encerrado.sh || exit 1
. pruebas/hyprland.sh
# necesita TESSDATA_PREFIX y los programas de .trabajo/extra si no están instalados
for e in .trabajo/extra ../extra; do [ -d $e ] && { export TESSDATA_PREFIX=$PWD/$e/usr/share/tesseract-ocr/5/tessdata PATH=$PATH:$PWD/$e/usr/bin; break; }; done
ventana brave-browser "Pantalla en pantalla"; quedo "el video del navegador flota abajo a la derecha" "*:2f/480x270@1424,794 | * | 2"
hyprctl -q dispatch workspace 3; quedo "y te sigue" "*:3f/480x270@1424,794 | * | 3"; hyprctl -q dispatch closewindow "title:^Pantalla en pantalla\$"; sleep .3
foot -a letras -T Letras sh -c 'printf "\n\n  Reunion el martes a las 18:30\n  en la biblioteca\n"; sleep 90' >/dev/null 2>&1 & sleep .8
horyzon texto; sleep 1; simulador arrastrar 14 70 500 240; for i in $(seq 25); do T1="$(simulador pegar 2>/dev/null)"; [ -n "$T1" ] && break; sleep .2; done; igual "copiar texto de la pantalla" "$T1" $'Reunion el martes a las 18:30\nen la biblioteca'
horyzon color; sleep .8; simulador mouse 960 700 izq; sleep .6; igual "copiar un color" "$(simulador pegar)" "#242424"
raton 960 1079; sleep .7; raton 698 1035; sleep .9; foto 1-dock; raton 960 500; sleep .4
# El menú del dock recién abierto, con el mouse quieto en el ícono: ningún renglón marcado. Hyprland recuerda dónde apareció, y si fue encima del mouse queda "Cerrar" elegido.
hyprctl -q dispatch closewindow 'title:^Letras$'; ventana org.gnome.Nautilus Menu; sleep .8; raton 960 1079; sleep .7; raton 755 1035; sleep .2; raton 755 1035 der; sleep .8; foto 1-menu; raton 960 500; sleep .8
igual "el menú del dock abre sin nada marcado" "$(python3 -c "
from PIL import Image; im=Image.open('$T/1-menu.png').convert('RGB'); c=[im.getpixel((638,y)) for y in range(800,988)]
print('menú' if all(b>r+10 for r,_,b in c) else 'no hay menú,', 'parejo' if max(map(sum,c))-min(map(sum,c))<24 else 'con uno marcado')")" "menú parejo"
pide '{"hace":"vista"}'; sleep .7; foto 2-sin-vista; wtype -k Escape; sleep .3
for p in atajos acomodar control avisos copiado sistema sesion notas; do horyzon mostrar $p; sleep .7; foto p-$p; horyzon mostrar $p; sleep .2; done
horyzon mostrar editar; sleep .9; foto p-editar; horyzon mostrar editar; sleep .3; horyzon mostrar bloqueo; sleep .9; foto p-bloqueo
# Hyprland pierde la primera tecla de cada teclado simulado: va una de más antes.
wtype -k Shift_L -s 150 prueba -s 150 -k Return; sleep 1.5; igual "desbloquear con la contraseña" "$([ -e $R/horyzon-bloqueado-$N ] && echo bloqueado || echo abierto)" abierto
igual "fotos con algo dibujado" "$(python3 -c "
import glob; from PIL import Image
print(sum(len(Image.open(f).convert('RGB').getcolors(99999999))>200 for f in glob.glob('$T/*-*.png')))")" 13
echo "fallas: $FALLAS"
