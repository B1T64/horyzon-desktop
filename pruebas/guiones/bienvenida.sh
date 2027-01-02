# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i 's/, "bienvenida": false//' "$T/ajustes.json"; rm -rf "$T/estado"
# La tarjeta de la primera vez: aparece, no se ve con el bloqueo ni en modo seguro, se va con un clic y no vuelve.
# A quién le toca lo decide el motor: se prueba en unidades/pedidos.cpp. Acá no, porque a la tercera caída iniciar pasa a modo seguro y no saldría nunca.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
capa() { niri msg -j layers | grep -c "horyzon-$1"; }
guardada() { python3 -c "import json; print(json.load(open('$T/config/horyzon/ajustes.json')).get('bienvenida'))"; }
hasta() { local d; for i in $(seq 30); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
caer() { local q; q=$(interfaz); kill "$q"; for i in $(seq 50); do [ -n "$(interfaz)" ] && [ "$(interfaz)" != "$q" ] && break; sleep .1; done; sleep 2; }
hasta "la primera vez aparece" "capa bienvenida" 1; sleep .4; foto 1-tarjeta
horyzon mostrar bloqueo; hasta "con la pantalla bloqueada se va" "capa bienvenida" 0; sleep .8; foto 2-bloqueo; wtype prueba -k Return; hasta "al desbloquear sigue ahí" "capa bienvenida" 1
caer; hasta "si la interfaz se cae antes de cerrarla, vuelve" "capa bienvenida" 1
pulsa 960 540; hasta "se va con un clic" "capa bienvenida" 0; hasta "y queda anotado" guardada False
caer; hasta "anda todo" "capa suelta" 1; hasta "y no vuelve" "capa bienvenida" 0
sed -i 's/"bienvenida": *false/"bienvenida": true/' "$T/config/horyzon/ajustes.json"; hasta "pendiente otra vez" guardada True
caer; hasta "en modo seguro" "capa suelta" 0; hasta "no sale" "capa bienvenida" 0; foto 3-seguro
echo "fallas: $FALLAS"
