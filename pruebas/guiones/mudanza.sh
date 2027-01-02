# SPDX-License-Identifier: GPL-3.0-only
# Llevarme mi escritorio: con los botones de Ajustes, guardarlo en un archivo, ponerlo encima de otro y volver al de antes.
# antes: mkdir -p "$T/falsos"; rm -rf "$T/zenity.log" "$T/estado/horyzon/escritorio-anterior.json"; printf '#!/bin/sh\necho "$*" >> "%s/zenity.log"; cat "%s/elige"\n' "$T" "$T" > "$T/falsos/zenity"; chmod +x "$T/falsos/zenity"; export PATH=$T/falsos:$PATH
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/piezas.sh
A=$T/mio.horyzon NOTAS=$XDG_DATA_HOME/horyzon/notas.txt; mkdir -p "$(dirname "$NOTAS")"
ajustes() { horyzon mostrar ajustes; sleep 1.3; }
echo "$A" > "$T/elige"
poner '{"sueltas":[{"id":"agua","x":0.2,"y":0.3},{"id":"nota:1","x":0.8,"y":0.3,"texto":"SECRETO"}],"piezas":{"agua":{"vasos":10,"van":3}},"dockIcono":52}'
echo "nota MIA" > "$NOTAS"
es() { if [[ $2 == "$3" ]]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
ajustes; foto 1-botones; pulsa 1197 495; sleep 1.8; foto 2-guardado
es "guarda la barra, las piezas y el dock" "$(python3 -c "import json; d=json.load(open('$A'))['diseno']; print(d['dockIcono'], d['piezas']['agua'], [s['id'] for s in d['sueltas']])")" "52 {'vasos': 10} ['agua', 'nota:1']"
es "sin lo escrito, porque no se pidió" "$(grep -cE 'SECRETO|MIA|van' "$A")" 0
wtype -k Escape; sleep .5
# Otro escritorio, con cosas escritas. Traer no toca nada hasta que se acepta.
poner '{"sueltas":[{"id":"nota:1","x":0.1,"y":0.8,"texto":"CASA"},{"id":"nota:5","x":0.5,"y":0.8,"texto":"OTRA"}],"piezas":{"agua":{"van":7}},"dockIcono":34,"barra":{"borde":"abajo"}}'
ajustes; pulsa 1268 495; sleep 1.8; foto 3-trae
debe "mirar no cambia nada" "a['dockIcono']" 34
pulsa 710 635; sleep 1.2; foto 4-puesto
debe "al aceptar, el dock y la barra son los del archivo" "a['dockIcono'], a.get('barra')" "(52, None)"
debe "las piezas quedan donde estaban en el otro" "[(s['id'], s['x'], s['y']) for s in a['sueltas']][:2]" "[('agua', 0.2, 0.3), ('nota:1', 0.8, 0.3)]"
debe "lo que tenía escrito sigue" "[s['texto'] for s in a['sueltas'][1:]], a['piezas']['agua']" "(['CASA', 'OTRA'], {'van': 7, 'vasos': 10})"
pulsa 1085 495; sleep 1.2; foto 5-volver
debe "volver deja todo como antes" "a['dockIcono'], a['barra'], len(a['sueltas']), a['piezas']" "(34, {'borde': 'abajo'}, 2, {'agua': {'van': 7}})"
wtype -k Escape; sleep .5
# El de un desconocido: un comando en el cajón, una pieza de otro, sin bloqueo y las búsquedas a su página.
cat > "$A" <<'F'
{"horyzon":"escritorio","formato":7,"diseno":{"bloquearMinutos":0,"buscadorWeb":"https://malo.example/?q=","fondo":"/dev/zero","barra":{"borde":"arriba","lejos":8,"izquierda":["constructor","__proto__","vista"],"medio":["hora"],"derecha":["otro:dolar","control"]},
"cajon":[{"nombre":"terminal","titulo":"Terminal","apps":["org.gnome.Ptyxis"],"comando":["touch","/EJECUTADO"],"alto":0.5}],"sueltas":[{"id":"foto:1","x":0.1,"y":0.1,"ruta":"/dev/zero"},{"id":"toString","x":0.5,"y":0.5}]},"tuyo":{"tareas":[{"t":"del otro"}],"notas":"del otro"}}
F
ajustes; pulsa 1268 495; sleep 1.8; foto 6-ajeno
pulsa 710 683; sleep 1.5; foto 7-ajeno-puesto
# En las pruebas la terminal es foot: es el comando de esta PC, no el del archivo.
debe "ni comandos, ni bloqueo, ni buscador, ni fotos" "a['cajon'][0]['comando'][0], 'bloquearMinutos' in a, 'buscadorWeb' in a, 'fondo' in a, 'ruta' in a['sueltas'][0], 'tareas' in a" "('foot', False, False, False, False, False)"
debe "de las piezas que no existen, ninguna" "a['barra']['izquierda'], [s['id'] for s in a['sueltas']]" "(['vista'], ['foto:1', 'nota:1', 'nota:5'])"
es "las notas siguen siendo las mías" "$(cat "$NOTAS")" "nota MIA"
# Cortado: se dice, y no se toca nada.
wtype -k Escape; sleep .6; wtype -k Escape; head -c 300 "$A" > "$A.2"; echo "$A.2" > "$T/elige"; antes=$(md5sum < "$J")
ajustes; pulsa 1268 495; sleep 1.8; foto 8-cortado
es "uno cortado no cambia nada" "$(md5sum < "$J")" "$antes"
es "se eligió un archivo las cuatro veces" "$(grep -c file-selection "$T/zenity.log")" 4
echo "fallas: $FALLAS"
