# SPDX-License-Identifier: GPL-3.0-only
# antes: . pruebas/otras.sh; sin_encierro; mkdir -p "$T/web/v1/finanzas/indices"; python3 -c "import json; print(json.dumps([{'fecha':'2026-%02d-28'%(i+1),'valor':v} for i,v in enumerate([2.8,2.9,2.9,3.4,2.6,2.1,1.9,2.1,1.7,1.9,2.2,1.5])]))" > "$T/web/v1/finanzas/indices/inflacion"
# antes: python3 -m http.server 18766 --bind 127.0.0.1 -d "$T/web" > "$T/web.log" 2>&1 & export HORYZON_RED=http://127.0.0.1:18766
# antes: limpias; trae procesador; trae espectro; trae memoria lua; trae inflacion py
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['rayas']=True; a['barra']={'borde':'arriba','lejos':8,'izquierda':[],'medio':['hora'],'derecha':['otro:espectro']}; json.dump(a,open(f,'w'))"
# antes: eval "$(sed -n 's/^# antes: //p' pruebas/guiones/rayas.sh)"
# Lo que dibuja la barra con los números de una pieza: barras, línea, medidor y espectro. El último, con sonido de mentira.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh; . pruebas/otras.sh
oye() { pgrep -fc 'node.name=horyzon-rayas'; }
colores() { python3 - "$T/$1.png" "$2" <<'P'
# Cuántos puntos pintados hay en la barra, de x0 a x1.
import sys
from PIL import Image
x0,x1=map(int,sys.argv[2].split(','))
d=Image.open(sys.argv[1]).convert('RGB').crop((x0,18,x1,38)).tobytes()
print(sum(max(d[i:i+3])>150 for i in range(0,len(d),3)))
P
}
python3 -c "
import wave,struct,random
random.seed(1); f=wave.open('$T/tono.wav','wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(48000)
f.writeframes(b''.join(struct.pack('<h',int(random.uniform(-9000,9000)*(1-(i%24000)/24000))) for i in range(48000*40)))"

pulsa 1870 27; hasta "pregunta antes de dejarla" "capa complemento" 1; sleep .5; foto 1-permiso
permite; hasta "con el permiso, corre" "corre espectro" 1; mover 960 700; sleep 1; foto 2-callado
pw-play "$T/tono.wav" & P=$!; hasta "con sonido, el motor escucha" oye 1; sleep 1; foto 3-suena
a=$(colores 2-callado 1740,1900); b=$(colores 3-suena 1740,1900); [ "$b" -gt $((a*2)) ]; hasta "las barras crecen: $a puntos callado, $b sonando" "echo $?" 0
pide '{"hace":"ajustar","parche":{"rayas":false}}'; hasta "con «Dibujar el sonido» apagado no se escucha" oye 0; sleep 1; foto 4-apagado
a=$(colores 4-apagado 1740,1900); [ "$a" -lt $((b/2)) ]; hasta "y no queda dibujado lo último: $a puntos" "echo $?" 0
pide '{"hace":"ajustar","parche":{"rayas":true}}'; hasta "al prenderlo vuelve" oye 1
kill $P

for p in inflacion procesador memoria; do acepta $p; done
pide '{"hace":"ajustar","parche":{"barra":{"borde":"arriba","lejos":8,"izquierda":["otro:inflacion","otro:procesador","otro:memoria"],"medio":["hora"],"derecha":["otro:espectro"]}}}'
for p in inflacion procesador memoria; do hasta "corre $p" "corre $p" 1; done
hasta "bajó la inflación" "grep -c 'GET /v1/finanzas/indices/inflacion ' '$T/web.log'" 1
sleep 12; foto 5-dibujos; mover 40 27; sleep 1; foto 6-ayuda; mover 960 700
echo "fallas: $FALLAS"
