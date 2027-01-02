#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Prueba el aviso de poca memoria: pruebas/memoria.sh. Arma un grupo con tope de 300 MB, lo aprieta y corre guiones/memoria.sh mirándolo.
# Va aparte porque el grupo lo crea systemd, y eso no se puede pedir desde adentro del encierro de probar.sh.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
U=horyzon-prueba-$$; T=$PWD/.trabajo/prueba/memoria; mkdir -p "$T"; rm -f "$T/apretar"
systemd-run --user -q --unit "$U" -p MemoryHigh=60M -p MemoryMax=300M -p MemorySwapMax=0 -p RuntimeMaxSec=100 python3 -I "$PWD/pruebas/apretar.py" "$T/apretar" || { echo "salteado: acá no hay systemd de usuario"; exit 0; }
trap 'systemctl --user stop "$U" 2>/dev/null' EXIT
export HORYZON_PRESION=/sys/fs/cgroup$(systemctl --user show -P ControlGroup "$U")/memory.pressure HORYZON_MEMINFO=$T/meminfo
printf 'MemTotal: 10485760 kB\nMemAvailable: 5242880 kB\n' > "$T/meminfo"
timeout 90 bash pruebas/probar.sh pruebas/guiones/memoria.sh
