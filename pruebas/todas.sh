#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Corre todos los guiones de a cuatro. OBRA=obra/asan (u obra/tsan) usa la versión con ese sanitizer. Resultados en .trabajo/prueba/*.txt
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
mkdir -p .trabajo/prueba
# Sin decir cuáles, van todos los de la carpeta menos los que dicen "# a mano" arriba. Con --lista los nombra y no corre nada.
enteros() { grep -L '^# a mano' pruebas/guiones/*.sh | xargs -n1 basename -s .sh; }
[ "${1:-}" = --lista ] && { enteros; exit; }
bash pruebas/traba.sh || exit 1 # ninguno puede tocar la sesión de verdad si lo corren suelto
guiones=$(echo "${@:-$(enteros)}")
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
