#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Corre todos los guiones de a cuatro. OBRA=obra/asan (u obra/tsan) usa la versión con ese sanitizer. Resultados en .trabajo/prueba/*.txt
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
mkdir -p .trabajo/prueba
guiones=$(echo "${@:-p1 p2 p3 p4 p5 p6 p7 bloqueo permiso bateria herramientas ajustes hypr hyprvista clima extras instalado novedades rayas musica comodidad captura reabrir cerrar vista guardar completa brave braveespiral botones plantillas grupos fondo iconos bravegpu juegocierra dialogo sincaida basura acercar minimo mismaapp aparatos bandeja corte juegow juegox inactiva monitores monitoresdos dormir hondo bloqueocerca bloqueocambia bloqueolanzado avisabloqueo avisabloqueohypr bloqueotrabado haylento actualizar sinred nombres cerrarventana noresponde programas bienvenida espiral escritorios congelarx congelarw editar catalogo recorte horizonte romper culpable solo caos partes azar pantalla clicderecho avisos todos pantallaver complementos rotos bloqueomonitores gasto dibujos internet dobleclic arrepentirse lleno teclaya angosta muchas valores despertar avisobotones resolucion signos entrada piezas piezas2 piezas3 piezasclic piezasver tactil}")
# Con systemd de usuario cada guion va con tope de memoria; sin él (un contenedor), directo.
systemd-run --user --scope -q true 2>/dev/null && export TOPE="systemd-run --user --scope -q -p MemoryMax=2G -p MemorySwapMax=0"
rm -f .trabajo/prueba/*.salida
printf "%s\n" $guiones |
  xargs -P"${HORYZON_PARALELO:-4}" -I{} sh -c '$TOPE nice -n 10 timeout "${HORYZON_TOPE:-90}" bash pruebas/probar.sh pruebas/guiones/{}.sh > .trabajo/prueba/{}.txt 2>&1; c=$?; echo "{}: $c"; echo $c > .trabajo/prueba/{}.salida'
# Falla si algún guion salió mal, escribió un MAL o no terminó con el motor de ventanas y la interfaz vivos.
fallas=0
for g in $guiones; do
  t=.trabajo/prueba/$g.txt; c=$(cat .trabajo/prueba/$g.salida 2>/dev/null)
  # 77: acá no se puede probar (los de Hyprland, sin una placa que sirva). Ni bien ni mal, pero se dice.
  if [ "$c" = 77 ] && grep -a '^SALTEADO' "$t" | sed "s/^/$g: /" | grep .; then rm -f .trabajo/prueba/$g.salida; continue; fi
  mal=$(grep -aE '^MAL|^== vivos:.*NO' "$t" 2>/dev/null)
  grep -aq '^== vivos:' "$t" 2>/dev/null || mal="${mal:+$mal
}MAL   no llegó hasta el final"
  [ "$c" = 0 ] || mal="${mal:+$mal
}MAL   salió con código ${c:-?}"
  [ -z "$mal" ] || { printf '%s\n' "$mal" | sed "s/^/$g: /"; fallas=$((fallas+1)); }
  rm -f .trabajo/prueba/$g.salida
done
[ $fallas = 0 ] || { echo "guiones con fallas: $fallas"; exit 1; }
