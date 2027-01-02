# SPDX-License-Identifier: GPL-3.0-only
# Para los guiones que usan piezas hechas por otros: antes de arrancar y en el guion.
# Sin encierro: la prueba ya corre adentro de uno y no se puede armar otro. El de verdad lo prueba nucleo/pruebas/encierro.cpp.
. pruebas/encerrado.sh || exit 1
sin_encierro() { mkdir -p "$T/falsos"; printf '#!/bin/sh\nwhile [ $# -gt 1 ]; do [ "$2" = /pieza ] && [ "$1" != --chdir ] && d=$1; shift; done\ncd "${d:-/}"; exec env -i PATH=/usr/bin "$d${1#/pieza}"\n' > "$T/falsos/systemd-run"; chmod +x "$T/falsos/systemd-run"; export PATH=$T/falsos:$PATH; }
limpias() { local d; for d in "$T"/estado/horyzon/complementos/*; do [ -d "$d" ] && chmod -R u+w "$d" && rm -rf "$d"; done; mkdir -p "$T/datos/horyzon/complementos"; }
trae() { local d=$T/datos/horyzon/complementos/$1; case ${2:-} in "") cp -r ".trabajo/obra/complementos/$1" "$d";; *) cp -r "complementos/$1" "$d"; cp "complementos/complemento.$2" "$d/";; esac; } # las de ejemplo: trae dolar, trae euro lua
capa() { niri msg -j layers | grep -c "\"horyzon-$1\""; }
hasta() { local d; for i in $(seq 40); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
pide() { python3 -c "import os,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect('$R/horyzon-'+os.environ['WAYLAND_DISPLAY']+'.sock'); s.sendall((sys.argv[1]+'\n').encode())" "$1"; }
corre() { pgrep -fxc "([^ ]+ )?$T/estado/horyzon/complementos/$1/$1(\.py|\.lua)?"; }
acepta() { pide "{\"hace\":\"complemento\",\"id\":\"$1\",\"que\":\"preparar\"}"; pide "{\"hace\":\"complemento\",\"id\":\"$1\",\"que\":\"aceptar\"}"; pide '{"hace":"complementosHay"}'; sleep .4; }
# El botón está al final de la tarjeta; de arriba hacia abajo, lo demás no hace nada.
permite() { local y; for y in $(seq 290 12 530); do [ "$(capa complemento)" = 0 ] && break; pulsa 1128 $y; sleep .3; done; }
gasto() { awk '{print $14+$15}' "/proc/$1/stat"; }
