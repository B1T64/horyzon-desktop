#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Corre pruebas/guiones/juegomemoria.sh con Brave y el traductor de X11 en grupos propios, para mandar su memoria al disco sin tocar la del resto de la PC.
# Uso: juegomemoria.sh nada|disco|apretado|aviso|todo [guardar como]. Necesita systemd de usuario. Con NIRI=… prueba otro niri.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
[ -n "${GRUPO:-}" ] || exec systemd-run --user --scope -q -p Delegate=yes -p MemoryMax=3G -p MemorySwapMax=700M env GRUPO=si bash "$0" "$@"
export GRUPO=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup) MODO=${1:-disco}
mkdir "$GRUPO"/{resto,brave,x11} && echo $$ > "$GRUPO/resto/cgroup.procs" && echo +memory > "$GRUPO/cgroup.subtree_control" || { echo "MAL   no se pudieron armar los grupos"; exit 1; }
g=pruebas/guiones/juegomemoria.sh; [ -z "${2:-}" ] || { mkdir -p .trabajo/memoria; g=.trabajo/memoria/$2.sh; cp pruebas/guiones/juegomemoria.sh "$g"; }
timeout 110 nice -n 10 bash pruebas/probar.sh "$g"
