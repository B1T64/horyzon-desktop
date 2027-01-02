# SPDX-License-Identifier: GPL-3.0-only
# Los avisos no se pierden si se cae la interfaz: quedan en la carpeta de la sesión, solo para el usuario, hasta 50, y "Vaciar" los borra de ahí también.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
A=$R/horyzon-avisos-$N
hay() { python3 -c 'import json,sys; t=open(sys.argv[1]).read(); print(" ".join(a["summary"].replace(" ","_") for a in (json.loads(t) if t else [])) or "ninguno")' "$A"; }
llega() { local d; for i in $(seq 40); do d=$(hay); [[ $d == $1 ]] && break; sleep .1; done; echo "$d"; } # hasta cuatro segundos
pasajero() { gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify Prueba 0 "" "$1" "no se guarda" '[]' '{"transient": <true>}' 1500 >/dev/null; }
pedir() { python3 -c 'import os,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.sendall(sys.argv[2].encode()+b"\n")' "$R/horyzon-$N.sock" "$1"; }
avisar Correo "" Uno "Con <b>letra</b> y un botón" '["responder", "Responder"]'
es "se guarda" "$(llega Uno)" Uno; es "solo lo lee el usuario" "$(stat -c %a "$A")" 600
pasajero Fugaz; sleep .6; foto 1-pasajero; sleep 2; es "el pasajero se ve y no queda" "$(hay)" Uno
pedir '{"hace":"nota","titulo":"Propio","texto":"De Horyzon","icono":"dialog-information"}'; es "los propios también quedan" "$(llega "Propio Uno")" "Propio Uno"
avisar Chat "" Dos "Otro"; es "el más nuevo va primero" "$(llega "Dos Propio Uno")" "Dos Propio Uno"; es "sigue siendo privado" "$(stat -c %a "$A")" 600
horyzon mostrar avisos; sleep 1; foto 2-antes; wtype -k Escape; sleep .5
V=$(interfaz); kill -9 "$V"; for i in $(seq 60); do [ -n "$(interfaz)" ] && [ "$(interfaz)" != "$V" ] && break; sleep .1; done; sleep 4
es "después de la caída" "$(hay)" "Dos Propio Uno"
avisar Chat "" Tres "Después de la caída"; es "y se suman los nuevos" "$(llega "Tres Dos Propio Uno")" "Tres Dos Propio Uno"
horyzon mostrar avisos; sleep 1.5; foto 3-despues; wtype -k Escape; sleep .5
for i in $(seq 60); do avisar Muchos "" "n$i" "x"; done; es "hasta cincuenta" "$(llega "n60 *" | wc -w)" 50
horyzon mostrar avisos; sleep 1.5; foto 4-muchos; clic ${VACIAR:-1290 80}; es "vaciar borra los guardados" "$(llega ninguno)" ninguno; sleep .5; foto 5-vacio
echo "fallas: $FALLAS"
