# captura -> marcar -> copiar, guardar, fijar; y leer un QR
. pruebas/encerrado.sh || exit 1
ventana code "Código"; sleep .8
niri msg action screenshot-screen --path "$T/cap.png"; sleep 1.2; clic 1610 122; sleep .8
simulador arrastrar 600 400 900 600; clic 404 90; simulador arrastrar 1000 300 1300 500; clic 684 90; simulador arrastrar 1350 300 1600 450; clic 543 90; clic 1050 700; sleep .2; wtype "mirá esto"; sleep .3; foto 0-dibujado
clic 1277 90; sleep 1; echo "copiado: $(simulador tipos)"; foto 1-copiada
niri msg action screenshot-screen --path "$T/cap2.png"; sleep 1.2; clic 1672 122; sleep .8; foto 2-fijada; simulador arrastrar 200 200 800 500; sleep .5; foto 3-corrida
python3 - "$T" <<'P' || FALLAS=$((FALLAS+1))
import sys
from PIL import Image
# Con la foto quieta en (80, 80), arrastrarla 600 y 300 la deja en (680, 380): su borde de color tiene que estar ahí.
a=[Image.open(f'{sys.argv[1]}/{n}.png').convert('RGB') for n in ('2-fijada','3-corrida')]
antes,despues,fondo=a[0].getpixel((200,80)),a[1].getpixel((800,380)),a[0].getpixel((200,74))
lejos=lambda x,y: max(abs(i-j) for i,j in zip(x,y))
ok=lejos(antes,despues)<=12 and lejos(antes,fondo)>40 # y que en la primera se vea
print('bien ' if ok else 'MAL  ','la captura fijada va con el mouse: borde',antes,'y',despues); sys.exit(not ok)
P
ventana dos "Dos"; sleep .8; clic 300 900; sleep .3; enfocada=$(niri msg -j focused-window | python3 -c "import json,sys; print(json.load(sys.stdin)['title'])")
[ "$enfocada" = "Código" ] && echo "bien  afuera de la fijada, el clic llega a la ventana" || { echo "MAL   el clic de afuera no llegó: quedó «$enfocada»"; FALLAS=$((FALLAS+1)); }
niri msg action screenshot-screen --path "$T/cap3.png"; sleep 1; clic 1610 122; sleep .8; clic 1348 90; sleep 1; ls "$T"/cap*
python3 -c "
from PIL import Image
a=Image.open('$T/cap3 marcada.png'); print('tamaño', a.size)"
clic 800 500 der; sleep .4; foto 4-soltada; echo "qr: $(horyzon leer pruebas/datos/qr.png)"
echo "fallas: ${FALLAS:-0}"
