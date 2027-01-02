#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Que ningún guion corrido suelto pueda tocar la sesión de verdad: la regla está en encerrado.sh y va primera en todos.
#   traba.sh           mira todos y además los corre sueltos, encerrados: cada uno tiene que cortar
#   traba.sh poner     le agrega el renglón a los que no lo tienen
#   traba.sh GUION     mira solo ese. Lo usa probar.sh, así uno nuevo sin la regla no se puede probar
RENGLON='. pruebas/encerrado.sh || exit 1'
tiene() { [ "$(grep -m1 -vE '^[[:space:]]*(#|$)' "$1")" = "$RENGLON" ]; }
if [ $# -gt 0 ] && [ "$1" != poner ]; then tiene "$1" && exit 0; echo "ERROR: el primer renglón de $1 que no sea comentario tiene que ser: $RENGLON"; exit 1; fi
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
# Los guiones y los pedazos que leen. Lo que se corre solo (probar.sh, todas.sh) empieza con #! y no es ninguno de los dos.
mapfile -t todos < <(grep -LE '^#!' $(find pruebas -name '*.sh' ! -name encerrado.sh | sort))
sin=(); for g in "${todos[@]}"; do tiene "$g" || sin+=("$g"); done
if [ "${1:-}" = poner ]; then
  for g in "${sin[@]}"; do awk -v r="$RENGLON" '!p && !/^[[:space:]]*(#|$)/ {print r; p=1} {print}' "$g" > "$g.nuevo" && cat "$g.nuevo" > "$g"; rm -f "$g.nuevo"; done
  echo "LISTO: ${#sin[@]} de ${#todos[@]} no lo tenían"; exit 0
fi
[ ${#sin[@]} = 0 ] || { echo "ERROR: les falta la traba (bash pruebas/traba.sh poner): ${sin[*]}"; exit 1; }
# Acá adentro no hay pantalla, red ni carpeta de la sesión, y el disco es de solo lectura: si alguno no cortara, tampoco tocaría nada.
# Dos veces: viendo otro primer proceso con todo lo demás en regla, y con el primer proceso en regla pero sin la carpeta.
suelto() { bwrap --ro-bind / / --dev /dev --proc /proc --tmpfs /run --tmpfs /tmp --unshare-all --die-with-parent "${@:2}" /usr/bin/env -i PATH=/usr/bin WAYLAND_DISPLAY=inventado ${R_:+HORYZON_BUS=1 R=/tmp XDG_RUNTIME_DIR=/tmp} timeout 5 bash "$1" 2>&1; }
mal=0
for g in "${todos[@]}"; do for como in proceso carpeta; do
  if [ $como = proceso ]; then d=$(R_=1 suelto "$g" --as-pid-1); else d=$(suelto "$g"); fi; c=$?
  [[ $c = 1 && $d == "ERROR: esto se corre con pruebas/probar.sh."* && $d != *$'\n'* ]] || { echo "MAL   $g suelto ($como) no cortó: $c ${d:0:200}"; mal=1; }
done; done
[ $mal = 0 ] && echo "bien  ${#todos[@]} guiones y pedazos cortan si se corren sueltos"
exit $mal
