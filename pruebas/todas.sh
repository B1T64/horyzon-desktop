#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Corre todos los guiones de a cuatro. OBRA=obra/asan (u obra/tsan) usa la versión con ese sanitizer. Resultados en .trabajo/prueba/*.txt
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
mkdir -p .trabajo/prueba
printf "%s\n" "${@:-p1 p2 p3 p4 p5 p6 p7 bloqueo permiso herramientas ajustes hypr clima extras instalado novedades rayas musica comodidad captura reabrir cerrar vista guardar completa brave botones plantillas grupos fondo iconos bravegpu dialogo sincaida basura acercar escritorios}" | tr ' ' '\n' |
  xargs -P4 -I{} sh -c 'systemd-run --user --scope -q -p MemoryMax=2G -p MemorySwapMax=0 nice -n 10 timeout 60 bash pruebas/probar.sh pruebas/guiones/{}.sh > .trabajo/prueba/{}.txt 2>&1; echo "{}: $?"'
