# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; python3 pruebas/red_falsa.py > "$T/red.txt" 2>&1 & python3 pruebas/bluetooth_falso.py > "$T/azul.txt" 2>&1 & sleep .8
# Wifi y bluetooth de mentira desde el panel de control: ver redes, conectar, equivocarse de clave, apagar y prender, buscar y vincular.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
# Espera a que al servicio de mentira le llegue un pedido nuevo: pidio "qué se prueba" archivo "renglón".
declare -A vistos
pidio() { local n=${vistos[$2$3]:-0} i; for i in $(seq 30); do [ "$(grep -cx "$3" "$T/$2.txt")" -gt "$n" ] && break; sleep .15; done
  if [ "$(grep -cx "$3" "$T/$2.txt")" -gt "$n" ]; then echo "bien  $1"; vistos[$2$3]=$(grep -cx "$3" "$T/$2.txt"); else echo "MAL   $1: no llegó «$3»"; FALLAS=$((FALLAS+1)); fi; }
fila() { clic 1640 $((285+36*$1)); } # los renglones de la lista abierta, desde 0
pidio "al entrar se conecta a la conocida" red "conectada Casa"
horyzon mostrar control; sleep .8; clic 1590 95; pidio "abrir la lista busca redes" red "buscar redes"; sleep .6; foto 1-redes
fila 2; sleep .4; wtype -s 80 "equivocada" -k Return; pidio "clave mal escrita" red "clave mala Vecino"; sleep .6; foto 2-clave-mala
fila 2; sleep 1.2; foto 3-segunda-vez
if [ "$(grep -cx "clave mala Vecino" "$T/red.txt")" = 1 ]; then echo "bien  después de equivocarse pide la clave otra vez"; else echo "MAL   después de equivocarse insiste con la misma clave y no deja escribir otra"; FALLAS=$((FALLAS+1)); fi
wtype -s 80 "abracadabra" -k Return; pidio "con la clave buena entra" red "conectada Vecino"; sleep .5
horyzon mostrar nada; sleep .3; horyzon mostrar control; sleep .6; clic 1590 95; sleep .8; foto 4-abierta
fila 0; pidio "apagar el wifi" red "apagar wifi"; sleep .5; foto 5-apagado
fila 0; pidio "prender el wifi" red "prender wifi"; pidio "y vuelve solo a la conocida" red "conectada Casa"; sleep .4; foto 6-prendido
clic 1590 95; sleep .4; clic 1790 95; sleep .5; foto 7-bluetooth
fila 2; pidio "conectar los auriculares" azul "conectar Auriculares"; sleep .7; foto 8-conectados
fila 2; pidio "desconectarlos" azul "desconectar Auriculares"
fila 1; pidio "buscar aparatos" azul "buscar"; sleep .8; fila 3; pidio "vincular el parlante nuevo" azul "vincular Parlante"; sleep .6; foto 9-vinculado
fila 3; pidio "y conectarlo" azul "conectar Parlante"; sleep .5
fila 1; pidio "dejar de buscar" azul "dejar de buscar"
fila 0; pidio "apagar el bluetooth" azul "apagar"; sleep .4; fila 0; pidio "prender el bluetooth" azul "prender"
echo "fallas: $FALLAS"
