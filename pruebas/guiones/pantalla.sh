# antes: mkdir -p "$T/config/horyzon"; echo 'output "winit" { scale 1.25; }' > "$T/config/horyzon/pc.kdl"; sleep .5
# SPDX-License-Identifier: GPL-3.0-only
# Cambiar la pantalla sin quedarse a oscuras: se prueba, vuelve sola y recién al aceptar se guarda. La pantalla de mentira tiene una sola resolución: acá se cambia el tamaño de las cosas; las resoluciones están en las pruebas del motor.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
escala() { niri msg -j outputs | python3 -c 'import json,sys; print(next(iter(json.load(sys.stdin).values()))["logical"]["scale"])'; }
llega() { for i in $(seq "$2"); do [ "$(escala)" = "$1" ] && break; sleep .1; done; escala; } # espera a que quede en esa, hasta tantas décimas
pedir() { python3 -c 'import os,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.sendall(sys.argv[2].encode()+b"\n")' "$R/horyzon-$N.sock" "$1"; }
eval "$(niri msg -j outputs | python3 -c '
import json,sys
o=next(iter(json.load(sys.stdin).values())); m=o["modes"][o["current_mode"]]
print("ID=\"%s\" MODO=\"%s\"" % (" ".join(o[k] or "Unknown" for k in ("make","model","serial")), "\\\"ancho\\\":%d,\\\"alto\\\":%d,\\\"mhz\\\":%d" % (m["width"],m["height"],m["refresh_rate"])))')"
probar() { pedir "{\"hace\":\"probarPantalla\",\"id\":\"$ID\",$MODO,\"escala\":$1}"; }
aprueba() { probar 1.5; es "$1" "$(llega 1.5 30)" 1.5; } # sin esto, un "volvió" no dice nada
guardado() { grep -c '^output' "$T/config/horyzon/niri.kdl"; }
es "sin tocar nada manda pc.kdl" "$(escala)" 1.25; es "y no se escribe ninguna" "$(guardado)" 0
aprueba "a prueba"; es "todavía sin guardar" "$(guardado)" 0
D=$(date +%s%N); V=$(llega 1.25 200); D=$((($(date +%s%N)-D)/1000000)); es "sola vuelve" "$V" 1.25
es "a los 15 segundos" "$([ $D -gt 13000 ] && [ $D -lt 17500 ] && echo si || echo "$D ms")" si
aprueba "otra vez"; pedir '{"hace":"volverPantalla"}'; es "volver a mano" "$(llega 1.25 30)" 1.25
probar 7; sleep .5; es "lo que no se ofrece no se prueba" "$(escala)" 1.25
aprueba "antes de caerse el motor"; kill -9 "$(motor)"; es "se cae el motor: vuelve" "$(llega 1.25 100)" 1.25
for i in $(seq 60); do [ -n "$(interfaz)" ] && [ -S "$R/horyzon-$N.sock" ] && break; sleep .1; done; sleep 2
aprueba "antes de caerse la interfaz"; kill -9 "$(interfaz)"; es "se cae la interfaz: vuelve" "$(llega 1.25 100)" 1.25
sleep 4; aprueba "antes de aceptarla"; pedir '{"hace":"dejarPantalla"}'; sleep 1
es "aceptada, queda guardada y gana" "$(guardado) $(escala)" "1 1.5"; sleep 15; es "y ya no vuelve" "$(escala)" 1.5
pedir "{\"hace\":\"ajustar\",\"parche\":{\"pantallas\":{\"$ID\":null}}}"; es "como estaba: vuelve a mandar pc.kdl" "$(llega 1.25 50)" 1.25
echo "fallas: $FALLAS"
