# texto, color, imágenes copiadas y grabación
python3 -c "
from PIL import Image, ImageDraw, ImageFont
i=Image.new('RGB',(900,300),'#1e1e2e'); d=ImageDraw.Draw(i); f=ImageFont.truetype('/usr/share/fonts/truetype/ubuntu/UbuntuSans[wdth,wght].ttf',22)
d.text((30,40),'La contraseña del wifi está en la heladera.\nMañana a las 18:30 hay reunión con Muñoz.\nerror: expected ; before return',font=f,fill='#e0e0f0'); i.save('$T/texto.png')"
echo "== texto leído de una imagen:"; TESSDATA_PREFIX=$PWD/.trabajo/extra/usr/share/tesseract-ocr/5/tessdata horyzon leer "$T/texto.png"
simulador imagen "$T/texto.png" & sleep .8; simulador copiar "un texto" & sleep .5
horyzon mostrar copiado; sleep .9; foto 1-imagen-copiada; ls -l $R/horyzon-copias-$N | tail -n +2 | awk '{print "imagen guardada en memoria:", $5, "bytes"}'
clic 1700 215; sleep .6; echo "al volver a pegar la imagen, ofrece: $(simulador tipos)"
export TESSDATA_PREFIX=$PWD/.trabajo/extra/usr/share/tesseract-ocr/5/tessdata
foot -a letras -T Letras sh -c 'printf "\n\n  Reunion el martes a las 18:30\n  en la biblioteca\n"; sleep 90' >/dev/null 2>&1 & sleep 1.2
horyzon texto > "$T/texto.log" 2>&1 & sleep 1.2; simulador arrastrar 14 70 300 120; sleep .4; foto 2-eligiendo; wtype -k Return; sleep 3.5; foto 3-texto-copiado; echo "copiado: $(simulador pegar)"; cat "$T/texto.log"
horyzon color & sleep 1; simulador mouse 960 700 izq; sleep 1; foto 4-color
export PATH=$PATH:$PWD/.trabajo/extra/usr/bin
horyzon mostrar grabar; for i in 1 2 3 4 5 6 7 8; do mover $((i*200)) 600; sleep .5; done; foto 5-grabando; horyzon mostrar grabar; sleep 2; foto 6-guardado; ls -l "$T/videos"; for f in "$T"/videos/*.mp4; do ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate:format=duration -of csv=p=0 "$f"; done
