# SPDX-License-Identifier: GPL-3.0-only
# Lo que haría alguien apurado: clics, teclas, arrastres, paneles y avisos al azar. Lo usan azar y caos. Con la misma RANDOM, lo mismo.
. pruebas/encerrado.sh || exit 1
PANELES=(buscador copiado avisos control notas ajustes sesion musica sistema marcar captura editar atajos tiempo sonido acomodar catalogo "captura texto" "buscador 2+2" nada bloqueo grabar)
ORDENES=(ordenar deshacer guardar reabrir seguir minimizar "acomodar grilla" "acomodar lado" "acomodar principal" "acomodar pestanas" "cajon discord" "cajon terminal" vista)
TECLAS=(Escape Return Tab Left Right Up Down Delete BackSpace space Home End)
uno() { echo "${@:$((RANDOM % $# + 1)):1}"; }
x() { echo $((RANDOM % 1920)); }
y() { case $((RANDOM % 4)) in 0) echo $((8 + RANDOM % 38));; 1) echo $((1000 + RANDOM % 78));; *) echo $((RANDOM % 1080));; esac; } # la barra y el dock, más seguido
accion() { # número de acción
  local a o n=$1
  case $((RANDOM % 16)) in
    0|1|2) o=$(uno "${PANELES[@]}"); a=(horyzon mostrar $o);;
    3) a=(horyzon $(uno "${ORDENES[@]}"));;
    4) a=(wtype -k "$(uno "${TECLAS[@]}")");;
    5) a=(wtype "$(uno hola "a b" 15% ñandú / . prueba)");;
    6) a=(simulador rueda $((RANDOM % 7 - 3)));;
    7) a=(simulador arrastrar "$(x)" "$(y)" "$(x)" "$(y)");;
    8) a=(simulador mouse "$(x)" "$(y)" der);;
    9) a=(avisar Prueba x-office-document "Aviso $n" "$(uno corto "<b>n</b> &amp; <i>" "")");;
    10) a=(ventana "v$n" "V$n");;
    *) a=(simulador mouse "$(x)" "$(y)" izq);;
  esac
  echo "$(date -u +%T.%3N) ${a[*]}" >> "$T/acciones.txt" # con la hora: para buscarla en niri.log
  if [ "${a[1]}" = arrastrar ] || [ "${a[1]}" = mouse ] || [ "${a[1]}" = rueda ]; then WAYLAND_DISPLAY=$H "${a[@]}"; else "${a[@]}"; fi > /dev/null 2>&1
}
# Se bloqueó: se entra con la contraseña de mentira
desbloquear() { [ -e "$R/horyzon-bloqueado-$N" ] && { command sleep .6; wtype prueba -k Return; command sleep .8; }; }
