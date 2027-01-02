# encerrado
# disco chico: config estado datos/horyzon videos imagenes
# antes: export HORYZON_LIBRE=600
# SPDX-License-Identifier: GPL-3.0-only
# Con el disco lleno nada de lo guardado se rompe, y lo que no se pudo guardar se dice: notas, ajustes, videos y capturas.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
export PATH=$PATH:$PWD/.trabajo/extra/usr/bin
es() { if [[ $2 == $3 ]]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
NOTAS=$XDG_DATA_HOME/horyzon/notas.txt; mkdir -p "${NOTAS%/*}"
avisos() { python3 -c "import json; print(' | '.join(a['summary'] for a in json.load(open('$R/horyzon-avisos-$N'))))" 2>/dev/null; }
llenar() { local d; for d in "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "${NOTAS%/*}" "$@"; do dd if=/dev/zero of="$d/relleno" bs=4k status=none 2>/dev/null; dd if=/dev/zero of="$d/relleno2" bs=1 count=4096 status=none 2>/dev/null; done; }
vaciar() { rm -f "$XDG_CONFIG_HOME"/relleno* "$XDG_STATE_HOME"/relleno* "${NOTAS%/*}"/relleno* "$HORYZON_VIDEOS"/relleno* "$HORYZON_IMAGENES"/relleno*; }
horyzon mostrar notas; sleep .8; wtype "comprar pan"; sleep .5; horyzon mostrar nada; sleep .5; es "con lugar, la nota se guarda" "$(cat "$NOTAS")" "comprar pan"
llenar; df -k "${NOTAS%/*}" | tail -1
horyzon mostrar notas; sleep .8; wtype " y leche"; sleep 1.5; foto 1-notas; horyzon mostrar nada; sleep .8; foto 2-aviso
es "sin lugar, lo de antes sigue" "$(cat "$NOTAS")" "comprar pan*"; es "y se dice que no se guardó" "$(avisos)" "*notas*"; es "lo escrito no se pierde" "$(simulador pegar)" "*pan y leche*"
python3 -c "import socket; s=socket.socket(socket.AF_UNIX); s.connect('$R/horyzon-$N.sock'); s.sendall(b'{\"hace\":\"ajustar\",\"parche\":{\"dockIcono\":50}}\n')"; sleep .8; es "los ajustes, también se dice" "$(avisos)" "*ajustes*"
vaciar; horyzon mostrar notas; sleep .8; foto 3-vuelve; wtype " y huevos"; sleep .5; horyzon mostrar nada; sleep .6; es "con lugar otra vez, se guarda" "$(cat "$NOTAS")" "*huevos"
# El video se corta solo mientras queda lugar para terminarlo bien (acá, con 600 KB; de verdad, con 200 MB).
pantalla() { python3 -c "
import re,sys; sys.exit(not re.search(sys.argv[1], ' '.join(a['summary'] for a in __import__('json').load(open('$R/horyzon-avisos-$N')))))" "$1"; }
horyzon mostrar grabar; sleep 1
if pantalla "No puedo capturar la pantalla"; then echo "dice  sin placa de video no se puede capturar: lo del video no se probó"; horyzon mostrar nada; else
  wtype -k Return; for i in $(seq 150); do mover $((i*12)) $((200 + RANDOM % 600)); horyzon mostrar control; command sleep .2; pantalla "Corté la grabación" && break; done; horyzon mostrar nada; sleep .5; foto 4-video
  es "la grabación se corta sola y se dice" "$(avisos)" "*Corté la grabación*"
  V=$(ls "$HORYZON_VIDEOS"/*.mp4); es "y el video se puede abrir" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$V" 2>&1 | head -1)" "[0-9]*.[0-9]*"
  horyzon mostrar grabar; sleep 1; wtype -k Return; sleep 1.5; es "sin lugar, no empieza y se dice" "$(avisos)" "*No hay lugar*"
fi
llenar "$HORYZON_IMAGENES"; horyzon mostrar captura; sleep 1.5; wtype -k Return; sleep 1.5; foto 5-captura; es "sin lugar, la captura no deja un archivo vacío" "$(ls "$HORYZON_IMAGENES" | grep -c Captura)" 0
echo "fallas: $FALLAS"
