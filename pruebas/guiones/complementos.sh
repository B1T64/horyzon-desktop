# SPDX-License-Identifier: GPL-3.0-only
# antes: mkdir -p "$T/falsos" "$T/web/v1/dolares"; printf '#!/bin/sh\nwhile [ $# -gt 1 ]; do [ "$2" = /pieza ] && [ "$1" != --chdir ] && d=$1; shift; done\ncd "${d:-/}"; exec env -i PATH=/usr/bin "$d${1#/pieza}"\n' > "$T/falsos/systemd-run"; chmod +x "$T/falsos/systemd-run"; export PATH=$T/falsos:$PATH
# antes: mkdir -p "$T/web/v1/cotizaciones"; echo '{"compra":1000,"venta":1200}' > "$T/web/v1/dolares/oficial"; echo '{"nombre":"A\u00f1o","compra":1717.12,"venta":1730.73}' > "$T/web/v1/cotizaciones/eur"
# antes: echo '{"compra":1495,"venta":1515}' > "$T/web/v1/dolares/blue"; python3 -m http.server 18765 --bind 127.0.0.1 -d "$T/web" > "$T/web.log" 2>&1 & export HORYZON_RED=http://127.0.0.1:18765
# antes: for d in "$T"/estado/horyzon/complementos/*; do [ -d "$d" ] && chmod -R u+w "$d" && rm -rf "$d"; done; mkdir -p "$T/datos/horyzon/complementos"; cp -r .trabajo/obra/complementos/dolar "$T/datos/horyzon/complementos/"; for p in euro:lua brecha:py; do cp -r complementos/${p%:*} "$T/datos/horyzon/complementos/"; cp complementos/complemento.${p#*:} "$T/datos/horyzon/complementos/${p%:*}/"; done
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['barra']={'borde':'arriba','lejos':8,'izquierda':[],'medio':['hora'],'derecha':['otro:dolar']}; json.dump(a,open(f,'w'))"
# Piezas de la barra hechas por otros: el permiso, el dólar de ejemplo, y las que se cuelgan, se caen, inundan y mandan HTML.
# Sin encierro: este guion ya corre adentro de uno y no se puede armar otro. El de verdad lo prueba nucleo/pruebas/encierro.cpp.
. pruebas/comun.sh
capa() { niri msg -j layers | grep -c "\"horyzon-$1\""; }
hasta() { local d; for i in $(seq 40); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
pide() { python3 -c "import os,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect('$R/horyzon-'+os.environ['WAYLAND_DISPLAY']+'.sock'); s.sendall((sys.argv[1]+'\n').encode())" "$1"; }
quien() { pgrep -fx "(/bin/sh )?$T/estado/horyzon/complementos/$1/$1" | head -1; }
corre() { pgrep -fxc "([^ ]+ )?$T/estado/horyzon/complementos/$1/$1(\.py|\.lua)?"; }
pieza() { local d=$T/datos/horyzon/complementos/$1; mkdir -p "$d"; printf '{"api":1,"nombre":"%s","icono":"%s","programa":"%s"}' "$2" "$3" "$1" > "$d/pieza.json"; { echo '#!/bin/sh'; cat; } > "$d/$1"; chmod +x "$d/$1"; }
acepta() { pide "{\"hace\":\"complemento\",\"id\":\"$1\",\"que\":\"preparar\"}"; pide "{\"hace\":\"complemento\",\"id\":\"$1\",\"que\":\"aceptar\"}"; pide '{"hace":"complementosHay"}'; sleep .4; }
barra() { pide "{\"hace\":\"ajustar\",\"parche\":{\"barra\":{\"borde\":\"arriba\",\"lejos\":8,\"izquierda\":[$1],\"medio\":[\"hora\"],\"derecha\":[\"otro:dolar\"]}}}"; }
# El botón está al final de la tarjeta; de arriba hacia abajo, lo demás no hace nada.
permite() { local y; for y in $(seq 290 12 530); do [ "$(capa complemento)" = 0 ] && break; pulsa 1128 $y; sleep .3; done; }
gasto() { awk '{print $14+$15}' "/proc/$1/stat"; }

hasta "sin permiso no corre" "corre dolar" 0
DOLAR="1886 27"; pulsa $DOLAR; hasta "tocarla muestra qué pide" "capa complemento" 1; sleep .5; foto 1-permiso
permite
hasta "con el permiso, corre" "corre dolar" 1; hasta "la tarjeta se cierra" "capa complemento" 0
mover 960 700; sleep 2; foto 2-dolar; pulsa 1870 27; sleep 1; foto 3-compra; mover 1872 29; sleep 1; foto 4-globo; mover 960 700
hasta "pidió la dirección exacta" "grep -c 'GET /v1/dolares/blue ' '$T/web.log'" 1

# Las de ejemplo en Lua y en Python, con lo que bajó de cada dirección.
acepta euro; acepta brecha; barra '"otro:euro","otro:brecha"'; hasta "corre la de Lua" "corre euro" 1; hasta "corre la de Python" "corre brecha" 1
hasta "se baja lo de las dos" "grep -cE 'GET /v1/(cotizaciones/eur|dolares/oficial) ' '$T/web.log'" 2; sleep 1; foto 11-lenguajes; pulsa 60 27; sleep 1; foto 12-euro; mover 960 700
hasta "la ayuda de Lua entiende cualquier JSON" "cd complementos; lua -e 'local c = require(\"complemento\"); local j = c.leer([[ {\"a\":[1,-2.5e3,true,\"x\"],\"b\":{\"c\":\"A\\u00f1o \\ud83d\\ude00\\\\\"}} ]]); print(j.a[1], j.a[2] == -2500, j.a[4], j.b.c, pcall(c.leer, \"[1,\") and 1 or 0)' | tr '\t' ' '" '1 true x Año 😀\ 0'
for p in "lua euro/euro.lua" "python3 brecha/brecha.py" "env dolar/dolar"; do # el sitio manda otra cosa: no se cierra
  hasta "una respuesta mala no cierra ${p#*/}" "cd '$T/datos/horyzon/complementos/$(dirname "${p#* }")'; printf '%s\n' '{\"dato\":\"internet\",\"direccion\":0,\"texto\":\"<html>\"}' '{\"dato\":\"internet\",\"direccion\":0,\"texto\":\"{\\\"venta\\\":[],\\\"compra\\\":null}\"}' '{\"hola\":1}' | ${p% *} ./${p#*/} 2>/dev/null | tail -1 | tr -d ' '" '{"hola":1}'
done

pieza cuelga Cuelga face-smile-symbolic <<'P'
read x; echo '{"hola":1}'; echo '{"mostrar":{"icono":"face-smile-symbolic","texto":"viva"}}'; read x; while :; do :; done
P
pieza cae Cae face-sad-symbolic <<'P'
read x; echo '{"hola":1}'; exit 1
P
pieza inunda Inunda weather-showers-symbolic <<'P'
read x; echo '{"hola":1}'; while :; do echo '{"mostrar":{"icono":"weather-showers-symbolic","texto":"sin parar"}}'; done
P
pieza html HTML face-glasses-symbolic <<'P'
read x; echo '{"hola":1}'
echo '{"mostrar":{"icono":"face-glasses-symbolic","texto":"<b>negrita</b>","color":"segundo"}}'; while read x; do echo '{"listo":true}'; done
P
pieza nueva Nueva list-add-symbolic <<'P'
read x; echo '{"hola":1}'; read x
P
for p in cuelga cae inunda html; do acepta $p; done
M=$(motor); I=$(interfaz); barra '"otro:cuelga","otro:cae","otro:inunda","otro:html"'
hasta "corre la que se cuelga" "corre cuelga" 1; hasta "la que manda HTML" "corre html" 1; sleep 1; foto 5-cuatro
A=$(quien cuelga); pulsa 40 27; command sleep .7; [ "$(quien cuelga)" = "$A" ]; hasta "a la colgada se le da tiempo" "echo $?" 0
hasta "y a los dos segundos se cambia por otra" "sleep .5; [ -n \"\$(quien cuelga)\" ] && [ \"\$(quien cuelga)\" != \"$A\" ] && echo si" si
mover 960 700; sleep 8; hasta "la que se cae queda apagada a la tercera" "corre cae" 0; foto 6-apagada
hasta "la que inunda sigue, frenada" "corre inunda" 1
a=$(gasto "$M"); b=$(gasto "$I"); command sleep 5; a=$(($(gasto "$M")-a)); b=$(($(gasto "$I")-b)); echo "      en 5 s: motor $a centésimas, interfaz $b"
[ $a -lt 50 ]; hasta "sin gastarle procesador al motor" "echo $?" 0
[ "$(motor) $(interfaz)" = "$M $I" ]; hasta "motor e interfaz son los mismos" "echo $?" 0

hasta "no hay ninguna tarjeta abierta" "capa complemento" 0
barra '"otro:cuelga","otro:html","otro:nueva"'; hasta "al agregar una sin permiso, pregunta sola" "capa complemento" 1; sleep .5; foto 7-nueva
wtype -k Escape; hasta "decir que no la deja sin correr" "corre nueva" 0; hasta "y las que saqué se cierran" "corre inunda" 0

horyzon mostrar bloqueo; hasta "con la pantalla bloqueada no corre ninguna" "pgrep -fc '^(/bin/sh )?$T/estado/horyzon/complementos/'" 0; sleep 1; wtype prueba; wtype -k Return; hasta "y al entrar vuelven" "corre dolar" 1

echo '# otra versión' >> "$T/datos/horyzon/complementos/html/html"; kill $(interfaz); sleep 3.5
hasta "la que cambió no corre sin preguntar" "corre html" 0; hasta "las demás sí" "corre dolar" 1; foto 8-cambio
hasta "al arrancar no vuelve a pedir un permiso ya dado" "capa complemento" 0

# Un sitio de nombre larguísimo se tiene que ver entero: el dueño de verdad es lo último.
pieza larga Larga list-add-symbolic <<'P'
read x; echo '{"hola":1}'; read x
P
python3 -c "import json,sys; f=sys.argv[1]; j=json.load(open(f)); j['internet']=['https://dolarapi.com.'+'a'*60+'.'+'b'*40+'.otro.com/v1']; json.dump(j,open(f,'w'))" "$T/datos/horyzon/complementos/larga/pieza.json"
barra '"otro:larga"'; hasta "pregunta por la del sitio largo" "capa complemento" 1; sleep .5; foto 10-largo
permite; hasta "y era la tarjeta de esa" "corre larga" 1

# Como la agrega una persona: editar, clic derecho en un lugar vacío, elegirla y salir.
pieza mano Amano face-cool-symbolic <<'P'
read x; echo '{"hola":1}'; read x
P
horyzon mostrar editar; sleep 1; pulsa 400 300 der; sleep .8; foto 13-catalogo; wtype amano; sleep .4; foto 14-elegida; wtype -k Return; sleep .5
hasta "mientras edita no pregunta" "capa complemento" 0; wtype -k Escape; hasta "al salir de editar, sí" "capa complemento" 1; sleep .5; foto 15-mano
permite; hasta "y queda andando" "corre mano" 1

# Sin el servidor no hay datos: lo dice y no se cae.
kill "$(pgrep -f 'http.server 18765' | head -1)"; kill $(interfaz); sleep 4; pulsa 1886 27 der; hasta "sin internet sigue, y lo cuenta" "corre dolar" 1; sleep .5; foto 9-sininternet
echo "fallas: $FALLAS"
