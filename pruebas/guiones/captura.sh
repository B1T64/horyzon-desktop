# captura -> marcar -> copiar, guardar, fijar; y leer un QR
ventana code "Código"; sleep .8
niri msg action screenshot-screen --path "$T/cap.png"; sleep 1.2; clic 1610 122; sleep .8
simulador arrastrar 600 400 900 600; clic 395 73; simulador arrastrar 1000 300 1300 500; clic 606 73; simulador arrastrar 1350 300 1600 450; clic 545 73; clic 1050 700; sleep .2; wtype "mirá esto"; sleep .3; foto 0-dibujado
clic 1040 73; sleep 1; echo "copiado: $(simulador tipos)"; foto 1-copiada
niri msg action screenshot-screen --path "$T/cap2.png"; sleep 1.2; clic 1672 122; sleep .8; foto 2-fijada; simulador arrastrar 200 200 800 500; sleep .5; foto 3-corrida
niri msg action screenshot-screen --path "$T/cap3.png"; sleep 1; clic 1610 122; sleep .8; clic 1130 73; sleep 1; ls "$T"/cap*
python3 -c "
from PIL import Image
a=Image.open('$T/cap3 marcada.png'); print('tamaño', a.size)"
clic 800 500 der; sleep .4; foto 4-soltada; echo "qr: $(horyzon leer pruebas/datos/qr.png)"
