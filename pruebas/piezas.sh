# SPDX-License-Identifier: GPL-3.0-only
# Para los guiones de piezas: ponerlas por el motor, sin el editor, y mirar qué quedó guardado.
. pruebas/encerrado.sh || exit 1
J="$T/config/horyzon/ajustes.json"
pide() { python3 -c "import socket,sys; s=socket.socket(socket.AF_UNIX); s.connect('$R/horyzon-$N.sock'); s.sendall(sys.argv[1].encode()+b'\n')" "$1"; }
poner() { pide "{\"hace\":\"ajustar\",\"parche\":{\"piezas\":null}}"; pide "{\"hace\":\"ajustar\",\"parche\":$1}"; sleep 1.5; }
lee() { python3 -c "import json,sys; a=json.load(open('$J')); print(eval(sys.argv[1],{'a':a}))" "$1" 2>&1; }
debe() { local d; for i in $(seq 20); do d=$(lee "$2"); [ "$d" = "$3" ] && break; sleep .15; done; [ "$d" = "$3" ] && echo "bien  $1: $d" || { echo "MAL   $1: $d (esperaba $3)"; FALLAS=$((FALLAS+1)); }; }
rapido() { pulsa "$1" "$2"; WAYLAND_DISPLAY=$H simulador mouse "$1" "$2" izq; } # dos clics en menos de lo que dura un doble clic
copiado() { sleep .4; local c; c=$(simulador pegar); [ "$c" = "$2" ] && echo "bien  $1: $c" || { echo "MAL   $1: '$c', tenía que ser '$2'"; FALLAS=$((FALLAS+1)); }; }
